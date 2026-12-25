// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/utils/id_generator.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/music/data/aeri_library_repository.dart';
import 'package:opennutritracker/physiqueos/features/music/data/aeri_music.dart';

/// Built-in YouTube Music player powered by `aeri-core` and `AeriPlaybackService`.
class AeriPlayer extends ChangeNotifier {
  static final _log = Logger('AeriPlayer');

  final AeriMusic _music;
  final AeriLibraryRepository? _library;
  final VoidCallback? _onStartPlaying;

  AeriPlayback _playback = const AeriPlayback();
  Future<void>? _listens;

  /// Separate listenables for 500ms position ticks so metadata/queue widgets
  /// do not rebuild every tick.
  final ValueNotifier<int> positionNotifier = ValueNotifier<int>(0);
  final ValueNotifier<int> durationNotifier = ValueNotifier<int>(0);

  AeriHomeData? _home;
  String _selectedChipParams = '';
  bool _isLoadingHome = false;

  String _searchQuery = '';
  String _searchFilter = '';
  List<AeriShelf> _searchResults = const [];
  bool _isSearching = false;

  AeriBrowseData? _browseData;
  bool _isLoadingBrowse = false;

  AeriLyricsData? _lyrics;
  bool _isLoadingLyrics = false;

  List<AeriTrack> _likedTracks = const [];
  List<AeriPlaylist> _playlists = const [];
  List<AeriHistoryEntry> _history = const [];
  List<String> _searchHistory = const [];
  Map<String, WorkoutMusicPreset> _workoutPresets = const {};

  String? _cookie;
  String? _errorMessage;
  String? _lastRecordedTrackId;
  String? _lastPersistedQueueSignature;

  Timer? _sleepTimer;
  Timer? _sleepTick;
  DateTime? _sleepUntil;
  Timer? _duckTimer;
  double? _preDuckVolume;

  AeriPlayer(
    this._music, {
    AeriLibraryRepository? library,
    VoidCallback? onStartPlaying,
  }) : _library = library,
       _onStartPlaying = onStartPlaying;

  /// Null on anything but Android.
  static AeriPlayer? get instance =>
      !kIsWeb &&
          defaultTargetPlatform == TargetPlatform.android &&
          locator.isRegistered<AeriPlayer>()
      ? locator<AeriPlayer>()
      : null;

  AeriPlayback get playback => _playback;
  bool get isAvailable => _playback.available;
  AeriTrack? get currentTrack => _playback.track;
  bool get isPlaying => _playback.isPlaying;
  bool get isBuffering => _playback.isBuffering;
  bool get shuffle => _playback.shuffle;
  AeriRepeatMode get repeatMode => _playback.repeat;
  List<AeriQueueItem> get queue => _playback.queue;
  int get queueIndex => _playback.queueIndex;
  int get positionMs => positionNotifier.value;
  int get durationMs => durationNotifier.value;

  AeriHomeData? get home => _home;
  String get selectedChipParams => _selectedChipParams;
  bool get isLoadingHome => _isLoadingHome;

  String get searchQuery => _searchQuery;
  String get searchFilter => _searchFilter;
  List<AeriShelf> get searchResults => _searchResults;
  bool get isSearching => _isSearching;

  AeriBrowseData? get browseData => _browseData;
  bool get isLoadingBrowse => _isLoadingBrowse;

  AeriLyricsData? get lyrics => _lyrics;
  bool get isLoadingLyrics => _isLoadingLyrics;

  List<AeriTrack> get likedTracks => _likedTracks;
  List<AeriPlaylist> get playlists => _playlists;
  List<AeriHistoryEntry> get history => _history;
  List<String> get searchHistory => _searchHistory;
  Map<String, WorkoutMusicPreset> get workoutPresets => _workoutPresets;

  bool get isSignedIn => _cookie != null && _cookie!.isNotEmpty;
  String? get errorMessage => _errorMessage ?? _playback.error;

