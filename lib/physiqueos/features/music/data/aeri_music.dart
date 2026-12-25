// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';

import 'package:flutter/services.dart';

/// Repeat modes for Aeri YouTube Music playback.
enum AeriRepeatMode {
  off,
  all,
  one;

  static AeriRepeatMode fromWire(Object? value) => switch (value) {
    'one' => AeriRepeatMode.one,
    'all' => AeriRepeatMode.all,
    _ => AeriRepeatMode.off,
  };
}

/// A YouTube Music track returned by `aeri-core`.
class AeriTrack {
  final String id;
  final String title;
  final String artist;
  final String? album;
  final int? durationSec;
  final String thumbUrl;

  const AeriTrack({
    required this.id,
    required this.title,
    this.artist = '',
    this.album,
    this.durationSec,
    this.thumbUrl = '',
  });

  factory AeriTrack.fromJson(Map<String, dynamic> json) => AeriTrack(
    id: json['id'] as String? ?? '',
    title: json['title'] as String? ?? '',
    artist: json['artist'] as String? ?? '',
    album: (json['album'] as String?)?.isNotEmpty == true
        ? json['album'] as String
        : null,
    durationSec: (json['duration_sec'] ?? json['durationSec']) as int?,
    thumbUrl:
        (json['thumb_url'] as String?) ?? (json['thumbUrl'] as String?) ?? '',
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'artist': artist,
    'album': album,
    'durationSec': durationSec,
    'thumbUrl': thumbUrl,
  };

  Map<String, Object?> toMap() => toJson();
}

/// A single entry in the playback queue with a unique [queueId] so duplicate
/// songs are supported independently.
class AeriQueueItem {
  final String queueId;
  final AeriTrack track;

  const AeriQueueItem({required this.queueId, required this.track});

  factory AeriQueueItem.fromMap(Map<Object?, Object?> raw) {
    final map = raw.map((k, v) => MapEntry(k.toString(), v));
    return AeriQueueItem(
      queueId: map['queueId'] as String? ?? '',
      track: AeriTrack.fromJson(map),
    );
  }

  Map<String, dynamic> toJson() => {'queueId': queueId, ...track.toJson()};
}

/// A playlist, album, or artist card returned by `aeri-core`.
class AeriCardItem {
  final String id;
  final String title;
  final String subtitle;
  final String kind;
  final String thumbUrl;

  const AeriCardItem({
    required this.id,
    required this.title,
    this.subtitle = '',
    this.kind = 'playlist',
    this.thumbUrl = '',
  });

  factory AeriCardItem.fromJson(Map<String, dynamic> json) => AeriCardItem(
    id: json['id'] as String? ?? '',
    title: json['title'] as String? ?? '',
    subtitle: json['subtitle'] as String? ?? '',
    kind: json['kind'] as String? ?? 'playlist',
    thumbUrl: json['thumb_url'] as String? ?? '',
  );
}

/// A horizontal or vertical shelf of tracks and cards.
class AeriShelf {
  final String title;
  final List<AeriTrack> tracks;
  final List<AeriCardItem> cards;

  const AeriShelf({
    required this.title,
    this.tracks = const [],
    this.cards = const [],
  });

  factory AeriShelf.fromJson(Map<String, dynamic> json) => AeriShelf(
    title: json['title'] as String? ?? '',
    tracks: [
      for (final item in (json['tracks'] as List?) ?? const [])
        if (item is Map<String, dynamic>) AeriTrack.fromJson(item),
    ],
    cards: [
      for (final item in (json['cards'] as List?) ?? const [])
        if (item is Map<String, dynamic>) AeriCardItem.fromJson(item),
    ],
  );
}

/// A mood or genre filter chip on the Aeri home feed.
class AeriChip {
  final String title;
  final String params;

  const AeriChip({required this.title, required this.params});

  factory AeriChip.fromJson(Map<String, dynamic> json) => AeriChip(
    title: json['title'] as String? ?? '',
    params: json['params'] as String? ?? '',
  );
}

/// The YouTube Music home feed from `aeri-core`.
class AeriHomeData {
  final List<AeriChip> chips;
  final List<AeriShelf> shelves;

  const AeriHomeData({this.chips = const [], this.shelves = const []});

  factory AeriHomeData.fromJson(Map<String, dynamic> json) => AeriHomeData(
    chips: [
      for (final item in (json['chips'] as List?) ?? const [])
        if (item is Map<String, dynamic>) AeriChip.fromJson(item),
    ],
    shelves: [
      for (final item in (json['shelves'] as List?) ?? const [])
        if (item is Map<String, dynamic>) AeriShelf.fromJson(item),
    ],
  );
}

