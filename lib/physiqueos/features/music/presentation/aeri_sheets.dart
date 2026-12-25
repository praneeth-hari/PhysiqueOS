// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:opennutritracker/physiqueos/features/music/data/aeri_music.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/aeri_player.dart';

const aeriBg = Color(0xFF0E0D12);
const aeriSurface = Color(0xFF1B1A22);
const aeriLavender = Color(0xFFC7A4F5);
const aeriAmber = Color(0xFFF5C451);
const aeriInk = Color(0xFF14082E);

/// Cached network artwork for Aeri tracks, albums, and playlists.
class AeriArtwork extends StatelessWidget {
  final String url;
  final double size;
  final double radius;
  final bool circular;

  const AeriArtwork({
    super.key,
    required this.url,
    this.size = 48,
    this.radius = 12,
    this.circular = false,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: aeriSurface,
        shape: circular ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circular ? null : BorderRadius.circular(radius),
      ),
      child: Icon(
        Icons.music_note_rounded,
        color: aeriLavender,
        size: size * 0.48,
      ),
    );
    if (url.isEmpty) return fallback;
    final image = CachedNetworkImage(
      imageUrl: url,
      width: size,
      height: size,
      fit: BoxFit.cover,
      placeholder: (_, _) => fallback,
      errorWidget: (_, _, _) => fallback,
    );
    return circular
        ? ClipOval(child: image)
        : ClipRRect(borderRadius: BorderRadius.circular(radius), child: image);
  }
}

/// Shows track actions: Play Next, Add to Queue, Like/Unlike, Add to Playlist.
Future<void> showAeriTrackMenu(
  BuildContext context,
  AeriPlayer player,
  AeriTrack track,
) async {
  final liked = player.isLiked(track.id);
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: aeriSurface,
    builder: (sheetCtx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: AeriArtwork(url: track.thumbUrl, size: 44, radius: 8),
            title: Text(
              track.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              track.artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white60),
            ),
          ),
          const Divider(color: Colors.white12, height: 1),
          ListTile(
            leading: const Icon(
              Icons.playlist_play_rounded,
              color: aeriLavender,
            ),
            title: const Text(
              'Play Next',
              style: TextStyle(color: Colors.white),
            ),
            onTap: () {
              Navigator.pop(sheetCtx);
              player.playNext(track);
            },
          ),
          ListTile(
            leading: const Icon(Icons.queue_music_rounded, color: aeriLavender),
            title: const Text(
              'Add to Queue',
              style: TextStyle(color: Colors.white),
            ),
            onTap: () {
              Navigator.pop(sheetCtx);
              player.addToQueue(track);
            },
          ),
          ListTile(
            leading: Icon(
              liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: liked ? aeriLavender : Colors.white70,
            ),
            title: Text(
              liked ? 'Remove from Liked Songs' : 'Like Song',
              style: const TextStyle(color: Colors.white),
            ),
            onTap: () {
              Navigator.pop(sheetCtx);
              player.toggleLike(track);
            },
          ),
          ListTile(
            leading: const Icon(
              Icons.playlist_add_rounded,
              color: Colors.white70,
            ),
            title: const Text(
              'Add to Playlist',
              style: TextStyle(color: Colors.white),
            ),
            onTap: () {
              Navigator.pop(sheetCtx);
              showAddToPlaylistDialog(context, player, track);
            },
          ),
        ],
      ),
    ),
  );
}

/// Dialog to pick an existing playlist or create a new one for [track].
Future<void> showAddToPlaylistDialog(
  BuildContext context,
  AeriPlayer player,
  AeriTrack track,
) async {
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: aeriSurface,
    builder: (ctx) => SafeArea(
      child: ListenableBuilder(
        listenable: player,
        builder: (ctx, _) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(
                Icons.add_circle_outline,
                color: aeriLavender,
              ),
              title: const Text(
                'Create New Playlist',
                style: TextStyle(
                  color: aeriLavender,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () async {
                Navigator.pop(ctx);
                await showCreatePlaylistDialog(
                  context,
                  player,
                  initialTracks: [track],
                );
              },
            ),
            for (final pl in player.playlists)
              ListTile(
                leading: const Icon(
                  Icons.queue_music_rounded,
                  color: Colors.white70,
                ),
                title: Text(
                  pl.name,
                  style: const TextStyle(color: Colors.white),
                ),
                subtitle: Text(
                  '${pl.tracks.length} songs',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  player.addTrackToPlaylist(pl.id, track);
                },
              ),
          ],
        ),
      ),
    ),
  );
}

