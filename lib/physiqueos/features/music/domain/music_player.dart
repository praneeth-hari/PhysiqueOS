// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/store/json_records.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/music/data/phone_music.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/aeri_player.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/song.dart';

/// Whether the app may see the phone's songs. [refused]: only the phone's
/// settings can change it now.
enum MusicAccess { unknown, notAsked, refused, allowed }

/// The phone's songs, the user's playlists of them, and what plays.
class MusicPlayer extends ChangeNotifier {
  static final _log = Logger('MusicPlayer');

  static const _inWorkoutKey = 'music-in-workout';

  final PhoneMusic _phone;
  final PhysiqueStore _store;
  final JsonRecords<List<int>> _records;

  /// Song ids are this phone's, so playlists are not part of a backup.
  MusicPlayer(this._phone, PhysiqueStore store)
    : _store = store,
      _records = JsonRecords(
        store,
        prefix: 'playlist',
        fromJson: (_, json) => (json['songs'] as List).cast<int>(),
        toJson: (songs) => {'songs': songs},
      );

  /// Null where there is no music: PhysiqueOS plays it on Android only.
  static MusicPlayer? get instance =>
      !kIsWeb &&
          defaultTargetPlatform == TargetPlatform.android &&
          locator.isRegistered<MusicPlayer>()
      ? locator<MusicPlayer>()
      : null;

  var _access = MusicAccess.unknown;
  var _songs = const <Song>[];
  var _playlists = const <Playlist, List<int>>{};
  Playback? _playback;
  bool _listens = false;
  Timer? _duckTimer;
  double? _preDuckVolume;

  final _showsInWorkout = ValueNotifier(true);

  /// Whether a running workout shows the player. For this phone, like the
  /// tap sounds.
  ValueListenable<bool> get showsInWorkout => _showsInWorkout;

  Future<void> loadSetting() async {
    try {
      final stored = await _store.run(
        (boxes) async => boxes.global.get(_inWorkoutKey),
      );
      _showsInWorkout.value = stored != 'off';
    } on Object catch (e, stack) {
      _log.warning('Could not read the music setting', e, stack);
    }
  }

  Future<void> setShowsInWorkout(bool shows) async {
    _showsInWorkout.value = shows;
    try {
      await _store.run(
        (boxes) => boxes.global.put(_inWorkoutKey, shows ? 'on' : 'off'),
      );
    } on Object catch (e, stack) {
      _log.warning('Could not store the music setting', e, stack);
    }
  }

  MusicAccess get access => _access;
  List<Song> get songs => _songs;
  Playback? get playback => _playback;

  Song? get current => _playback == null
      ? null
      : _songs.firstWhereOrNull((song) => song.id == _playback!.songId);

  /// The songs of [playlist] that are still on the phone; all of them for null.
  List<Song> songsOf(Playlist? playlist) {
    if (playlist == null) return _songs;
    final byId = {for (final song in _songs) song.id: song};
    return [for (final id in _playlists[playlist] ?? const <int>[]) ?byId[id]];
  }

  /// Reads the songs, if the user allows it. Asks only when told to.
  Future<void> load({bool ask = false}) async {
    try {
      final allowed = ask
          ? await _phone.askToAllow()
          : await _phone.isAllowed();
      if (allowed) {
        final songs = await _phone.songs();
        await _loadPlaylists();
        _songs = songs;
        _access = MusicAccess.allowed;
        if (!_listens) {
          _listens = true;
          await _phone.listen((playback) {
            _playback = playback;
            notifyListeners();
          });
        }
      } else {
        _songs = const [];
        _access = ask || _access == MusicAccess.refused
            ? MusicAccess.refused
            : MusicAccess.notAsked;
      }
    } on Object catch (e, stack) {
      _log.warning('Could not read the songs', e, stack);
      if (_access == MusicAccess.unknown) _access = MusicAccess.notAsked;
    }
    notifyListeners();
  }

  Future<void> _loadPlaylists() async {
    final stored = await _records.getAll();
    _playlists = {
      for (final playlist in Playlist.values) playlist: ?stored[playlist.name],
    };
  }

  /// Another profile has playlists of its own.
  Future<void> reloadPlaylists() async {
    if (_access != MusicAccess.allowed) return;
    await _loadPlaylists();
    notifyListeners();
  }

  Future<void> openSettings() => _phone.openSettings();

  /// Adds [song] to [playlist], or takes it out.
  Future<void> setInPlaylist(Playlist playlist, Song song, bool isIn) async {
    final songs = [
      for (final id in _playlists[playlist] ?? const <int>[])
        if (id != song.id) id,
      if (isIn) song.id,
    ];
    final before = _playlists;
    _playlists = {...before, playlist: songs};
    notifyListeners();
    try {
      await _records.put(playlist.name, songs).orThrow;
    } on Object {
      _playlists = before;
      notifyListeners();
      rethrow;
    }
  }

  /// Plays [songs] from [index] on, pausing Aeri if it is playing.
  void play(List<Song> songs, [int index = 0]) {
    if (AeriPlayer.instance?.isPlaying == true) {
      AeriPlayer.instance?.pause();
    }
    _tell(_phone.play(songs, index));
  }

  /// Pauses or resumes local playback, pausing Aeri if resuming.
  void toggle() {
    if (_playback?.isPlaying != true &&
        AeriPlayer.instance?.isPlaying == true) {
      AeriPlayer.instance?.pause();
    }
    _tell(_phone.toggle());
  }

  /// Temporarily lowers local playback volume while a rest timer chimes,
  /// preserving the user's previous volume across overlapping calls.
  Future<void> duckVolume({
    double factor = 0.25,
    Duration duration = const Duration(milliseconds: 1200),
  }) async {
    if (_playback?.isPlaying != true) return;
    if (_duckTimer == null || !_duckTimer!.isActive) {
      _preDuckVolume = await _phone.getVolume();
    }
    final target = (_preDuckVolume ?? 1.0) * factor;
    _tell(_phone.setVolume(target.clamp(0.0, 1.0)));
    _duckTimer?.cancel();
    _duckTimer = Timer(duration, () {
      final restore = _preDuckVolume ?? 1.0;
      _preDuckVolume = null;
      _tell(_phone.setVolume(restore));
    });
  }

  void next() => _tell(_phone.next());
  void previous() => _tell(_phone.previous());
  void seek(Duration position) => _tell(_phone.seek(position));

  void toggleShuffle() => _tell(_phone.shuffle(!(_playback?.shuffle ?? false)));

  /// Off, then all songs, then this one.
  void changeRepeat() {
    final repeat = _playback?.repeat ?? RepeatSongs.off;
    _tell(
      _phone.repeat(
        RepeatSongs.values[(repeat.index + 1) % RepeatSongs.values.length],
      ),
    );
  }

  /// The player answers with what it does now, not here.
  void _tell(Future<void> done) => unawaited(
    done.catchError(
      (Object e, StackTrace stack) =>
          _log.warning('The player failed', e, stack),
    ),
  );
}