/// A browsed playlist or album from `aeri-core`.
class AeriBrowseData {
  final String title;
  final String subtitle;
  final String thumbUrl;
  final List<AeriTrack> tracks;

  const AeriBrowseData({
    required this.title,
    this.subtitle = '',
    this.thumbUrl = '',
    this.tracks = const [],
  });

  factory AeriBrowseData.fromJson(Map<String, dynamic> json) => AeriBrowseData(
    title: json['title'] as String? ?? '',
    subtitle: json['subtitle'] as String? ?? '',
    thumbUrl: json['thumb_url'] as String? ?? '',
    tracks: [
      for (final item in (json['tracks'] as List?) ?? const [])
        if (item is Map<String, dynamic>) AeriTrack.fromJson(item),
    ],
  );
}

/// A single synced or plain lyric line.
class AeriLyricLine {
  final int timeMs;
  final String text;

  const AeriLyricLine({required this.timeMs, required this.text});

  factory AeriLyricLine.fromJson(Map<String, dynamic> json) => AeriLyricLine(
    timeMs: (json['time_ms'] as num?)?.toInt() ?? 0,
    text: json['text'] as String? ?? '',
  );
}

/// Lyrics for a track from `aeri-core`.
class AeriLyricsData {
  final bool synced;
  final String source;
  final List<AeriLyricLine> lines;

  const AeriLyricsData({
    this.synced = false,
    this.source = 'LRCLib',
    this.lines = const [],
  });

  factory AeriLyricsData.fromJson(Map<String, dynamic> json) => AeriLyricsData(
    synced: json['synced'] == true,
    source: json['source'] as String? ?? 'LRCLib',
    lines: [
      for (final item in (json['lines'] as List?) ?? const [])
        if (item is Map<String, dynamic>) AeriLyricLine.fromJson(item),
    ],
  );
}

/// Current playback state from `AeriPlaybackService`.
class AeriPlayback {
  final bool available;
  final AeriTrack? track;
  final bool isPlaying;
  final bool isBuffering;
  final bool shuffle;
  final AeriRepeatMode repeat;
  final int positionMs;
  final int durationMs;
  final List<AeriQueueItem> queue;
  final List<AeriQueueItem> originalQueue;
  final String? currentQueueId;
  final int queueIndex;
  final String? error;

  const AeriPlayback({
    this.available = true,
    this.track,
    this.isPlaying = false,
    this.isBuffering = false,
    this.shuffle = false,
    this.repeat = AeriRepeatMode.off,
    this.positionMs = 0,
    this.durationMs = 0,
    this.queue = const [],
    this.originalQueue = const [],
    this.currentQueueId,
    this.queueIndex = -1,
    this.error,
  });

  AeriPlayback copyWith({
    bool? available,
    AeriTrack? Function()? track,
    bool? isPlaying,
    bool? isBuffering,
    bool? shuffle,
    AeriRepeatMode? repeat,
    int? positionMs,
    int? durationMs,
    List<AeriQueueItem>? queue,
    List<AeriQueueItem>? originalQueue,
    String? Function()? currentQueueId,
    int? queueIndex,
    String? Function()? error,
  }) => AeriPlayback(
    available: available ?? this.available,
    track: track != null ? track() : this.track,
    isPlaying: isPlaying ?? this.isPlaying,
    isBuffering: isBuffering ?? this.isBuffering,
    shuffle: shuffle ?? this.shuffle,
    repeat: repeat ?? this.repeat,
    positionMs: positionMs ?? this.positionMs,
    durationMs: durationMs ?? this.durationMs,
    queue: queue ?? this.queue,
    originalQueue: originalQueue ?? this.originalQueue,
    currentQueueId: currentQueueId != null
        ? currentQueueId()
        : this.currentQueueId,
    queueIndex: queueIndex ?? this.queueIndex,
    error: error != null ? error() : this.error,
  );
}

/// Callbacks for event-driven updates from `AeriPlaybackService`.
class AeriEventSink {
  final void Function(AeriTrack? track) onMetadata;
  final void Function(
    List<AeriQueueItem> queue,
    List<AeriQueueItem> originalQueue,
    String? currentQueueId,
    int index,
  )
  onQueue;
  final void Function(AeriPlayback status) onPlayback;
  final void Function(int positionMs, int durationMs) onPosition;
  final void Function(String message) onError;

  const AeriEventSink({
    required this.onMetadata,
    required this.onQueue,
    required this.onPlayback,
    required this.onPosition,
    required this.onError,
  });
}