/// Prompts for a new playlist name and creates it.
Future<void> showCreatePlaylistDialog(
  BuildContext context,
  AeriPlayer player, {
  List<AeriTrack> initialTracks = const [],
}) async {
  final controller = TextEditingController();
  final name = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('New Playlist'),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: const InputDecoration(hintText: 'e.g. Heavy Lifting'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, controller.text),
          child: const Text('Create'),
        ),
      ],
    ),
  );
  controller.dispose();
  if (name != null && name.trim().isNotEmpty) {
    await player.createPlaylist(name, initialTracks: initialTracks);
  }
}

/// Bottom sheet displaying the live Up Next queue with reorder & remove.
Future<void> showAeriQueueSheet(BuildContext context, AeriPlayer player) =>
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: aeriBg,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.92,
        builder: (ctx, _) => _AeriQueueSheetBody(player),
      ),
    );

class _AeriQueueSheetBody extends StatelessWidget {
  final AeriPlayer player;

  const _AeriQueueSheetBody(this.player);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: player,
    builder: (context, _) {
      final queue = player.queue;
      final currentIndex = player.queueIndex;
      final upcomingStart = currentIndex >= 0 ? currentIndex + 1 : 0;
      final upcoming = upcomingStart < queue.length
          ? queue.sublist(upcomingStart)
          : const <AeriQueueItem>[];

      return SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Up Next (${queue.length})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (upcoming.isNotEmpty)
                    Semantics(
                      identifier: 'aeri-queue-clear',
                      child: TextButton(
                        onPressed: player.clearUpcomingQueue,
                        child: const Text(
                          'Clear upcoming',
                          style: TextStyle(color: aeriLavender),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (currentIndex >= 0 && currentIndex < queue.length)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: aeriSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: aeriLavender.withValues(alpha: 0.4),
                  ),
                ),
                child: ListTile(
                  leading: AeriArtwork(
                    url: queue[currentIndex].track.thumbUrl,
                    size: 46,
                    radius: 8,
                  ),
                  title: Text(
                    queue[currentIndex].track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: aeriLavender,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    queue[currentIndex].track.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                  trailing: const Icon(
                    Icons.graphic_eq_rounded,
                    color: aeriLavender,
                  ),
                ),
              ),
            Expanded(
              child: upcoming.isEmpty
                  ? const Center(
                      child: Text(
                        'No upcoming tracks',
                        style: TextStyle(color: Colors.white54),
                      ),
                    )
                  : ReorderableListView.builder(
                      itemCount: upcoming.length,
                      onReorderItem: (oldIdx, newIdx) {
                        player.moveQueueItem(
                          upcomingStart + oldIdx,
                          upcomingStart + newIdx,
                        );
                      },
                      itemBuilder: (context, index) {
                        final entry = upcoming[index];
                        final realIndex = upcomingStart + index;
                        return ListTile(
                          key: ValueKey(entry.queueId),
                          leading: AeriArtwork(
                            url: entry.track.thumbUrl,
                            size: 44,
                            radius: 8,
                          ),
                          title: Text(
                            entry.track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            entry.track.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 12,
                            ),
                          ),
                          onTap: () => player.jumpToQueueIndex(realIndex),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.close_rounded,
                                  color: Colors.white54,
                                  size: 20,
                                ),
                                onPressed: () =>
                                    player.removeFromQueue(realIndex),
                              ),
                              ReorderableDragStartListener(
                                index: index,
                                child: const Icon(
                                  Icons.drag_handle_rounded,
                                  color: Colors.white38,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      );
    },
  );
}

/// Full-screen synchronized lyrics view with auto-scroll and tap-to-seek.
class AeriLyricsScreen extends StatefulWidget {
  final AeriPlayer player;

  const AeriLyricsScreen(this.player, {super.key});

  static Future<void> open(BuildContext context, AeriPlayer player) =>
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => AeriLyricsScreen(player)));

