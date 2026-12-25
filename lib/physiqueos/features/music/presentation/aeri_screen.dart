// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:opennutritracker/physiqueos/features/music/data/aeri_music.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/aeri_player.dart';
import 'package:opennutritracker/physiqueos/features/music/presentation/aeri_sheets.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Full-screen YouTube Music browser, library & Now Playing view powered by `aeri-core`.
class AeriScreen extends StatefulWidget {
  final AeriPlayer player;
  final bool openNowPlaying;

  const AeriScreen(this.player, {super.key, this.openNowPlaying = false});

  static Future<void> open(
    BuildContext context,
    AeriPlayer player, {
    bool openNowPlaying = false,
  }) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => AeriScreen(player, openNowPlaying: openNowPlaying),
    ),
  );

  @override
  State<AeriScreen> createState() => _AeriScreenState();
}

class _AeriScreenState extends State<AeriScreen> {
  final _searchController = TextEditingController();
  Timer? _searchDebounce;
  bool _showSearch = false;
  int _sectionIndex = 0; // 0 = Explore, 1 = Library

  @override
  void initState() {
    super.initState();
    widget.player.load();
    if (widget.player.home == null && !widget.player.isLoadingHome) {
      widget.player.loadHome();
    }
    if (widget.openNowPlaying && widget.player.currentTrack != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openNowPlaying();
      });
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    if (value.trim().isEmpty) {
      widget.player.search('');
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 450), () {
      if (mounted) widget.player.search(value);
    });
  }

  void _openNowPlaying() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => _NowPlayingScreen(widget.player)));
  }

  Future<void> _onAccountTap() async {
    if (!widget.player.isSignedIn) {
      await widget.player.signIn();
      return;
    }
    final l10n = physiqueStringsOf(context);
    final action = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.musicYouTube),
        content: const Text(
          'Signed in to YouTube Music. Your home feed uses your '
          'personalized recommendations.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'switch'),
            child: const Text('Switch account'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, 'signout'),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (action == 'signout') {
      await widget.player.signOut();
    } else if (action == 'switch') {
      await widget.player.signIn();
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.player,
    builder: (context, _) {
      final player = widget.player;
      final l10n = physiqueStringsOf(context);
      final browse = player.browseData;
      return Scaffold(
        backgroundColor: aeriBg,
        body: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  _TopBar(
                    title: browse?.title ?? l10n.musicYouTube,
                    isBrowse: browse != null,
                    isSignedIn: player.isSignedIn,
                    onBack: browse != null
                        ? player.closeBrowse
                        : () => Navigator.of(context).pop(),
                    onSearchToggle: () => setState(() {
                      _showSearch = !_showSearch;
                      _sectionIndex = 0;
                      if (!_showSearch) {
                        _searchController.clear();
                        player.search('');
                      }
                    }),
                    onAccountTap: _onAccountTap,
                  ),
                  if (browse == null && !_showSearch)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Row(
                        spacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('Explore'),
                            selected: _sectionIndex == 0,
                            showCheckmark: false,
                            selectedColor: aeriLavender,
                            backgroundColor: aeriSurface,
                            side: BorderSide.none,
                            shape: const StadiumBorder(),
                            labelStyle: TextStyle(
                              color: _sectionIndex == 0
                                  ? aeriInk
                                  : Colors.white70,
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: (_) =>
                                setState(() => _sectionIndex = 0),
                          ),
                          ChoiceChip(
                            label: const Text('Library'),
                            selected: _sectionIndex == 1,
                            showCheckmark: false,
                            selectedColor: aeriLavender,
                            backgroundColor: aeriSurface,
                            side: BorderSide.none,
                            shape: const StadiumBorder(),
                            labelStyle: TextStyle(
                              color: _sectionIndex == 1
                                  ? aeriInk
                                  : Colors.white70,
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: (_) =>
                                setState(() => _sectionIndex = 1),
                          ),
                        ],
                      ),
                    ),
                  if (_showSearch && browse == null) _buildSearchBar(player),
                  if (player.errorMessage != null)
                    MaterialBanner(
                      backgroundColor: aeriSurface,
                      content: Text(
                        player.errorMessage!,
                        style: const TextStyle(color: Colors.white),
                      ),
                      actions: [
                        TextButton(
                          onPressed: player.clearError,
                          child: const Text('Dismiss'),
                        ),
                      ],
                    ),
                  Expanded(
                    child: browse == null && _sectionIndex == 1 && !_showSearch
                        ? AeriLibraryView(player: player)
                        : _buildBody(player, browse),
                  ),
                ],
              ),
              if (player.currentTrack != null)
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 12,
                  child: _FloatingMiniPlayer(
                    player: player,
                    onTap: _openNowPlaying,
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );

  Widget _buildSearchBar(AeriPlayer player) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
    child: Semantics(
      identifier: 'aeri-search',
      child: TextField(
        controller: _searchController,
        autofocus: true,
        style: const TextStyle(color: Colors.white),
        textInputAction: TextInputAction.search,
        onChanged: _onSearchChanged,
        onSubmitted: (q) {
          _searchDebounce?.cancel();
          player.search(q);
        },
        decoration: InputDecoration(
          filled: true,
          fillColor: aeriSurface,
          hintText: 'Search songs, albums, playlists',
          hintStyle: const TextStyle(color: Colors.white54),
          prefixIcon: Semantics(
            identifier: 'aeri-search-submit',
            child: IconButton(
              icon: const Icon(Icons.search_rounded, color: Colors.white70),
              onPressed: () {
                _searchDebounce?.cancel();
                player.search(_searchController.text);
              },
            ),
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? Semantics(
                  identifier: 'aeri-search-clear',
                  child: IconButton(
                    icon: const Icon(
                      Icons.clear_rounded,
                      color: Colors.white70,
                    ),
                    onPressed: () {
                      _searchDebounce?.cancel();
                      _searchController.clear();
                      player.search('');
                    },
                  ),
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: BorderSide.none,
          ),
          isDense: true,
        ),
      ),
    ),
  );

  Widget _buildBody(AeriPlayer player, AeriBrowseData? browse) {
    final bottomPad = player.currentTrack != null ? 92.0 : 16.0;
    if (player.isLoadingBrowse) {
      return const Center(
        child: CircularProgressIndicator(color: aeriLavender),
      );
    }
    if (browse != null) {
      return ListView.builder(
        padding: EdgeInsets.only(bottom: bottomPad),
        itemCount: browse.tracks.length,
        itemBuilder: (context, index) => _TrackRow(
          track: browse.tracks[index],
          onTap: () =>
              player.playTrack(browse.tracks[index], queue: browse.tracks),
          onMore: () =>
              showAeriTrackMenu(context, player, browse.tracks[index]),
        ),
      );
    }
    if (player.isSearching) {
      return const Center(
        child: CircularProgressIndicator(color: aeriLavender),
      );
    }
    if (player.searchQuery.isNotEmpty) {
      const filters = [
        ('', 'All'),
        ('songs', 'Songs'),
        ('albums', 'Albums'),
        ('playlists', 'Playlists'),
        ('artists', 'Artists'),
      ];
      return Column(
        children: [
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: filters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final (value, label) = filters[index];
                final selected = player.searchFilter == value;
                return ChoiceChip(
                  label: Text(label),
                  selected: selected,
                  showCheckmark: false,
                  selectedColor: aeriLavender,
                  backgroundColor: aeriSurface,
                  side: BorderSide.none,
                  shape: const StadiumBorder(),
                  labelStyle: TextStyle(
                    color: selected ? aeriInk : Colors.white70,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                  onSelected: (_) =>
                      player.search(player.searchQuery, filter: value),
                );
              },
            ),
          ),
          Expanded(
            child: player.searchResults.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 12,
                        children: [
                          Text(
                            'No results for "${player.searchQuery}"',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white70),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: aeriLavender,
                              foregroundColor: aeriInk,
                              shape: const StadiumBorder(),
                            ),
                            onPressed: () => player.search(
                              player.searchQuery,
                              filter: 'songs',
                            ),
                            child: const Text('Search Songs'),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: EdgeInsets.only(bottom: bottomPad),
                    itemCount: player.searchResults.length,
                    itemBuilder: (context, index) => _ShelfSection(
                      shelf: player.searchResults[index],
                      onTrackTap: (t, q) => player.playTrack(t, queue: q),
                      onTrackMore: (t) => showAeriTrackMenu(context, player, t),
                      onCardTap: (c) => player.openBrowse(c.id),
                    ),
                  ),
          ),
        ],
      );
    }
    if (_showSearch && player.searchHistory.isNotEmpty) {
      return ListView(
        padding: EdgeInsets.only(bottom: bottomPad),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Recent Searches',
                    style: TextStyle(color: Colors.white60, fontSize: 13),
                  ),
                ),
                TextButton(
                  onPressed: player.clearSearchHistory,
                  child: const Text(
                    'Clear',
                    style: TextStyle(color: aeriLavender),
                  ),
                ),
              ],
            ),
          ),
          for (final term in player.searchHistory)
            ListTile(
              leading: const Icon(Icons.history_rounded, color: Colors.white54),
              title: Text(term, style: const TextStyle(color: Colors.white)),
              onTap: () {
                _searchController.text = term;
                player.search(term);
              },
              trailing: IconButton(
                icon: const Icon(Icons.close_rounded, color: Colors.white38),
                onPressed: () => player.removeSearchTerm(term),
              ),
            ),
        ],
      );
    }
    if (player.isLoadingHome && player.home == null) {
      return const Center(
        child: CircularProgressIndicator(color: aeriLavender),
      );
    }
    final home = player.home;
    if (home == null) {
      return Center(
        child: Semantics(
          identifier: 'aeri-retry',
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: aeriLavender,
              foregroundColor: aeriInk,
              shape: const StadiumBorder(),
            ),
            onPressed: () => player.loadHome(),
            child: const Text('Load YouTube Music'),
          ),
        ),
      );
    }
    return RefreshIndicator(
      color: aeriLavender,
      onRefresh: () => player.loadHome(params: player.selectedChipParams),
      child: ListView(
        padding: EdgeInsets.only(bottom: bottomPad),
        children: [
          if (!_showSearch)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Text(
                'Your Music,\nAnytime',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                ),
              ),
            ),
          if (home.chips.isNotEmpty)
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: home.chips.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final chip = home.chips[index];
                  final selected = player.selectedChipParams == chip.params;
                  return ChoiceChip(
                    label: Text(chip.title),
                    selected: selected,
                    showCheckmark: false,
                    selectedColor: aeriLavender,
                    backgroundColor: aeriSurface,
                    side: BorderSide.none,
                    shape: const StadiumBorder(),
                    labelStyle: TextStyle(
                      color: selected ? aeriInk : Colors.white70,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                    onSelected: (_) =>
                        player.loadHome(params: selected ? '' : chip.params),
                  );
                },
              ),
            ),
          ...home.shelves.map(
            (shelf) => _ShelfSection(
              shelf: shelf,
              onTrackTap: (t, q) => player.playTrack(t, queue: q),
              onTrackMore: (t) => showAeriTrackMenu(context, player, t),
              onCardTap: (c) => player.openBrowse(c.id),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final String title;
  final bool isBrowse;
  final bool isSignedIn;
  final VoidCallback onBack;
  final VoidCallback onSearchToggle;
  final VoidCallback onAccountTap;

  const _TopBar({
    required this.title,
    required this.isBrowse,
    required this.isSignedIn,
    required this.onBack,
    required this.onSearchToggle,
    required this.onAccountTap,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
    child: Row(
      children: [
        Semantics(
          identifier: isBrowse ? 'aeri-browse-back' : 'aeri-back',
          child: IconButton(
            style: IconButton.styleFrom(
              backgroundColor: aeriSurface,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed: onBack,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (!isBrowse)
          Semantics(
            identifier: 'aeri-search-toggle',
            child: IconButton(
              style: IconButton.styleFrom(
                backgroundColor: aeriSurface,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.search_rounded),
              onPressed: onSearchToggle,
            ),
          ),
        const SizedBox(width: 6),
        Semantics(
          identifier: 'aeri-cookie',
          child: IconButton(
            style: IconButton.styleFrom(
              backgroundColor: isSignedIn ? aeriLavender : aeriSurface,
              foregroundColor: isSignedIn ? aeriInk : Colors.white,
            ),
            tooltip: isSignedIn ? 'Signed in' : 'Sign in',
            icon: Icon(
              isSignedIn
                  ? Icons.verified_user_rounded
                  : Icons.person_outline_rounded,
            ),
            onPressed: onAccountTap,
          ),
        ),
      ],
    ),
  );
}

class _ShelfSection extends StatelessWidget {
  final AeriShelf shelf;
  final void Function(AeriTrack, List<AeriTrack>) onTrackTap;
  final void Function(AeriTrack) onTrackMore;
  final void Function(AeriCardItem) onCardTap;

  const _ShelfSection({
    required this.shelf,
    required this.onTrackTap,
    required this.onTrackMore,
    required this.onCardTap,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (shelf.title.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
          child: Text(
            shelf.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      if (shelf.cards.isNotEmpty)
        SizedBox(
          height: 146,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: shelf.cards.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) => _FeaturedCard(
              card: shelf.cards[index],
              accent: index.isEven ? aeriLavender : aeriAmber,
              onTap: () => onCardTap(shelf.cards[index]),
            ),
          ),
        ),
      for (final track in shelf.tracks)
        _TrackRow(
          track: track,
          onTap: () => onTrackTap(track, shelf.tracks),
          onMore: () => onTrackMore(track),
        ),
    ],
  );
}

class _FeaturedCard extends StatelessWidget {
  final AeriCardItem card;
  final Color accent;
  final VoidCallback onTap;

  const _FeaturedCard({
    required this.card,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 220,
    child: Material(
      color: accent,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      card.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: aeriInk,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      card.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xCC14082E),
                        fontSize: 12,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                        color: aeriInk,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
              if (card.thumbUrl.isNotEmpty) ...[
                const SizedBox(width: 10),
                AeriArtwork(url: card.thumbUrl, size: 72, radius: 14),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _TrackRow extends StatelessWidget {
  final AeriTrack track;
  final VoidCallback onTap;
  final VoidCallback onMore;

  const _TrackRow({
    required this.track,
    required this.onTap,
    required this.onMore,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    onLongPress: onMore,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          AeriArtwork(url: track.thumbUrl, size: 52, radius: 12),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  track.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  track.artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.more_vert_rounded, color: Colors.white54),
            onPressed: onMore,
          ),
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: aeriSurface,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.play_arrow_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
        ],
      ),
    ),
  );
}

class _FloatingMiniPlayer extends StatelessWidget {
  final AeriPlayer player;
  final VoidCallback onTap;

  const _FloatingMiniPlayer({required this.player, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final track = player.currentTrack;
    if (track == null) return const SizedBox.shrink();
    return Material(
      color: const Color(0xEE22202B),
      shape: const StadiumBorder(
        side: BorderSide(color: Color(0x33FFFFFF), width: 0.8),
      ),
      clipBehavior: Clip.antiAlias,
      elevation: 8,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
          child: Row(
            children: [
              AeriArtwork(url: track.thumbUrl, size: 42, circular: true),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      track.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Semantics(
                identifier: 'aeri-mini-queue',
                child: IconButton(
                  color: Colors.white70,
                  icon: const Icon(Icons.queue_music_rounded),
                  onPressed: () => showAeriQueueSheet(context, player),
                ),
              ),
              Semantics(
                identifier: 'aeri-mini-toggle',
                child: IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: aeriLavender,
                    foregroundColor: aeriInk,
                  ),
                  icon: Icon(
                    player.isPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                  ),
                  onPressed: player.toggle,
                ),
              ),
              Semantics(
                identifier: 'aeri-mini-next',
                child: IconButton(
                  color: Colors.white,
                  icon: const Icon(Icons.skip_next_rounded),
                  onPressed: player.next,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NowPlayingScreen extends StatelessWidget {
  final AeriPlayer player;

  const _NowPlayingScreen(this.player);

  String _fmt(int ms) {
    final total = (ms / 1000).floor().clamp(0, 359999);
    final m = total ~/ 60;
    final s = total % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  Future<void> _showSleepTimerDialog(BuildContext context) async {
    const options = [
      (null, 'Off'),
      (Duration(minutes: 15), '15 minutes'),
      (Duration(minutes: 30), '30 minutes'),
      (Duration(minutes: 45), '45 minutes'),
      (Duration(minutes: 60), '60 minutes'),
    ];
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: aeriSurface,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Sleep Timer',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            for (final (dur, label) in options)
              ListTile(
                title: Text(label, style: const TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(ctx);
                  player.setSleepTimer(dur);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: player,
    builder: (context, _) {
      final track = player.currentTrack;
      if (track == null) return const SizedBox.shrink();
      final liked = player.isLiked(track.id);
      final sleepLeft = player.sleepTimerRemaining;

      return Scaffold(
        backgroundColor: aeriBg,
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF3A3548), aeriBg, aeriBg],
              stops: [0.0, 0.45, 1.0],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Semantics(
                        identifier: 'aeri-np-back',
                        child: IconButton(
                          style: IconButton.styleFrom(
                            backgroundColor: const Color(0x33FFFFFF),
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.chevron_left_rounded),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            const Text(
                              'Now Playing',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (sleepLeft != null)
                              Text(
                                'Sleep in ${sleepLeft.inMinutes + 1}m',
                                style: const TextStyle(
                                  color: aeriLavender,
                                  fontSize: 11,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Semantics(
                        identifier: 'aeri-np-more',
                        child: IconButton(
                          style: IconButton.styleFrom(
                            backgroundColor: const Color(0x33FFFFFF),
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.more_horiz_rounded),
                          onPressed: () => showModalBottomSheet<void>(
                            context: context,
                            backgroundColor: aeriSurface,
                            builder: (ctx) => SafeArea(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ListTile(
                                    leading: const Icon(
                                      Icons.playlist_add_rounded,
                                      color: aeriLavender,
                                    ),
                                    title: const Text(
                                      'Add to Playlist',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                    onTap: () {
                                      Navigator.pop(ctx);
                                      showAddToPlaylistDialog(
                                        context,
                                        player,
                                        track,
                                      );
                                    },
                                  ),
                                  ListTile(
                                    leading: const Icon(
                                      Icons.bedtime_outlined,
                                      color: aeriLavender,
                                    ),
                                    title: const Text(
                                      'Sleep Timer',
                                      style: TextStyle(color: Colors.white),
                                    ),
                                    onTap: () {
                                      Navigator.pop(ctx);
                                      _showSleepTimerDialog(context);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  AeriArtwork(url: track.thumbUrl, size: 220, circular: true),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              track.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              track.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Semantics(
                        identifier: 'aeri-np-like',
                        child: IconButton(
                          iconSize: 28,
                          color: liked ? aeriLavender : Colors.white60,
                          icon: Icon(
                            liked
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                          ),
                          onPressed: () => player.toggleLike(track),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ValueListenableBuilder<int>(
                    valueListenable: player.positionNotifier,
                    builder: (context, posMs, _) => _InlineLyricsPreview(
                      lines: player.lyrics?.lines ?? const [],
                      positionMs: posMs,
                      onTap: () => AeriLyricsScreen.open(context, player),
                    ),
                  ),
                  const Spacer(),
                  ValueListenableBuilder<int>(
                    valueListenable: player.positionNotifier,
                    builder: (context, posMs, _) {
                      final dur = player.durationMs > 0
                          ? player.durationMs
                          : (track.durationSec ?? 0) * 1000;
                      final pos = posMs.clamp(0, dur > 0 ? dur : 1);
                      return Column(
                        children: [
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              activeTrackColor: aeriLavender,
                              inactiveTrackColor: Colors.white24,
                              thumbColor: aeriLavender,
                              trackHeight: 3,
                            ),
                            child: Slider(
                              value: dur > 0 ? pos / dur : 0,
                              onChanged: dur > 0
                                  ? (v) => player.seekTo((v * dur).round())
                                  : null,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _fmt(pos),
                                  style: const TextStyle(
                                    color: Colors.white54,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  _fmt(dur),
                                  style: const TextStyle(
                                    color: Colors.white54,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Semantics(
                        identifier: 'aeri-np-shuffle',
                        child: IconButton(
                          color: player.shuffle ? aeriLavender : Colors.white54,
                          icon: const Icon(Icons.shuffle_rounded),
                          onPressed: player.toggleShuffle,
                        ),
                      ),
                      Semantics(
                        identifier: 'aeri-np-previous',
                        child: IconButton(
                          style: IconButton.styleFrom(
                            backgroundColor: aeriSurface,
                            foregroundColor: Colors.white,
                            fixedSize: const Size(48, 48),
                          ),
                          icon: const Icon(Icons.skip_previous_rounded),
                          onPressed: player.previous,
                        ),
                      ),
                      Semantics(
                        identifier: 'aeri-np-toggle',
                        child: IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: aeriLavender,
                            foregroundColor: aeriInk,
                            fixedSize: const Size(68, 68),
                          ),
                          iconSize: 34,
                          icon: player.isBuffering
                              ? const SizedBox(
                                  width: 26,
                                  height: 26,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: aeriInk,
                                  ),
                                )
                              : Icon(
                                  player.isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                ),
                          onPressed: player.toggle,
                        ),
                      ),
                      Semantics(
                        identifier: 'aeri-np-next',
                        child: IconButton(
                          style: IconButton.styleFrom(
                            backgroundColor: aeriSurface,
                            foregroundColor: Colors.white,
                            fixedSize: const Size(48, 48),
                          ),
                          icon: const Icon(Icons.skip_next_rounded),
                          onPressed: player.next,
                        ),
                      ),
                      Semantics(
                        identifier: 'aeri-np-repeat',
                        child: IconButton(
                          color: player.repeatMode != AeriRepeatMode.off
                              ? aeriLavender
                              : Colors.white54,
                          icon: Icon(
                            player.repeatMode == AeriRepeatMode.one
                                ? Icons.repeat_one_rounded
                                : Icons.repeat_rounded,
                          ),
                          onPressed: player.cycleRepeat,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Semantics(
                        identifier: 'aeri-lyrics',
                        child: TextButton.icon(
                          onPressed: () =>
                              AeriLyricsScreen.open(context, player),
                          icon: const Icon(
                            Icons.lyrics_rounded,
                            color: Colors.white70,
                            size: 18,
                          ),
                          label: const Text(
                            'Lyrics',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ),
                      ),
                      Semantics(
                        identifier: 'aeri-np-queue',
                        child: TextButton.icon(
                          onPressed: () => showAeriQueueSheet(context, player),
                          icon: const Icon(
                            Icons.queue_music_rounded,
                            color: Colors.white70,
                            size: 18,
                          ),
                          label: Text(
                            'Queue (${player.queue.length})',
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _InlineLyricsPreview extends StatelessWidget {
  final List<AeriLyricLine> lines;
  final int positionMs;
  final VoidCallback onTap;

  const _InlineLyricsPreview({
    required this.lines,
    required this.positionMs,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (lines.isEmpty) {
      return GestureDetector(
        onTap: onTap,
        child: const Text(
          'Tap for lyrics',
          style: TextStyle(color: Colors.white38, fontSize: 13),
        ),
      );
    }
    var active = 0;
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].timeMs <= positionMs) active = i;
    }
    final prev = active > 0 ? lines[active - 1].text : '';
    final curr = lines[active].text;
    final next = active + 1 < lines.length ? lines[active + 1].text : '';
    return GestureDetector(
      onTap: onTap,
      child: Column(
        spacing: 6,
        children: [
          if (prev.isNotEmpty)
            Text(
              prev,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white38, fontSize: 13),
            ),
          Text(
            curr,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (next.isNotEmpty)
            Text(
              next,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white38, fontSize: 13),
            ),
        ],
      ),
    );
  }
}
