// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/music/data/youtube_music.dart';

/// The YouTube Music app, shown and controlled from the Gym.
class YouTubeRemote extends ChangeNotifier {
  static final _log = Logger('YouTubeRemote');

  final YouTubeMusic _app;
  YouTubePlayback? _playback;
  Future<void>? _listens;

  YouTubeRemote(this._app);

  /// Null on anything but Android.
  static YouTubeRemote? get instance =>
      !kIsWeb &&
          defaultTargetPlatform == TargetPlatform.android &&
          locator.isRegistered<YouTubeRemote>()
      ? locator<YouTubeRemote>()
      : null;

  /// Null while unknown.
  YouTubePlayback? get playback => _playback;

  /// The app's changes arrive by themselves after the first call.
  Future<void> load() => _listens ??= _app
      .listen((playback) {
        _playback = playback;
        notifyListeners();
      })
      .catchError((Object e, StackTrace stack) {
        _log.warning('Could not see YouTube Music', e, stack);
        _listens = null;
      });

  void toggle() =>
      _tell((_playback?.isPlaying ?? false) ? _app.pause() : _app.play());
  void next() => _tell(_app.next());
  void previous() => _tell(_app.previous());
  void open() => _tell(_app.open());
  void install() => _tell(_app.install());
  void openAccessSettings() => _tell(_app.openAccessSettings());

  void _tell(Future<void> done) => unawaited(
    done.catchError(
      (Object e, StackTrace stack) =>
          _log.warning('YouTube Music did not answer', e, stack),
    ),
  );
}