  @override
  State<AeriLyricsScreen> createState() => _AeriLyricsScreenState();
}

class _AeriLyricsScreenState extends State<AeriLyricsScreen> {
  final _scroll = ScrollController();
  List<GlobalKey> _lineKeys = const [];
  int _lastActive = -1;

  @override
  void initState() {
    super.initState();
    final track = widget.player.currentTrack;
    if (track != null &&
        widget.player.lyrics == null &&
        !widget.player.isLoadingLyrics) {
      widget.player.loadLyrics(track);
    }
    widget.player.positionNotifier.addListener(_onPosition);
  }

  @override
  void dispose() {
    widget.player.positionNotifier.removeListener(_onPosition);
    _scroll.dispose();
    super.dispose();
  }

  void _ensureKeys(int count) {
    if (_lineKeys.length == count) return;
    _lineKeys = List.generate(count, (_) => GlobalKey());
    _lastActive = -1;
  }

  void _onPosition() {
    final lyrics = widget.player.lyrics;
    if (lyrics == null || !lyrics.synced || lyrics.lines.isEmpty) return;
    final pos = widget.player.positionNotifier.value;
    var active = 0;
    for (var i = 0; i < lyrics.lines.length; i++) {
      if (lyrics.lines[i].timeMs <= pos) active = i;
    }
    if (active != _lastActive && active < _lineKeys.length) {
      _lastActive = active;
      final ctx = _lineKeys[active].currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.35,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.player,
    builder: (context, _) {
      final track = widget.player.currentTrack;
      final lyrics = widget.player.lyrics;
      return Scaffold(
        backgroundColor: aeriBg,
        appBar: AppBar(
          backgroundColor: aeriBg,
          foregroundColor: Colors.white,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                track?.title ?? 'Lyrics',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 16),
              ),
              if (track != null)
                Text(
                  track.artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                ),
            ],
          ),
        ),
        body: widget.player.isLoadingLyrics
            ? const Center(
                child: CircularProgressIndicator(color: aeriLavender),
              )
            : lyrics == null || lyrics.lines.isEmpty
            ? const Center(
                child: Text(
                  'No lyrics found for this track',
                  style: TextStyle(color: Colors.white60),
                ),
              )
            : ValueListenableBuilder<int>(
                valueListenable: widget.player.positionNotifier,
                builder: (context, posMs, _) {
                  _ensureKeys(lyrics.lines.length);
                  var active = -1;
                  if (lyrics.synced) {
                    active = 0;
                    for (var i = 0; i < lyrics.lines.length; i++) {
                      if (lyrics.lines[i].timeMs <= posMs) active = i;
                    }
                  }
                  return ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 24,
                    ),
                    itemCount: lyrics.lines.length,
                    itemBuilder: (context, index) {
                      final line = lyrics.lines[index];
                      final isActive = index == active;
                      return Container(
                        key: _lineKeys[index],
                        child: InkWell(
                          onTap: lyrics.synced
                              ? () => widget.player.seekTo(line.timeMs)
                              : null,
                          borderRadius: BorderRadius.circular(10),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 8,
                            ),
                            child: Text(
                              line.text,
                              style: TextStyle(
                                color: isActive
                                    ? aeriLavender
                                    : lyrics.synced
                                    ? Colors.white54
                                    : Colors.white,
                                fontSize: isActive ? 20 : 17,
                                fontWeight: isActive
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
      );
    },
  );
}

/// Library view for Liked Songs, Custom Playlists, and Recently Played.
class AeriLibraryView extends StatelessWidget {
  final AeriPlayer player;

  const AeriLibraryView({super.key, required this.player});

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: Column(
      children: [
        const TabBar(
          indicatorColor: aeriLavender,
          labelColor: aeriLavender,
          unselectedLabelColor: Colors.white60,
          tabs: [
            Tab(text: 'Liked'),
            Tab(text: 'Playlists'),
            Tab(text: 'Recent'),
          ],
        ),
        Expanded(
          child: TabBarView(
            children: [
              _LikedTab(player),
              _PlaylistsTab(player),
              _RecentTab(player),
            ],
          ),
        ),
      ],
    ),
  );
}

class _LikedTab extends StatelessWidget {
  final AeriPlayer player;