  Duration? get sleepTimerRemaining {
    final until = _sleepUntil;
    if (until == null) return null;
    final diff = until.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  /// Connects to `AeriPlaybackService`, loads persisted library, and restores
  /// queue if the service is idle.
  Future<void> load() => _listens ??= _init();

  Future<void> _init() async {
    try {
      _cookie = await _music.getCookie();
      await _loadLibrary();

      final initial = await _music.connect(
        AeriEventSink(
          onMetadata: _handleMetadata,
          onQueue: _handleQueue,
          onPlayback: _handlePlayback,
          onPosition: _handlePosition,
          onError: _handleError,
        ),
      );
      if (initial != null) {
        _playback = initial;
        positionNotifier.value = initial.positionMs;
        durationNotifier.value = initial.durationMs;
      }

      if (_playback.queue.isEmpty && _library != null) {
        final saved = await _library.getQueueSnapshot();
        if (saved != null && saved.entries.isNotEmpty) {
          await _music.restoreQueue(
            saved.entries,
            originalEntries: saved.originalEntries,
            currentQueueId: saved.currentQueueId,
            index: saved.index,
            shuffle: saved.shuffle,
            repeat: saved.repeat,
          );
        }
      }
      notifyListeners();
    } catch (e, stack) {
      _log.warning('Could not connect to Aeri music', e, stack);
      _listens = null;
    }
  }

  Future<void> _loadLibrary() async {
    final lib = _library;
    if (lib == null) return;
    _likedTracks = await lib.getLikedTracks();
    _playlists = await lib.getPlaylists();
    _history = await lib.getHistory();
    _searchHistory = await lib.getSearchHistory();
    _workoutPresets = await lib.getWorkoutPresets();
  }

  void _handleMetadata(AeriTrack? track) {
    final prevId = _playback.track?.id;
    _playback = _playback.copyWith(track: () => track);
    if (track != null && track.id != prevId) {
      _lyrics = null;
      unawaited(loadLyrics(track));
      if (_lastRecordedTrackId != track.id) {
        _lastRecordedTrackId = track.id;
        unawaited(_recordHistory(track));
      }
    }
    notifyListeners();
  }

  void _handleQueue(
    List<AeriQueueItem> queue,
    List<AeriQueueItem> originalQueue,
    String? currentQueueId,
    int index,
  ) {
    _playback = _playback.copyWith(
      queue: queue,
      originalQueue: originalQueue,
      currentQueueId: () => currentQueueId,
      queueIndex: index,
    );
    _persistQueueIfChanged();
    notifyListeners();
  }

  void _handlePlayback(AeriPlayback status) {
    final wasPlaying = _playback.isPlaying;
    final modeChanged =
        _playback.shuffle != status.shuffle ||
        _playback.repeat != status.repeat;
    _playback = _playback.copyWith(
      available: status.available,
      isPlaying: status.isPlaying,
      isBuffering: status.isBuffering,
      shuffle: status.shuffle,
      repeat: status.repeat,
    );
    positionNotifier.value = status.positionMs;
    durationNotifier.value = status.durationMs;
    if (!wasPlaying && status.isPlaying) {
      _onStartPlaying?.call();
    }
    if (modeChanged) _persistQueueIfChanged();
    notifyListeners();
  }

  void _handlePosition(int positionMs, int durationMs) {
    positionNotifier.value = positionMs;
    durationNotifier.value = durationMs;
  }

  void _handleError(String message) {
    _errorMessage = message;
    notifyListeners();
  }

  Future<void> _recordHistory(AeriTrack track) async {
    final lib = _library;
    if (lib == null) return;
    await lib.recordHistory(track);
    _history = await lib.getHistory();
    notifyListeners();
  }

  void _persistQueueIfChanged() {
    final lib = _library;
    if (lib == null || _playback.queue.isEmpty) return;
    final idx = _playback.queueIndex.clamp(0, _playback.queue.length - 1);
    final orig = _playback.originalQueue.isNotEmpty
        ? _playback.originalQueue
        : _playback.queue;
    final sig = [
      for (final e in _playback.queue) e.queueId,
      '|',
      for (final e in orig) e.queueId,
      '|',
      _playback.currentQueueId ?? '',
      idx,
      _playback.shuffle,
      _playback.repeat.name,
    ].join(',');
    if (sig == _lastPersistedQueueSignature) return;
    _lastPersistedQueueSignature = sig;
    unawaited(
      lib.saveQueueSnapshot(
        AeriQueueSnapshot(
          entries: _playback.queue,
          originalEntries: orig,
          currentQueueId: _playback.currentQueueId,
          index: idx,
          shuffle: _playback.shuffle,
          repeat: _playback.repeat,
        ),
      ),
    );
  }

  /// Loads the YouTube Music home feed, optionally filtered by chip [params].
  Future<void> loadHome({String params = ''}) async {
    _isLoadingHome = true;
    _selectedChipParams = params;
    _errorMessage = null;
    notifyListeners();
    try {
      _home = await _music.home(params: params);
    } catch (e, stack) {
      _log.warning('Aeri home failed', e, stack);
      _errorMessage = e.toString();
    } finally {
      _isLoadingHome = false;
      notifyListeners();
    }
  }

  /// Searches YouTube Music for [query], falling back to `songs` if unfiltered
  /// search returns no shelves.
  Future<void> search(
    String query, {
    String? filter,
    bool record = true,
  }) async {
    final activeFilter = filter ?? _searchFilter;
    _searchQuery = query;
    _searchFilter = activeFilter;
    if (query.trim().isEmpty) {
      _searchResults = const [];
      _isSearching = false;
      notifyListeners();
      return;
    }
    _isSearching = true;
    _errorMessage = null;
    notifyListeners();
    try {
      var results = await _music.search(query.trim(), filter: activeFilter);
      if (results.isEmpty && activeFilter.isEmpty) {
        results = await _music.search(query.trim(), filter: 'songs');
      }
      _searchResults = results;
      if (record && _library != null) {
        await _library.addSearchTerm(query.trim());
        _searchHistory = await _library.getSearchHistory();
      }
    } catch (e, stack) {
      _log.warning('Aeri search failed', e, stack);
      _errorMessage = e.toString();
    } finally {
      _isSearching = false;
      notifyListeners();
    }
  }

  Future<void> removeSearchTerm(String term) async {
    final lib = _library;
    if (lib == null) return;
    await lib.removeSearchTerm(term);
    _searchHistory = await lib.getSearchHistory();
    notifyListeners();
  }

  Future<void> clearSearchHistory() async {
    final lib = _library;
    if (lib == null) return;
    await lib.clearSearchHistory();
    _searchHistory = const [];
    notifyListeners();
  }

  /// Opens an album or playlist by [browseId].
  Future<void> openBrowse(String browseId) async {
    _isLoadingBrowse = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _browseData = await _music.browse(browseId);
    } catch (e, stack) {
      _log.warning('Aeri browse failed', e, stack);
      _errorMessage = e.toString();
    } finally {
      _isLoadingBrowse = false;
      notifyListeners();
    }
  }

