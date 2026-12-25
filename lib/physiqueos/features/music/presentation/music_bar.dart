// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/aeri_player.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/music_player.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/song.dart';
import 'package:opennutritracker/physiqueos/features/music/presentation/aeri_screen.dart';
import 'package:opennutritracker/physiqueos/features/music/presentation/aeri_sheets.dart';
import 'package:opennutritracker/physiqueos/features/music/presentation/music_labels.dart';
import 'package:opennutritracker/physiqueos/features/music/presentation/music_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The song that plays, to pause and skip. Offers the gym playlist while
/// nothing does, and opens the music when tapped.
class MusicBar extends StatefulWidget {
  final MusicPlayer player;

  /// Shown in place of the phone's songs while Aeri is playing.
  final AeriPlayer? aeri;

  MusicBar(this.player, {super.key, AeriPlayer? aeri})
    : aeri = aeri ?? AeriPlayer.instance;

  @override
  State<MusicBar> createState() => _MusicBarState();
}

class _MusicBarState extends State<MusicBar> {
  @override
  void initState() {
    super.initState();
    widget.player.load();
    widget.aeri?.load();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.player, widget.aeri]),
    builder: (context, _) {
      final player = widget.player;
      final l10n = physiqueStringsOf(context);
      final texts = Theme.of(
        context,
      ).textTheme.apply(bodyColor: Colors.white, displayColor: Colors.white);
      final aeri = widget.aeri;
      final aeriTrack = aeri?.currentTrack;
      // Aeri's song, unless phone music is the one that was started.
      final showsAeri =
          aeriTrack != null && (aeri!.isPlaying || player.current == null);
      final song = showsAeri ? null : player.current;
      final gym = player.songsOf(Playlist.gym);
      final isPlaying = showsAeri
          ? aeri.isPlaying
          : player.playback?.isPlaying ?? false;
      Widget button(
        String id,
        IconData icon,
        String label,
        VoidCallback onTap,
      ) => Semantics(
        identifier: id,
        child: IconButton(
          tooltip: label,
          color: Colors.white,
          onPressed: onTap,
          icon: Icon(icon),
        ),
      );
      return Material(
        clipBehavior: Clip.antiAlias,
        shape: const StadiumBorder(
          side: BorderSide(color: Color(0x40FFFFFF), width: 0.8),
        ),
        child: Ink(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF4A3580), Color(0xFF2A1D4D)],
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  identifier: 'music-bar',
                  button: true,
                  child: InkWell(
                    onTap: showsAeri
                        ? () => AeriScreen.open(context, aeri)
                        : () => MusicScreen.open(context, player),
                    child: Padding(
                      padding: const EdgeInsets.all(Dimens.spacing8),
                      child: Row(
                        spacing: Dimens.spacing12,
                        children: [
                          SongDisc(song, size: 42),
                          Expanded(
                            child: MediaQuery.withClampedTextScaling(
                              maxScaleFactor: 1.4,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    showsAeri
                                        ? aeriTrack.title
                                        : song?.title ?? l10n.music,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: texts.titleSmall,
                                  ),
                                  Text(
                                    showsAeri
                                        ? (aeriTrack.artist.isNotEmpty
                                              ? aeriTrack.artist
                                              : l10n.musicYouTube)
                                        : song != null
                                        ? song.artist ?? l10n.music
                                        : gym.isEmpty
                                        ? l10n.musicChoose
                                        : l10n.musicGym,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: texts.bodySmall?.copyWith(
                                      color: const Color(0xFFD2C6F5),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (showsAeri || song != null)
                button(
                  'music-bar-previous',
                  Icons.skip_previous_rounded,
                  l10n.musicPrevious,
                  showsAeri ? aeri.previous : player.previous,
                ),
              if (showsAeri || song != null || gym.isNotEmpty)
                button(
                  'music-bar-play',
                  isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  isPlaying ? l10n.musicPause : l10n.musicPlay,
                  () => showsAeri
                      ? aeri.toggle()
                      : song != null
                      ? player.toggle()
                      : player.play(gym),
                ),
              if (showsAeri || song != null)
                button(
                  'music-bar-next',
                  Icons.skip_next_rounded,
                  l10n.musicNext,
                  showsAeri ? aeri.next : player.next,
                ),
              if (showsAeri)
                button(
                  'music-bar-queue',
                  Icons.queue_music_rounded,
                  'Queue',
                  () => showAeriQueueSheet(context, aeri),
                ),
              const SizedBox(width: Dimens.spacing8),
            ],
          ),
        ),
      );
    },
  );
}