/// Built-in YouTube Music client backed by `aeri-core` and Media3.
abstract class AeriMusic {
  Future<AeriPlayback?> connect(AeriEventSink sink);
  Future<AeriHomeData> home({String params = ''});
  Future<List<AeriShelf>> search(String query, {String filter = ''});
  Future<AeriBrowseData> browse(String browseId);
  Future<AeriLyricsData> lyrics(AeriTrack track);
  Future<void> playTrack(AeriTrack track, {List<AeriTrack>? queue});
  Future<void> playNext(AeriTrack track);
  Future<void> addToQueue(AeriTrack track);
  Future<void> removeAt(int index);
  Future<void> moveItem(int fromIndex, int toIndex);
  Future<void> jumpTo(int index);
  Future<void> clearUpcoming();
  Future<void> restoreQueue(
    List<AeriQueueItem> entries, {
    List<AeriQueueItem> originalEntries = const [],
    String? currentQueueId,
    required int index,
    required bool shuffle,
    required AeriRepeatMode repeat,
  });
  Future<void> setShuffle(bool enabled);
  Future<void> setRepeat(AeriRepeatMode mode);
  Future<double> getVolume();
  Future<void> setVolume(double volume);
  Future<void> play();
  Future<void> pause();
  Future<void> toggle();
  Future<void> next();
  Future<void> previous();
  Future<void> seekTo(int positionMs);
  Future<String?> getCookie();
  Future<void> setCookie(String cookie);
  Future<bool> signIn();
  Future<void> signOut();
}

/// [AeriMusic] over `PhysiqueAeriMusic.kt`.
class ChannelAeriMusic implements AeriMusic {
  static const _channel = MethodChannel('physiqueos/aeri-music');

  const ChannelAeriMusic();

