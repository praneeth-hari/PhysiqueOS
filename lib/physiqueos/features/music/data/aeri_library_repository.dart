// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:opennutritracker/physiqueos/core/store/json_records.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/music/data/aeri_music.dart';

/// A user-created playlist of Aeri tracks.
class AeriPlaylist {
  final String id;
  final String name;
  final List<AeriTrack> tracks;

  const AeriPlaylist({
    required this.id,
    required this.name,
    this.tracks = const [],
  });

  factory AeriPlaylist.fromJson(String id, Map<String, dynamic> json) =>
      AeriPlaylist(
        id: id,
        name: json['name'] as String? ?? 'Playlist',
        tracks: [
          for (final item in (json['tracks'] as List?) ?? const [])
            if (item is Map<String, dynamic>) AeriTrack.fromJson(item),
        ],
      );

  Map<String, dynamic> toJson() => {
    'name': name,
    'tracks': [for (final t in tracks) t.toJson()],
  };

  AeriPlaylist copyWith({String? name, List<AeriTrack>? tracks}) =>
      AeriPlaylist(
        id: id,
        name: name ?? this.name,
        tracks: tracks ?? this.tracks,
      );
}

/// A track entry in the playback history.
class AeriHistoryEntry {
  final String id;
  final AeriTrack track;
  final DateTime playedAt;

  const AeriHistoryEntry({
    required this.id,
    required this.track,
    required this.playedAt,
  });

  factory AeriHistoryEntry.fromJson(String id, Map<String, dynamic> json) =>
      AeriHistoryEntry(
        id: id,
        track: AeriTrack.fromJson(
          (json['track'] as Map?)?.cast<String, dynamic>() ?? const {},
        ),
        playedAt:
            DateTime.tryParse(json['playedAt'] as String? ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
      );

  Map<String, dynamic> toJson() => {
    'track': track.toJson(),
    'playedAt': playedAt.toIso8601String(),
  };
}

/// Persisted queue snapshot (without temporary stream URLs).
class AeriQueueSnapshot {
  final List<AeriQueueItem> entries;
  final List<AeriQueueItem> originalEntries;
  final String? currentQueueId;
  final int index;
  final bool shuffle;
  final AeriRepeatMode repeat;

  const AeriQueueSnapshot({
    this.entries = const [],
    this.originalEntries = const [],
    this.currentQueueId,
    this.index = 0,
    this.shuffle = false,
    this.repeat = AeriRepeatMode.off,
  });

  factory AeriQueueSnapshot.fromJson(Map<String, dynamic> json) {
    final entries = [
      for (final item in (json['entries'] as List?) ?? const [])
        if (item is Map) AeriQueueItem.fromMap(item),
    ];
    final originalEntries = [
      for (final item in (json['originalEntries'] as List?) ?? const [])
        if (item is Map) AeriQueueItem.fromMap(item),
    ];
    return AeriQueueSnapshot(
      entries: entries,
      originalEntries: originalEntries.isNotEmpty ? originalEntries : entries,
      currentQueueId: json['currentQueueId'] as String?,
      index: (json['index'] as num?)?.toInt() ?? 0,
      shuffle: json['shuffle'] == true,
      repeat: AeriRepeatMode.fromWire(json['repeat']),
    );
  }

  Map<String, dynamic> toJson() => {
    'entries': [for (final e in entries) e.toJson()],
    'originalEntries': [for (final e in originalEntries) e.toJson()],
    'currentQueueId': currentQueueId,
    'index': index,
    'shuffle': shuffle,
    'repeat': repeat.name,
  };
}

/// Associates a workout routine/category with a playlist or browse collection.
class WorkoutMusicPreset {
  final String targetId;
  final String sourceType; // 'playlist' | 'liked'
  final String? playlistId;
  final String label;
  final bool autoplay;

  const WorkoutMusicPreset({
    required this.targetId,
    required this.sourceType,
    this.playlistId,
    required this.label,
    this.autoplay = false,
  });

  factory WorkoutMusicPreset.fromJson(String id, Map<String, dynamic> json) =>
      WorkoutMusicPreset(
        targetId: id,
        sourceType: json['sourceType'] as String? ?? 'liked',
        playlistId: json['playlistId'] as String?,
        label: json['label'] as String? ?? '',
        autoplay: json['autoplay'] == true,
      );

  Map<String, dynamic> toJson() => {
    'sourceType': sourceType,
    'playlistId': playlistId,
    'label': label,
    'autoplay': autoplay,
  };
}

/// Profile-scoped persistence for Aeri liked songs, playlists, history,
/// search history, queue snapshot, and workout music presets.
class AeriLibraryRepository {
  static const _queueRecordId = 'current';
  static const _searchRecordId = 'recent';
  static const _maxHistory = 50;
  static const _maxSearchHistory = 20;

