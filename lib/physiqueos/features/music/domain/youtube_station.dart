// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/music/data/youtube_library.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/youtube_video.dart';

/// Why a video does not play.
enum YouTubeProblem {
  offline,
  notFound,

  /// Its owner lets it play on YouTube only.
  notAllowed,
  other;

  /// By the number YouTube's player gives.
  static YouTubeProblem of(int code) => switch (code) {
    0 => offline,
    2 || 100 => notFound,
    101 || 150 => notAllowed,
    _ => other,
  };
}

/// YouTube's player on the screen.
abstract class YouTubeControls {
  Future<void> load(YouTubeVideo video, {required bool play});
  Future<void> play();
  Future<void> pause();

  /// Within a playlist.
  Future<void> next();
  Future<void> previous();
}

/// The user's YouTube videos, and the one that is on. YouTube's own player
/// plays it, for as long as a panel shows it.
class YouTubeStation extends ChangeNotifier {
  static final _log = Logger('YouTubeStation');
  static const _ended = 0;
  static const _playing = 1;
  static const _buffering = 3;

  final YouTubeLibrary _library;

  YouTubeStation(this._library);

  /// YouTube videos are taken out of the app. The code and the saved videos
  /// stay, and so does the share target's code, switched off in the manifest.
  @visibleForTesting
  static bool isShown = false;

  /// Null while not shown, and on anything but Android.
  static YouTubeStation? get instance =>
      isShown &&
          !kIsWeb &&
          defaultTargetPlatform == TargetPlatform.android &&
          locator.isRegistered<YouTubeStation>()
      ? locator<YouTubeStation>()
      : null;

  List<YouTubeVideo>? _videos;
  YouTubeVideo? _current;
  YouTubeControls? _controls;
  bool _isPlaying = false;
  YouTubeProblem? _problem;
  bool _isInWorkout = false;

  /// Null until read.
  List<YouTubeVideo>? get videos => _videos;
  YouTubeVideo? get current => _current;
  bool get isPlaying => _isPlaying;
  YouTubeProblem? get problem => _problem;

  /// Whether the running workout shows the player.
  bool get isInWorkout => _isInWorkout;
  set isInWorkout(bool shows) {
    _isInWorkout = shows;
    notifyListeners();
  }

  Future<void> load() async {
    try {
      final videos = await _library.getAll();
      _videos = videos;
      // One of a profile that is no longer active.
      if (!videos.any((video) => video.id == _current?.id)) {
        if (_current != null) _tell((controls) => controls.pause());
        _current = null;
        _isPlaying = false;
        _problem = null;
      }
    } on Object catch (e, stack) {
      _log.warning('Could not read the videos', e, stack);
      _videos ??= const [];
    }
    notifyListeners();
  }

  Future<YouTubeVideo> add(YouTubeVideo video) async {
    final added = await _library.add(video);
    await load();
    return added;
  }

  Future<void> remove(YouTubeVideo video) async {
    await _library.remove(video);
    await load();
  }

  /// A panel's player is ready. It shows the chosen video, not yet playing
  /// unless the user just chose it.
  void attach(YouTubeControls controls) {
    _controls = controls;
    final current = _current;
    if (current != null) {
      _tell((controls) => controls.load(current, play: _isPlaying));
    }
  }

  void detach(YouTubeControls controls) {
    if (_controls != controls) return;
    _controls = null;
    _isPlaying = false;
  }

  void play(YouTubeVideo video) {
    _current = video;
    _problem = null;
    _isPlaying = true;
    notifyListeners();
    _tell((controls) => controls.load(video, play: true));
  }

  void toggle() {
    final first = _current ?? _videos?.firstOrNull;
    if (first == null) return;
    if (_current == null || _problem != null) return play(first);
    _tell((controls) => _isPlaying ? controls.pause() : controls.play());
  }

  void pause() => _tell((controls) => controls.pause());

  void next() => _current?.isList ?? false
      ? _tell((controls) => controls.next())
      : _step(1);

  void previous() => _current?.isList ?? false
      ? _tell((controls) => controls.previous())
      : _step(-1);

  void _step(int by) {
    final videos = _videos ?? const [];
    final at = videos.indexWhere((video) => video.id == _current?.id);
    if (at >= 0) play(videos[(at + by) % videos.length]);
  }

  /// From the player, with YouTube's number for what it does.
  void onState(int state) {
    // A playlist goes on by itself.
    if (state == _ended &&
        !(_current?.isList ?? true) &&
        (_videos?.length ?? 0) > 1) {
      return next();
    }
    _isPlaying = state == _playing || state == _buffering;
    if (_isPlaying) _problem = null;
    notifyListeners();
  }

  void onProblem(int code) {
    _problem = YouTubeProblem.of(code);
    _isPlaying = false;
    notifyListeners();
  }

  void _tell(Future<void> Function(YouTubeControls controls) what) {
    final controls = _controls;
    if (controls == null) return;
    what(controls).catchError(
      (Object e, StackTrace stack) =>
          _log.warning('YouTube did not answer', e, stack),
    );
  }
}