  const _LikedTab(this.player);

  @override
  Widget build(BuildContext context) {
    final liked = player.likedTracks;
    if (liked.isEmpty) {
      return const Center(
        child: Text(
          'Tap the heart on any song to save it here',
          style: TextStyle(color: Colors.white54),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 92),
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            spacing: 10,
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: aeriLavender,
                    foregroundColor: aeriInk,
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () => player.playPlaylist(liked),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text('Play All (${liked.length})'),
                ),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: aeriLavender,
                  side: const BorderSide(color: aeriLavender),
                  shape: const StadiumBorder(),
                ),
                onPressed: () => player.playPlaylist(liked, shuffled: true),
                icon: const Icon(Icons.shuffle_rounded),
                label: const Text('Shuffle'),
              ),
            ],
          ),
        ),
        for (final track in liked)
          ListTile(
            leading: AeriArtwork(url: track.thumbUrl, size: 48, radius: 10),
            title: Text(
              track.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white),
            ),
            subtitle: Text(
              track.artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white60, fontSize: 12),
            ),
            onTap: () => player.playTrack(track, queue: liked),
            trailing: IconButton(
              icon: const Icon(Icons.more_vert_rounded, color: Colors.white60),
              onPressed: () => showAeriTrackMenu(context, player, track),
            ),
          ),
      ],
    );
  }
}

class _PlaylistsTab extends StatelessWidget {
  final AeriPlayer player;

  const _PlaylistsTab(this.player);

  @override
  Widget build(BuildContext context) {
    final playlists = player.playlists;
    return ListView(
      padding: const EdgeInsets.only(bottom: 92),
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: aeriLavender,
              foregroundColor: aeriInk,
              shape: const StadiumBorder(),
            ),
            onPressed: () => showCreatePlaylistDialog(context, player),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Create Playlist'),
          ),
        ),
        if (playlists.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: Text(
                'Create workout playlists like Heavy Lifting or Cardio',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54),
              ),
            ),
          ),
        for (final pl in playlists)
          ListTile(
            leading: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: aeriSurface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.queue_music_rounded, color: aeriLavender),
            ),
            title: Text(
              pl.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              '${pl.tracks.length} songs',
              style: const TextStyle(color: Colors.white60, fontSize: 12),
            ),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => _AeriPlaylistDetailScreen(
                  player: player,
                  playlistId: pl.id,
                ),
              ),
            ),
            trailing: IconButton(
              icon: const Icon(Icons.play_arrow_rounded, color: aeriLavender),
              onPressed: pl.tracks.isEmpty
                  ? null
                  : () => player.playPlaylist(pl.tracks),
            ),
          ),
      ],
    );
  }
}

class _AeriPlaylistDetailScreen extends StatelessWidget {
  final AeriPlayer player;
  final String playlistId;

