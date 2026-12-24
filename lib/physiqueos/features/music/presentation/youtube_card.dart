// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/core/presentation/inset_group.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/youtube_remote.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// What YouTube Music plays, with its controls, or how to get the app.
class YouTubeCard extends StatefulWidget {
  final YouTubeRemote remote;

  const YouTubeCard(this.remote, {super.key});

  @override
  State<YouTubeCard> createState() => _YouTubeCardState();
}

class _YouTubeCardState extends State<YouTubeCard> {
  @override
  void initState() {
    super.initState();
    widget.remote.load();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.remote,
    builder: (context, _) {
      final remote = widget.remote;
      final playback = remote.playback;
      if (playback == null) return const SizedBox.shrink();
      final l10n = physiqueStringsOf(context);
      final theme = Theme.of(context);
      final quiet = theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      );
      final title = playback.title;
      Widget button(
        String id,
        IconData icon,
        String label,
        VoidCallback onTap,
      ) => Semantics(
        identifier: id,
        child: IconButton(
          tooltip: label,
          iconSize: 32,
          onPressed: onTap,
          icon: Icon(icon),
        ),
      );
      Widget wide(String id, String label, VoidCallback onTap) => Semantics(
        identifier: id,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: PhysiqueOSColors.music,
            foregroundColor: const Color(0xFF14082E),
          ),
          onPressed: onTap,
          child: Text(label),
        ),
      );
      return InsetGroup(
        children: [
          Padding(
            padding: const EdgeInsets.all(Dimens.spacing16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Dimens.spacing8,
              children: [
                Row(
                  spacing: Dimens.spacing12,
                  children: [
                    const Icon(
                      Icons.play_circle_rounded,
                      color: PhysiqueOSColors.music,
                      size: 40,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title ?? l10n.musicYouTube,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium,
                          ),
                          if (title != null)
                            Text(
                              playback.artist ?? l10n.musicYouTube,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: quiet,
                            ),
                        ],
                      ),
                    ),
                    if (playback.isInstalled)
                      Semantics(
                        identifier: 'youtube-open',
                        child: IconButton(
                          tooltip: l10n.musicYouTubeOpen,
                          onPressed: remote.open,
                          icon: const Icon(Icons.open_in_new_rounded),
                        ),
                      ),
                  ],
                ),
                if (!playback.isInstalled) ...[
                  Text(l10n.musicYouTubeMissing, style: quiet),
                  wide(
                    'youtube-install',
                    l10n.musicYouTubeInstall,
                    remote.install,
                  ),
                ] else if (!playback.hasAccess) ...[
                  Text(l10n.musicYouTubeAccess, style: quiet),
                  Text(l10n.musicYouTubeRestricted, style: quiet),
                  wide(
                    'youtube-allow',
                    l10n.musicAllow,
                    remote.openAccessSettings,
                  ),
                ] else if (title == null)
                  Text(l10n.musicYouTubeIdle, style: quiet)
                else
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      button(
                        'youtube-previous',
                        Icons.skip_previous_rounded,
                        l10n.musicPrevious,
                        remote.previous,
                      ),
                      button(
                        'youtube-play',
                        playback.isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        playback.isPlaying ? l10n.musicPause : l10n.musicPlay,
                        remote.toggle,
                      ),
                      button(
                        'youtube-next',
                        Icons.skip_next_rounded,
                        l10n.musicNext,
                        remote.next,
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      );
    },
  );
}
