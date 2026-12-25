// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/youtube_station.dart';
import 'package:opennutritracker/physiqueos/features/music/presentation/youtube_surface.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';
import 'package:url_launcher/url_launcher.dart';

/// YouTube's player with the app's buttons under it, never over it.
class YouTubePanel extends StatelessWidget {
  final YouTubeStation station;

  /// To choose another video, where the list is not on the same page.
  final VoidCallback? onChoose;

  const YouTubePanel(this.station, {super.key, this.onChoose});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: station,
    builder: (context, _) {
      final l10n = physiqueStringsOf(context);
      final theme = Theme.of(context);
      final current = station.current;
      final problem = station.problem;
      final hasVideos = station.videos?.isNotEmpty ?? false;
      Widget button(
        String id,
        IconData icon,
        String label,
        VoidCallback? onTap,
      ) => Semantics(
        identifier: id,
        child: IconButton(tooltip: label, onPressed: onTap, icon: Icon(icon)),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, space) => SizedBox(
              // YouTube allows none smaller than 200.
              height: (space.maxWidth * 9 / 16).clamp(200.0, 320.0),
              child: YouTubeSurface(station),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing8),
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(Dimens.spacing8),
                    child: Text(
                      switch (problem) {
                        null =>
                          current == null
                              ? l10n.youtubeChoose
                              : current.title ?? l10n.youtubeVideo,
                        YouTubeProblem.offline => l10n.youtubeOffline,
                        YouTubeProblem.notFound => l10n.youtubeNotFound,
                        YouTubeProblem.notAllowed => l10n.youtubeNotAllowed,
                        YouTubeProblem.other => l10n.youtubeFailed,
                      },
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                ),
                if (problem != null && current != null)
                  button(
                    'youtube-video-outside',
                    Icons.open_in_new_rounded,
                    l10n.youtubeOpen,
                    () => launchUrl(
                      current.link,
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
                button(
                  'youtube-video-previous',
                  Icons.skip_previous_rounded,
                  l10n.musicPrevious,
                  current == null ? null : station.previous,
                ),
                button(
                  'youtube-video-play',
                  station.isPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  station.isPlaying ? l10n.musicPause : l10n.musicPlay,
                  hasVideos ? station.toggle : null,
                ),
                button(
                  'youtube-video-next',
                  Icons.skip_next_rounded,
                  l10n.musicNext,
                  current == null ? null : station.next,
                ),
                if (onChoose != null)
                  button(
                    'youtube-video-choose',
                    Icons.queue_music_rounded,
                    l10n.youtubeChoose,
                    onChoose,
                  ),
              ],
            ),
          ),
        ],
      );
    },
  );
}