  const _AeriPlaylistDetailScreen({
    required this.player,
    required this.playlistId,
  });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: player,
    builder: (context, _) {
      final pl = player.playlists.where((p) => p.id == playlistId).firstOrNull;
      if (pl == null) {
        return const Scaffold(
          backgroundColor: aeriBg,
          body: Center(
            child: Text(
              'Playlist deleted',
              style: TextStyle(color: Colors.white60),
            ),
          ),
        );
      }
      return Scaffold(
        backgroundColor: aeriBg,
        appBar: AppBar(
          backgroundColor: aeriBg,
          foregroundColor: Colors.white,
          title: Text(pl.name),
          actions: [
            IconButton(
              tooltip: 'Rename',
              icon: const Icon(Icons.edit_rounded),
              onPressed: () async {
                final c = TextEditingController(text: pl.name);
                final next = await showDialog<String>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Rename Playlist'),
                    content: TextField(controller: c, autofocus: true),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(
                          MaterialLocalizations.of(ctx).cancelButtonLabel,
                        ),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, c.text),
                        child: const Text('Save'),
                      ),
                    ],
                  ),
                );
                c.dispose();
                if (next != null) await player.renamePlaylist(pl.id, next);
              },
            ),
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async {
                Navigator.pop(context);
                await player.deletePlaylist(pl.id);
              },
            ),
          ],
        ),
        body: Column(
          children: [
            if (pl.tracks.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: aeriLavender,
                          foregroundColor: aeriInk,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: () => player.playPlaylist(pl.tracks),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('Play'),
                      ),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: aeriLavender,
                        side: const BorderSide(color: aeriLavender),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () =>
                          player.playPlaylist(pl.tracks, shuffled: true),
                      icon: const Icon(Icons.shuffle_rounded),
                      label: const Text('Shuffle'),
                    ),
                    IconButton(
                      tooltip: 'Add all to queue',
                      color: Colors.white70,
                      icon: const Icon(Icons.queue_music_rounded),
                      onPressed: () => player.addPlaylistToQueue(pl.tracks),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: pl.tracks.isEmpty
                  ? const Center(
                      child: Text(
                        'No songs yet. Use the menu on any track to add it here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white54),
                      ),
                    )
                  : ReorderableListView.builder(
                      itemCount: pl.tracks.length,
                      onReorderItem: (o, n) =>
                          player.reorderPlaylist(pl.id, o, n),
                      itemBuilder: (context, index) {
                        final track = pl.tracks[index];
                        var occurrence = 0;
                        for (var i = 0; i < index; i++) {
                          if (pl.tracks[i].id == track.id) occurrence++;
                        }
                        return ListTile(
                          key: ValueKey('${pl.id}:${track.id}:$occurrence'),
                          leading: AeriArtwork(
                            url: track.thumbUrl,
                            size: 44,
                            radius: 8,
                          ),
                          title: Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white),
                          ),
                          subtitle: Text(
                            track.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 12,
                            ),
                          ),
                          onTap: () =>
                              player.playTrack(track, queue: pl.tracks),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.close_rounded,
                                  color: Colors.white54,
                                  size: 20,
                                ),
                                onPressed: () => player.removeTrackFromPlaylist(
                                  pl.id,
                                  index,
                                ),
                              ),
                              ReorderableDragStartListener(
                                index: index,
                                child: const Icon(
                                  Icons.drag_handle_rounded,
                                  color: Colors.white38,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      );
    },
  );
}

class _RecentTab extends StatelessWidget {
  final AeriPlayer player;

  const _RecentTab(this.player);

  @override
  Widget build(BuildContext context) {
    final history = player.history;
    if (history.isEmpty) {
      return const Center(
        child: Text(
          'Songs you play will appear here',
          style: TextStyle(color: Colors.white54),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 92),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${history.length} recent tracks',
                  style: const TextStyle(color: Colors.white60, fontSize: 13),
                ),
              ),
              TextButton(
                onPressed: player.clearHistory,
                child: const Text(
                  'Clear',
                  style: TextStyle(color: aeriLavender),
                ),
              ),
            ],
          ),
        ),
        for (final entry in history)
          ListTile(
            leading: AeriArtwork(
              url: entry.track.thumbUrl,
              size: 46,
              radius: 8,
            ),
            title: Text(
              entry.track.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white),
            ),
            subtitle: Text(
              entry.track.artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white60, fontSize: 12),
            ),
            onTap: () => player.playTrack(entry.track),
            trailing: IconButton(
              icon: const Icon(Icons.more_vert_rounded, color: Colors.white60),
              onPressed: () => showAeriTrackMenu(context, player, entry.track),
            ),
          ),
      ],
    );
  }
}
