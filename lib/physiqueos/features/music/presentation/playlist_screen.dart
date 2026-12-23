// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/music_player.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/song.dart';
import 'package:opennutritracker/physiqueos/features/music/presentation/music_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Chooses the songs of a playlist. Each tap is saved.
class PlaylistScreen extends StatefulWidget {
  final MusicPlayer player;
  final Playlist playlist;

  const PlaylistScreen(this.player, this.playlist, {super.key});

  @override
  State<PlaylistScreen> createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends State<PlaylistScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(playlistLabel(l10n, widget.playlist))),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.player,
          builder: (context, _) {
            final chosen = {
              for (final song in widget.player.songsOf(widget.playlist))
                song.id,
            };
            final found = [
              for (final song in widget.player.songs)
                if (song.matches(_query)) song,
            ];
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Dimens.spacing16,
                    Dimens.spacing8,
                    Dimens.spacing16,
                    Dimens.spacing8,
                  ),
                  child: Semantics(
                    identifier: 'playlist-search',
                    child: TextField(
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search_rounded),
                        labelText: S.of(context).searchLabel,
                      ),
                      onChanged: (text) => setState(() => _query = text),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: found.length,
                    itemBuilder: (context, index) {
                      final song = found[index];
                      return Semantics(
                        identifier: 'playlist-song-${song.id}',
                        child: CheckboxListTile(
                          secondary: SongDisc(song, size: 40),
                          title: Text(
                            song.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: song.artist == null
                              ? null
                              : Text(
                                  song.artist!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                          value: chosen.contains(song.id),
                          onChanged: (isIn) => saveOrTell(
                            context,
                            () => widget.player.setInPlaylist(
                              widget.playlist,
                              song,
                              isIn!,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