  final JsonRecords<Map<String, dynamic>> _liked;
  final JsonRecords<AeriPlaylist> _playlists;
  final JsonRecords<AeriHistoryEntry> _history;
  final JsonRecords<AeriQueueSnapshot> _queue;
  final JsonRecords<List<String>> _searches;
  final JsonRecords<WorkoutMusicPreset> _presets;

  AeriLibraryRepository(PhysiqueStore store)
    : _liked = JsonRecords(
        store,
        prefix: 'aeri-liked',
        fromJson: (_, json) => json,
        toJson: (m) => m,
      ),
      _playlists = JsonRecords(
        store,
        prefix: 'aeri-playlist',
        fromJson: AeriPlaylist.fromJson,
        toJson: (p) => p.toJson(),
      ),
      _history = JsonRecords(
        store,
        prefix: 'aeri-history',
        fromJson: AeriHistoryEntry.fromJson,
        toJson: (h) => h.toJson(),
      ),
      _queue = JsonRecords(
        store,
        prefix: 'aeri-queue',
        fromJson: (_, json) => AeriQueueSnapshot.fromJson(json),
        toJson: (q) => q.toJson(),
      ),
      _searches = JsonRecords(
        store,
        prefix: 'aeri-search',
        fromJson: (_, json) =>
            (json['terms'] as List?)?.cast<String>() ?? const [],
        toJson: (terms) => {'terms': terms},
      ),
      _presets = JsonRecords(
        store,
        prefix: 'aeri-workout-preset',
        fromJson: WorkoutMusicPreset.fromJson,
        toJson: (p) => p.toJson(),
      );

  Future<List<AeriTrack>> getLikedTracks() async {
    final all = await _liked.getAll();
    final entries = all.values.toList()
      ..sort((a, b) {
        final ta = a['likedAt'] as String? ?? '';
        final tb = b['likedAt'] as String? ?? '';
        return tb.compareTo(ta);
      });
    return [for (final m in entries) AeriTrack.fromJson(m)];
  }

  Future<void> likeTrack(AeriTrack track) => _liked.put(track.id, {
    ...track.toJson(),
    'likedAt': DateTime.now().toIso8601String(),
  });

  Future<void> unlikeTrack(String trackId) => _liked.delete(trackId);

  Future<List<AeriPlaylist>> getPlaylists() async {
    final all = await _playlists.getAll();
    return all.values.toList()..sort((a, b) => a.name.compareTo(b.name));
  }

  Future<void> savePlaylist(AeriPlaylist playlist) =>
      _playlists.put(playlist.id, playlist);

  Future<void> deletePlaylist(String id) => _playlists.delete(id);

  Future<List<AeriHistoryEntry>> getHistory() async {
    final all = await _history.getAll();
    final list = all.values.toList()
      ..sort((a, b) => b.playedAt.compareTo(a.playedAt));
    return list;
  }

  Future<void> recordHistory(AeriTrack track) async {
    final existing = await getHistory();
    if (existing.isNotEmpty &&
        existing.first.track.id == track.id &&
        DateTime.now().difference(existing.first.playedAt).inSeconds < 30) {
      return;
    }
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    await _history.put(
      id,
      AeriHistoryEntry(id: id, track: track, playedAt: DateTime.now()),
    );
    if (existing.length >= _maxHistory) {
      for (final old in existing.skip(_maxHistory - 1)) {
        await _history.delete(old.id);
      }
    }
  }

  Future<void> clearHistory() async {
    final all = await _history.getAll();
    for (final id in all.keys) {
      await _history.delete(id);
    }
  }

  Future<List<String>> getSearchHistory() async =>
      await _searches.get(_searchRecordId) ?? const [];

  Future<void> addSearchTerm(String term) async {
    final trimmed = term.trim();
    if (trimmed.isEmpty) return;
    final current = await getSearchHistory();
    final next = [
      trimmed,
      for (final t in current)
        if (t.toLowerCase() != trimmed.toLowerCase()) t,
    ].take(_maxSearchHistory).toList();
    await _searches.put(_searchRecordId, next);
  }

  Future<void> removeSearchTerm(String term) async {
    final current = await getSearchHistory();
    await _searches.put(_searchRecordId, [
      for (final t in current)
        if (t != term) t,
    ]);
  }

  Future<void> clearSearchHistory() => _searches.put(_searchRecordId, const []);

  Future<AeriQueueSnapshot?> getQueueSnapshot() => _queue.get(_queueRecordId);

  Future<void> saveQueueSnapshot(AeriQueueSnapshot snapshot) =>
      _queue.put(_queueRecordId, snapshot);

  Future<Map<String, WorkoutMusicPreset>> getWorkoutPresets() =>
      _presets.getAll();

  Future<void> saveWorkoutPreset(WorkoutMusicPreset preset) =>
      _presets.put(preset.targetId, preset);

  Future<void> deleteWorkoutPreset(String targetId) =>
      _presets.delete(targetId);
}
