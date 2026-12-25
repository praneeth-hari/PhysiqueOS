// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/services.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/song.dart';
import 'package:permission_handler/permission_handler.dart';

/// The songs on the phone, and what plays them.
abstract class PhoneMusic {
  Future<bool> isAllowed();

  /// Asks the user, if Android still lets the app ask.
  Future<bool> askToAllow();

  /// Where the user can allow it after having refused.
  Future<void> openSettings();

  Future<List<Song>> songs();

  /// Tells [onChange] what plays from now on; null for nothing.
  Future<void> listen(void Function(Playback? playback) onChange);

  Future<void> play(List<Song> songs, int index);
  Future<void> toggle();
  Future<void> next();

  /// Back to the start of the song, or to the one before when it only began.
  Future<void> previous();
  Future<void> seek(Duration position);
  Future<void> shuffle(bool on);
  Future<void> repeat(RepeatSongs repeat);
  Future<double> getVolume();
  Future<void> setVolume(double volume);
}

/// [PhoneMusic] over `PhysiqueMusic.kt`.
class ChannelPhoneMusic implements PhoneMusic {
  static const _channel = MethodChannel('physiqueos/music');

  const ChannelPhoneMusic();

  // The second is what Android 12 and older ask for. Each is refused, without
  // a question, on the phones of the other.
  @override
  Future<bool> isAllowed() async =>
      await Permission.audio.isGranted || await Permission.storage.isGranted;

  @override
  Future<bool> askToAllow() async =>
      await Permission.audio.request().isGranted ||
      await Permission.storage.request().isGranted;

  @override
  Future<void> openSettings() => openAppSettings();

  @override
  Future<List<Song>> songs() async => [
    for (final song
        in await _channel.invokeListMethod<Map<Object?, Object?>>('songs') ??
            const <Map<Object?, Object?>>[])
      Song(
        song['id']! as int,
        song['title'] as String? ?? '',
        artist: song['artist'] as String?,
        duration: Duration(milliseconds: song['duration'] as int? ?? 0),
        album: song['album'] as int?,
      ),
  ];

  @override
  Future<void> listen(void Function(Playback? playback) onChange) async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'state') onChange(_playback(call.arguments));
    });
    onChange(_playback(await _channel.invokeMethod<Object?>('state')));
  }

  static Playback? _playback(Object? state) {
    if (state is! Map || state['id'] is! int) return null;
    return Playback(
      songId: state['id'] as int,
      index: state['index'] as int,
      count: state['count'] as int,
      isPlaying: state['isPlaying'] as bool,
      shuffle: state['shuffle'] as bool,
      repeat: RepeatSongs.values.byName(state['repeat'] as String),
      failed: state['failed'] as bool,
      position: Duration(milliseconds: state['position'] as int),
      at: DateTime.now(),
    );
  }

  @override
  Future<void> play(List<Song> songs, int index) =>
      _channel.invokeMethod('play', {
        'songs': [
          for (final song in songs)
            {
              'id': song.id,
              'title': song.title,
              'artist': song.artist,
              'album': song.album,
            },
        ],
        'index': index,
      });

  @override
  Future<void> toggle() => _channel.invokeMethod('toggle');

  @override
  Future<void> next() => _channel.invokeMethod('next');

  @override
  Future<void> previous() => _channel.invokeMethod('previous');

  @override
  Future<void> seek(Duration position) =>
      _channel.invokeMethod('seek', position.inMilliseconds);

  @override
  Future<void> shuffle(bool on) => _channel.invokeMethod('shuffle', on);

  @override
  Future<void> repeat(RepeatSongs repeat) =>
      _channel.invokeMethod('repeat', repeat.name);

  @override
  Future<double> getVolume() async =>
      await _channel.invokeMethod<double>('getVolume') ?? 1.0;

  @override
  Future<void> setVolume(double volume) =>
      _channel.invokeMethod('setVolume', volume);
}
