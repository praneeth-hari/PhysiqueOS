// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:opennutritracker/physiqueos/features/music/data/youtube_library.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/youtube_station.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/youtube_video.dart';
import 'package:opennutritracker/physiqueos/features/music/presentation/youtube_panel.dart';
import 'package:opennutritracker/physiqueos/features/music/presentation/youtube_surface.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Keeps [video] and says how that went.
Future<void> _keep(
  BuildContext context,
  YouTubeStation station,
  YouTubeVideo? video,
) async {
  final l10n = physiqueStringsOf(context);
  final messenger = ScaffoldMessenger.of(context);
  void tell(String text) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
  if (video == null) return tell(l10n.youtubeNoLink);
  try {
    final added = await station.add(video);
    tell(l10n.youtubeAdded(added.title ?? l10n.youtubeVideo));
  } on YouTubeNotFound {
    tell(l10n.youtubeNotFound);
  } on Object {
    tell(l10n.physiqueSaveError);
  }
}

/// The user's YouTube videos for the gym, with the player over them.
class YouTubeScreen extends StatefulWidget {
  final YouTubeStation station;

  /// Only the list, to choose from: the page below has the player.
  final bool isChooser;

  const YouTubeScreen(this.station, {super.key, this.isChooser = false});

  static Future<void> open(
    BuildContext context,
    YouTubeStation station, {
    bool isChooser = false,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => YouTubeScreen(station, isChooser: isChooser),
    ),
  );

  @override
  State<YouTubeScreen> createState() => _YouTubeScreenState();
}

class _YouTubeScreenState extends State<YouTubeScreen> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.station.load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _find() {
    final search = _search.text.trim();
    if (search.isEmpty) return;
    final pasted = YouTubeVideo.parse(search);
    if (pasted != null) {
      _search.clear();
      _keep(context, widget.station, pasted);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => YouTubeSearchScreen(widget.station, search),
      ),
    );
  }

  Future<void> _paste() async {
    final copied = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    await _keep(
      context,
      widget.station,
      YouTubeVideo.parse(copied?.text ?? ''),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final station = widget.station;
    return Scaffold(
      // The search is at the top, and the player needs its room.
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: Text(l10n.youtube),
        actions: [
          Semantics(
            identifier: 'youtube-paste',
            child: IconButton(
              tooltip: l10n.youtubePaste,
              icon: const Icon(Icons.content_paste_rounded),
              onPressed: _paste,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(Dimens.spacing16),
              child: Semantics(
                identifier: 'youtube-search',
                child: TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _find(),
                  decoration: InputDecoration(
                    hintText: l10n.youtubeSearch,
                    suffixIcon: Semantics(
                      identifier: 'youtube-find',
                      child: IconButton(
                        tooltip: l10n.youtubeSearch,
                        icon: const Icon(Icons.search_rounded),
                        onPressed: _find,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (!widget.isChooser) YouTubePanel(station),
            Expanded(
              child: ListenableBuilder(
                listenable: station,
                builder: (context, _) => _list(context, l10n),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list(BuildContext context, PhysiqueStrings l10n) {
    final station = widget.station;
    final videos = station.videos;
    if (videos == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (videos.isEmpty) {
      return SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing24),
        child: Text(l10n.youtubeEmpty, textAlign: TextAlign.center),
      );
    }
    return ListView.builder(
      itemCount: videos.length,
      itemBuilder: (context, index) {
        final video = videos[index];
        final isCurrent = video.id == station.current?.id;
        return Semantics(
          identifier: 'youtube-video-${index + 1}',
          selected: isCurrent,
          child: ListTile(
            selected: isCurrent,
            selectedTileColor: PhysiqueOSColors.music.withValues(alpha: 0.18),
            selectedColor: Theme.of(context).colorScheme.onSurface,
            leading: Icon(
              video.isList
                  ? Icons.playlist_play_rounded
                  : Icons.play_circle_rounded,
              color: PhysiqueOSColors.music,
              size: 32,
            ),
            title: Text(
              video.title ?? l10n.youtubeVideo,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: video.author == null ? null : Text(video.author!),
            trailing: Semantics(
              identifier: 'youtube-video-remove-${index + 1}',
              child: IconButton(
                tooltip: l10n.youtubeRemove,
                icon: const Icon(Icons.close_rounded, size: 20),
                onPressed: () =>
                    saveOrTell(context, () => station.remove(video)),
              ),
            ),
            onTap: () {
              station.play(video);
              if (widget.isChooser) Navigator.of(context).pop();
            },
          ),
        );
      },
    );
  }
}

/// YouTube's site, with a button to keep the video that is open in it.
class YouTubeSearchScreen extends StatefulWidget {
  final YouTubeStation station;
  final String search;

  const YouTubeSearchScreen(this.station, this.search, {super.key});

  @override
  State<YouTubeSearchScreen> createState() => _YouTubeSearchScreenState();
}

class _YouTubeSearchScreenState extends State<YouTubeSearchScreen> {
  final _site = GlobalKey<YouTubeSiteState>();
  YouTubeVideo? _open;
  bool _isSaving = false;

  Future<void> _back() async {
    final navigator = Navigator.of(context);
    if (!(await _site.currentState?.goBack() ?? false) && mounted) {
      navigator.pop();
    }
  }

  Future<void> _add() async {
    setState(() => _isSaving = true);
    await _keep(context, widget.station, _open);
    if (mounted) setState(() => _isSaving = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: Semantics(
            identifier: 'youtube-search-close',
            child: IconButton(
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              icon: const Icon(Icons.close_rounded),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          title: Text(l10n.youtube),
        ),
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: YouTubeSite(
                  key: _site,
                  search: widget.search,
                  onAddress: (address) =>
                      setState(() => _open = YouTubeVideo.parse(address)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(Dimens.spacing12),
                child: Semantics(
                  identifier: 'youtube-search-add',
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: PhysiqueOSColors.music,
                      foregroundColor: const Color(0xFF14082E),
                    ),
                    icon: const Icon(Icons.add_rounded),
                    label: Text(
                      _open == null ? l10n.youtubeOpenOne : l10n.youtubeAdd,
                    ),
                    onPressed: _open == null || _isSaving ? null : _add,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