  void closeBrowse() {
    _browseData = null;
    notifyListeners();
  }

  /// Plays [track] (with optional [queue]) and fetches lyrics.
  Future<void> playTrack(AeriTrack track, {List<AeriTrack>? queue}) async {
    _errorMessage = null;
    _lyrics = null;
    _onStartPlaying?.call();
    notifyListeners();
    try {
      await _music.playTrack(track, queue: queue);
      unawaited(loadLyrics(track));
    } catch (e, stack) {
      _log.warning('Aeri playTrack failed', e, stack);
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> playNext(AeriTrack track) => _music.playNext(track);
  Future<void> addToQueue(AeriTrack track) => _music.addToQueue(track);
  Future<void> removeFromQueue(int index) => _music.removeAt(index);
  Future<void> moveQueueItem(int from, int to) => _music.moveItem(from, to);
  Future<void> jumpToQueueIndex(int index) => _music.jumpTo(index);
  Future<void> clearUpcomingQueue() => _music.clearUpcoming();

  Future<void> toggleShuffle() => _music.setShuffle(!shuffle);

  Future<void> cycleRepeat() {
    final next = switch (repeatMode) {
      AeriRepeatMode.off => AeriRepeatMode.all,
      AeriRepeatMode.all => AeriRepeatMode.one,
      AeriRepeatMode.one => AeriRepeatMode.off,
    };
    return _music.setRepeat(next);
  }

  Future<void> setRepeatMode(AeriRepeatMode mode) => _music.setRepeat(mode);

  bool isLiked(String trackId) => _likedTracks.any((t) => t.id == trackId);

  Future<void> toggleLike(AeriTrack track) async {
    final lib = _library;
    if (lib == null) return;
    if (isLiked(track.id)) {
      await lib.unlikeTrack(track.id);
    } else {
      await lib.likeTrack(track);
    }
    _likedTracks = await lib.getLikedTracks();
    notifyListeners();
  }

  Future<AeriPlaylist?> createPlaylist(
    String name, {
    List<AeriTrack> initialTracks = const [],
  }) async {
    final lib = _library;
    if (lib == null) return null;
    final trimmed = name.trim();
    if (trimmed.isEmpty) return null;
    final playlist = AeriPlaylist(
      id: IdGenerator.getUniqueID(),
      name: trimmed,
      tracks: initialTracks,
    );
    await lib.savePlaylist(playlist);
    _playlists = await lib.getPlaylists();
    notifyListeners();
    return playlist;
  }

  Future<void> renamePlaylist(String id, String name) async {
    final lib = _library;
    if (lib == null) return;
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final idx = _playlists.indexWhere((p) => p.id == id);
    if (idx < 0) return;
    await lib.savePlaylist(_playlists[idx].copyWith(name: trimmed));
    _playlists = await lib.getPlaylists();
    notifyListeners();
  }

  Future<void> deletePlaylist(String id) async {
    final lib = _library;
    if (lib == null) return;
    await lib.deletePlaylist(id);
    _playlists = await lib.getPlaylists();
    notifyListeners();
  }

  Future<void> addTrackToPlaylist(String playlistId, AeriTrack track) async {
    final lib = _library;
    if (lib == null) return;
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx < 0) return;
    final current = _playlists[idx];
    await lib.savePlaylist(
      current.copyWith(tracks: [...current.tracks, track]),
    );
    _playlists = await lib.getPlaylists();
    notifyListeners();
  }

  Future<void> removeTrackFromPlaylist(String playlistId, int index) async {
    final lib = _library;
    if (lib == null) return;
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx < 0) return;
    final current = _playlists[idx];
    if (index < 0 || index >= current.tracks.length) return;
    final updated = [...current.tracks]..removeAt(index);
    await lib.savePlaylist(current.copyWith(tracks: updated));
    _playlists = await lib.getPlaylists();
    notifyListeners();
  }

