// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/core/presentation/inset_group.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/aeri_player.dart';
import 'package:opennutritracker/physiqueos/features/music/presentation/aeri_screen.dart';
import 'package:opennutritracker/physiqueos/features/music/presentation/aeri_sheets.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Built-in YouTube Music card on the Gym tab, styled with lavender accents.
class AeriCard extends StatefulWidget {
  final AeriPlayer player;

  const AeriCard(this.player, {super.key});

  @override
  State<AeriCard> createState() => _AeriCardState();
}

class _AeriCardState extends State<AeriCard> {
  @override
  void initState() {
    super.initState();
    widget.player.load();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.player,
    builder: (context, _) {
      final player = widget.player;
      if (!player.isAvailable) return const SizedBox.shrink();
      final l10n = physiqueStringsOf(context);
      final theme = Theme.of(context);
      final quiet = theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      );
      final track = player.currentTrack;

      Widget iconButton(
        String id,
        IconData icon,
        String label,
        VoidCallback onTap,
      ) => Semantics(
        identifier: id,
        child: IconButton(
          tooltip: label,
          iconSize: 28,
          style: IconButton.styleFrom(
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
          ),
          onPressed: onTap,
          icon: Icon(icon),
        ),
      );

      return InsetGroup(
        children: [
          Padding(
            padding: const EdgeInsets.all(Dimens.spacing16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Dimens.spacing12,
              children: [
                Semantics(
                  identifier: 'aeri-open',
                  button: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => AeriScreen.open(
                      context,
                      player,
                      openNowPlaying: track != null,
                    ),
                    child: Row(
                      spacing: Dimens.spacing12,
                      children: [
                        AeriArtwork(
                          url: track?.thumbUrl ?? '',
                          size: 48,
                          circular: true,
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                track?.title ?? l10n.musicYouTube,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                track != null && track.artist.isNotEmpty
                                    ? track.artist
                                    : l10n.youtubeHelp,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: quiet,
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                  ),
                ),
                if (track != null)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: Dimens.spacing12,
                    children: [
                      iconButton(
                        'aeri-previous',
                        Icons.skip_previous_rounded,
                        l10n.musicPrevious,
                        player.previous,
                      ),
                      Semantics(
                        identifier: 'aeri-play',
                        child: IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: aeriLavender,
                            foregroundColor: aeriInk,
                            fixedSize: const Size(52, 52),
                          ),
                          tooltip: player.isPlaying
                              ? l10n.musicPause
                              : l10n.musicPlay,
                          iconSize: 30,
                          onPressed: player.toggle,
                          icon: player.isBuffering
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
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
                        ),
                      ),
                      iconButton(
                        'aeri-next',
                        Icons.skip_next_rounded,
                        l10n.musicNext,
                        player.next,
                      ),
                    ],
                  )
                else
                  Semantics(
                    identifier: 'aeri-browse',
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: aeriLavender,
                        foregroundColor: aeriInk,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () => AeriScreen.open(context, player),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(l10n.musicYouTube),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    },
  );
}
