// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/services.dart';

/// What the YouTube Music app on the phone does.
class YouTubePlayback {
  final bool isInstalled;

  /// Whether the user lets PhysiqueOS see it. Nothing else is known without.
  final bool hasAccess;
  final String? title;
  final String? artist;
  final bool isPlaying;

  const YouTubePlayback({
    this.isInstalled = true,
    required this.hasAccess,
    this.title,
    this.artist,
    this.isPlaying = false,
  });
}

/// The controls of the YouTube Music app. The songs play there, not here.
abstract class YouTubeMusic {
  /// Tells [onChange] how it is from now on; null for an unknown answer.
  Future<void> listen(void Function(YouTubePlayback? playback) onChange);

  Future<void> play();
  Future<void> pause();
  Future<void> next();
  Future<void> previous();
  Future<void> open();

  /// Where the user can install it.
  Future<void> install();

  /// Where the user allows PhysiqueOS to see it.
  Future<void> openAccessSettings();
}

/// [YouTubeMusic] over `PhysiqueYouTubeMusic.kt`.
class ChannelYouTubeMusic implements YouTubeMusic {
  static const _channel = MethodChannel('physiqueos/youtube-music');

  const ChannelYouTubeMusic();

  @override
  Future<void> listen(void Function(YouTubePlayback? playback) onChange) async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'state') onChange(_playback(call.arguments));
    });
    onChange(_playback(await _channel.invokeMethod<Object?>('state')));
  }

  static YouTubePlayback? _playback(Object? state) {
    if (state is! Map) return null;
    return YouTubePlayback(
      isInstalled: state['installed'] != false,
      hasAccess: state['access'] == true,
      title: state['title'] as String?,
      artist: state['artist'] as String?,
      isPlaying: state['isPlaying'] == true,
    );
  }

  @override
  Future<void> play() => _channel.invokeMethod('play');

  @override
  Future<void> pause() => _channel.invokeMethod('pause');

  @override
  Future<void> next() => _channel.invokeMethod('next');

  @override
  Future<void> previous() => _channel.invokeMethod('previous');

  @override
  Future<void> open() => _channel.invokeMethod('open');

  @override
  Future<void> install() => _channel.invokeMethod('install');

  @override
  Future<void> openAccessSettings() => _channel.invokeMethod('settings');
}