  Future<void> reorderPlaylist(
    String playlistId,
    int oldIndex,
    int newIndex,
  ) async {
    final lib = _library;
    if (lib == null) return;
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx < 0) return;
    final tracks = [..._playlists[idx].tracks];
    final item = tracks.removeAt(oldIndex);
    tracks.insert(newIndex, item);
    await lib.savePlaylist(_playlists[idx].copyWith(tracks: tracks));
    _playlists = await lib.getPlaylists();
    notifyListeners();
  }

  Future<void> playPlaylist(
    List<AeriTrack> tracks, {
    bool shuffled = false,
  }) async {
    if (tracks.isEmpty) return;
    if (shuffled != shuffle) {
      await _music.setShuffle(shuffled);
    }
    await playTrack(tracks.first, queue: tracks);
  }

  Future<void> addPlaylistToQueue(List<AeriTrack> tracks) async {
    for (final track in tracks) {
      await _music.addToQueue(track);
    }
  }

  Future<void> clearHistory() async {
    final lib = _library;
    if (lib == null) return;
    await lib.clearHistory();
    _history = const [];
    notifyListeners();
  }

  Future<void> setWorkoutPreset(WorkoutMusicPreset preset) async {
    final lib = _library;
    if (lib == null) return;
    await lib.saveWorkoutPreset(preset);
    _workoutPresets = await lib.getWorkoutPresets();
    notifyListeners();
  }

  Future<void> removeWorkoutPreset(String targetId) async {
    final lib = _library;
    if (lib == null) return;
    await lib.deleteWorkoutPreset(targetId);
    _workoutPresets = await lib.getWorkoutPresets();
    notifyListeners();
  }

  WorkoutMusicPreset? presetForWorkout(String? routineId, String name) {
    if (routineId != null && _workoutPresets.containsKey(routineId)) {
      return _workoutPresets[routineId];
    }
    final normalized = name.trim().toLowerCase();
    for (final entry in _workoutPresets.entries) {
      if (normalized.contains(entry.key.toLowerCase())) {
        return entry.value;
      }
    }
    return null;
  }

  Future<void> playPreset(WorkoutMusicPreset preset) async {
    if (preset.sourceType == 'liked') {
      await playPlaylist(_likedTracks);
      return;
    }
    final playlist = _playlists
        .where((p) => p.id == preset.playlistId)
        .firstOrNull;
    if (playlist != null && playlist.tracks.isNotEmpty) {
      await playPlaylist(playlist.tracks);
    }
  }

  /// Fetches lyrics for [track].
  Future<void> loadLyrics(AeriTrack track) async {
    _isLoadingLyrics = true;
    notifyListeners();
    try {
      final result = await _music.lyrics(track);
      if (currentTrack?.id == track.id) {
        _lyrics = result;
      }
    } catch (e, stack) {
      _log.warning('Aeri lyrics failed', e, stack);
    } finally {
      _isLoadingLyrics = false;
      notifyListeners();
    }
  }

  /// Sets or clears a sleep timer that pauses Aeri playback when it expires.
  void setSleepTimer(Duration? duration) {
    _sleepTimer?.cancel();
    _sleepTick?.cancel();
    _sleepUntil = null;
    if (duration == null) {
      notifyListeners();
      return;
    }
    _sleepUntil = DateTime.now().add(duration);
    _sleepTimer = Timer(duration, () {
      _sleepUntil = null;
      _sleepTick?.cancel();
      pause();
      notifyListeners();
    });
    _sleepTick = Timer.periodic(const Duration(seconds: 30), (_) {
      notifyListeners();
    });
    notifyListeners();
  }

  /// Temporarily lowers Aeri playback volume (e.g. when a rest timer chimes),
  /// then restores the user's previous volume without pausing.
  Future<void> duckVolume({
    double factor = 0.25,
    Duration duration = const Duration(milliseconds: 1200),
  }) async {
    if (!isPlaying) return;
    if (_duckTimer == null || !_duckTimer!.isActive) {
      _preDuckVolume = await _music.getVolume();
    }
    final target = (_preDuckVolume ?? 1.0) * factor;
    _tell(_music.setVolume(target.clamp(0.0, 1.0)));
    _duckTimer?.cancel();
    _duckTimer = Timer(duration, () {
      final restore = _preDuckVolume ?? 1.0;
      _preDuckVolume = null;
      _tell(_music.setVolume(restore));
    });
  }

  /// Saves a YouTube Music cookie and reloads the home feed.
  Future<void> setCookie(String cookie) async {
    final trimmed = cookie.trim();
    _cookie = trimmed.isEmpty ? null : trimmed;
    await _music.setCookie(trimmed);
    notifyListeners();
    await loadHome(params: _selectedChipParams);
  }

  /// Opens Google sign-in for YouTube Music and reloads the home feed.
  Future<bool> signIn() async {
    final signedIn = await _music.signIn();
    if (!signedIn) return false;
    _cookie = await _music.getCookie();
    notifyListeners();
    await loadHome(params: _selectedChipParams);
    return true;
  }

  /// Signs out of YouTube Music and reloads the anonymous home feed.
  Future<void> signOut() async {
    _cookie = null;
    await _music.signOut();
    notifyListeners();
    await loadHome();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void toggle() {
    if (!isPlaying) _onStartPlaying?.call();
    _tell(_music.toggle());
  }

  void play() {
    _onStartPlaying?.call();
    _tell(_music.play());
  }

  void pause() => _tell(_music.pause());
  void next() => _tell(_music.next());
  void previous() => _tell(_music.previous());

  void seekTo(int positionMs) {
    positionNotifier.value = positionMs;
    _tell(_music.seekTo(positionMs));
  }

  void _tell(Future<void> done) => unawaited(
    done.catchError(
      (Object e, StackTrace stack) =>
          _log.warning('Aeri player command failed', e, stack),
    ),
  );

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _sleepTick?.cancel();
    _duckTimer?.cancel();
    positionNotifier.dispose();
    durationNotifier.dispose();
    super.dispose();
  }
}