  @override
  Future<AeriPlayback?> connect(AeriEventSink sink) async {
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'metadata':
          sink.onMetadata(_parseTrack(call.arguments));
        case 'queue':
          final (items, original, currentQueueId, index) = _parseQueue(
            call.arguments,
          );
          sink.onQueue(items, original, currentQueueId, index);
        case 'playback':
          final status = _parsePlayback(call.arguments);
          if (status != null) sink.onPlayback(status);
        case 'position':
          if (call.arguments is Map) {
            final map = call.arguments as Map;
            sink.onPosition(
              (map['positionMs'] as num?)?.toInt() ?? 0,
              (map['durationMs'] as num?)?.toInt() ?? 0,
            );
          }
        case 'error':
          if (call.arguments is String) {
            sink.onError(call.arguments as String);
          }
      }
    });

    final snap = await _channel.invokeMethod<Object?>('snapshot');
    if (snap is! Map) return null;
    final track = _parseTrack(snap['metadata']);
    final (queue, originalQueue, currentQueueId, queueIndex) = _parseQueue(
      snap['queue'],
    );
    final status = _parsePlayback(snap['playback']) ?? const AeriPlayback();
    return status.copyWith(
      available: snap['available'] != false,
      track: () => track,
      queue: queue,
      originalQueue: originalQueue,
      currentQueueId: () => currentQueueId,
      queueIndex: queueIndex,
    );
  }

  static AeriTrack? _parseTrack(Object? raw) {
    if (raw is! Map) return null;
    final trackRaw = raw['track'];
    if (trackRaw is! Map) return null;
    return AeriTrack.fromJson(
      trackRaw.map((k, v) => MapEntry(k.toString(), v)),
    );
  }

  static (List<AeriQueueItem>, List<AeriQueueItem>, String?, int) _parseQueue(
    Object? raw,
  ) {
    if (raw is! Map) return (const [], const [], null, -1);
    final list = raw['queue'] as List? ?? const [];
    final origList = raw['originalQueue'] as List? ?? const [];
    final items = [
      for (final item in list)
        if (item is Map) AeriQueueItem.fromMap(item),
    ];
    final originalItems = [
      for (final item in origList)
        if (item is Map) AeriQueueItem.fromMap(item),
    ];
    final currentQueueId = raw['currentQueueId'] as String?;
    final index = (raw['queueIndex'] as num?)?.toInt() ?? -1;
    return (items, originalItems, currentQueueId, index);
  }

  static AeriPlayback? _parsePlayback(Object? raw) {
    if (raw is! Map) return null;
    return AeriPlayback(
      available: raw['available'] != false,
      isPlaying: raw['isPlaying'] == true,
      isBuffering: raw['isBuffering'] == true,
      shuffle: raw['shuffle'] == true,
      repeat: AeriRepeatMode.fromWire(raw['repeat']),
      positionMs: (raw['positionMs'] as num?)?.toInt() ?? 0,
      durationMs: (raw['durationMs'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  Future<AeriHomeData> home({String params = ''}) async {
    final raw = await _channel.invokeMethod<String>('home', {'params': params});
    final decoded = jsonDecode(raw ?? '{}') as Map<String, dynamic>;
    return AeriHomeData.fromJson(decoded);
  }

  @override
  Future<List<AeriShelf>> search(String query, {String filter = ''}) async {
    final raw = await _channel.invokeMethod<String>('search', {
      'query': query,
      'filter': filter,
    });
    final list = jsonDecode(raw ?? '[]') as List;
    return [
      for (final item in list)
        if (item is Map<String, dynamic>) AeriShelf.fromJson(item),
    ];
  }

  @override
  Future<AeriBrowseData> browse(String browseId) async {
    final raw = await _channel.invokeMethod<String>('browse', {
      'browseId': browseId,
    });
    final decoded = jsonDecode(raw ?? '{}') as Map<String, dynamic>;
    return AeriBrowseData.fromJson(decoded);
  }

  @override
  Future<AeriLyricsData> lyrics(AeriTrack track) async {
    final raw = await _channel.invokeMethod<String>('lyrics', {
      'title': track.title,
      'artist': track.artist,
      'album': track.album ?? '',
      'durationSec': track.durationSec ?? 0,
    });
    final decoded = jsonDecode(raw ?? '{}') as Map<String, dynamic>;
    return AeriLyricsData.fromJson(decoded);
  }

  @override
  Future<void> playTrack(AeriTrack track, {List<AeriTrack>? queue}) =>
      _channel.invokeMethod('playTrack', {
        'track': track.toMap(),
        'queue': queue?.map((t) => t.toMap()).toList(),
      });

  @override
  Future<void> playNext(AeriTrack track) =>
      _channel.invokeMethod('playNext', {'track': track.toMap()});

  @override
  Future<void> addToQueue(AeriTrack track) =>
      _channel.invokeMethod('addToQueue', {'track': track.toMap()});

  @override
  Future<void> removeAt(int index) =>
      _channel.invokeMethod('removeAt', {'index': index});

  @override
  Future<void> moveItem(int fromIndex, int toIndex) =>
      _channel.invokeMethod('moveItem', {'from': fromIndex, 'to': toIndex});

  @override
  Future<void> jumpTo(int index) =>
      _channel.invokeMethod('jumpTo', {'index': index});

  @override
  Future<void> clearUpcoming() => _channel.invokeMethod('clearUpcoming');

  @override
  Future<void> restoreQueue(
    List<AeriQueueItem> entries, {
    List<AeriQueueItem> originalEntries = const [],
    String? currentQueueId,
    required int index,
    required bool shuffle,
    required AeriRepeatMode repeat,
  }) => _channel.invokeMethod('restoreQueue', {
    'entries': entries.map((e) => e.toJson()).toList(),
    'originalEntries': originalEntries.map((e) => e.toJson()).toList(),
    'currentQueueId': currentQueueId,
    'index': index,
    'shuffle': shuffle,
    'repeat': repeat.name,
  });

  @override
  Future<void> setShuffle(bool enabled) =>
      _channel.invokeMethod('setShuffle', {'enabled': enabled});

  @override
  Future<void> setRepeat(AeriRepeatMode mode) =>
      _channel.invokeMethod('setRepeat', {'mode': mode.name});

  @override
  Future<double> getVolume() async =>
      await _channel.invokeMethod<double>('getVolume') ?? 1.0;

  @override
  Future<void> setVolume(double volume) =>
      _channel.invokeMethod('setVolume', {'volume': volume});

  @override
  Future<void> play() => _channel.invokeMethod('play');

  @override
  Future<void> pause() => _channel.invokeMethod('pause');

  @override
  Future<void> toggle() => _channel.invokeMethod('toggle');

  @override
  Future<void> next() => _channel.invokeMethod('next');

  @override
  Future<void> previous() => _channel.invokeMethod('previous');

  @override
  Future<void> seekTo(int positionMs) =>
      _channel.invokeMethod('seekTo', {'positionMs': positionMs});

  @override
  Future<String?> getCookie() => _channel.invokeMethod<String>('getCookie');

  @override
  Future<void> setCookie(String cookie) =>
      _channel.invokeMethod('setCookie', {'cookie': cookie});

  @override
  Future<bool> signIn() async =>
      await _channel.invokeMethod<bool>('signIn') ?? false;

  @override
  Future<void> signOut() => _channel.invokeMethod('signOut');
}
