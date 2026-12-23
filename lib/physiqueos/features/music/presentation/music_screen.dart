// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/core/presentation/segments.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/music_player.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/song.dart';
import 'package:opennutritracker/physiqueos/features/music/presentation/music_labels.dart';
import 'package:opennutritracker/physiqueos/features/music/presentation/playlist_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The phone's songs: the one that plays, and the playlists.
class MusicScreen extends StatefulWidget {
  final MusicPlayer player;

  const MusicScreen(this.player, {super.key});

  static Future<void> open(BuildContext context, MusicPlayer player) =>
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => MusicScreen(player)));

  @override
  State<MusicScreen> createState() => _MusicScreenState();
}

class _MusicScreenState extends State<MusicScreen> {
  Playlist? _playlist = Playlist.gym;
  bool _toldFailure = false;

  /// Songs copied to the phone, or a permission given in its settings.
  late final _lifecycle = AppLifecycleListener(onResume: widget.player.load);

  @override
  void initState() {
    super.initState();
    _lifecycle;
    widget.player
      ..addListener(_tellFailure)
      ..load();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    widget.player.removeListener(_tellFailure);
    super.dispose();
  }

  void _tellFailure() {
    final failed = widget.player.playback?.failed ?? false;
    if (failed && !_toldFailure) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(physiqueStringsOf(context).musicFailed)),
      );
    }
    _toldFailure = failed;
  }

  void _edit(Playlist playlist) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PlaylistScreen(widget.player, playlist),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return ListenableBuilder(
      listenable: widget.player,
      builder: (context, _) {
        final player = widget.player;
        final playlist = _playlist;
        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.music),
            actions: [
              if (playlist != null && player.songs.isNotEmpty)
                Semantics(
                  identifier: 'music-edit',
                  child: IconButton(
                    tooltip: l10n.musicAdd,
                    icon: const Icon(Icons.add_rounded),
                    onPressed: () => _edit(playlist),
                  ),
                ),
            ],
          ),
          body: SafeArea(
            child: switch (player.access) {
              MusicAccess.unknown => const Center(
                child: CircularProgressIndicator(),
              ),
              MusicAccess.notAsked => _message(
                l10n.musicWelcome,
                l10n.musicWelcomeHelp,
                'music-allow',
                l10n.musicAllow,
                () => player.load(ask: true),
              ),
              MusicAccess.refused => _message(
                l10n.musicWelcome,
                l10n.musicRefused,
                'music-settings',
                l10n.musicSettings,
                player.openSettings,
              ),
              MusicAccess.allowed when player.songs.isEmpty => _message(
                l10n.musicNone,
                l10n.musicNoneHelp,
                'music-look-again',
                l10n.musicLookAgain,
                player.load,
              ),
              MusicAccess.allowed => _music(l10n, player),
            },
          ),
        );
      },
    );
  }

  Widget _message(
    String title,
    String help,
    String id,
    String action,
    VoidCallback onTap,
  ) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Dimens.spacing24),
        child: Column(
          spacing: Dimens.spacing16,
          children: [
            const SongDisc(null, size: 132),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall,
            ),
            Text(
              help,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Semantics(
              identifier: id,
              child: FilledButton(
                style: _violet,
                onPressed: onTap,
                child: Text(action),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static final _violet = FilledButton.styleFrom(
    backgroundColor: PhysiqueOSColors.music,
    foregroundColor: const Color(0xFF14082E),
  );

  Widget _music(PhysiqueStrings l10n, MusicPlayer player) {
    final songs = player.songsOf(_playlist);
    final current = player.current;
    return CustomScrollView(
      slivers: [
        SliverList.list(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Dimens.spacing16,
                Dimens.spacing8,
                Dimens.spacing16,
                Dimens.spacing16,
              ),
              child: PhysiqueSegments(
                // It takes no null for "all songs".
                selected: _playlist?.name ?? '',
                isProportional: true,
                onSelect: (value) => setState(
                  () => _playlist = Playlist.values.asNameMap()[value],
                ),
                segments: [
                  for (final value in const [...Playlist.values, null])
                    (
                      value: value?.name ?? '',
                      id: 'music-list-${value?.name ?? 'all'}',
                      label: playlistLabel(l10n, value),
                    ),
                ],
              ),
            ),
            _Cover(player: player, listed: songs, playlist: _playlist),
            const SizedBox(height: Dimens.spacing16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing16),
              child: Column(
                children: [
                  _Position(player),
                  _Controls(
                    player: player,
                    onPlay: current != null
                        ? player.toggle
                        : songs.isEmpty
                        ? null
                        : () => player.play(songs),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Dimens.spacing16),
            if (_playlist case final playlist? when songs.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Dimens.spacing24,
                ),
                child: Column(
                  spacing: Dimens.spacing12,
                  children: [
                    Text(l10n.musicEmpty, textAlign: TextAlign.center),
                    Semantics(
                      identifier: 'music-add',
                      child: FilledButton.icon(
                        style: _violet,
                        icon: const Icon(Icons.add_rounded),
                        label: Text(l10n.musicAdd),
                        onPressed: () => _edit(playlist),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            Dimens.spacing16,
            0,
            Dimens.spacing16,
            Dimens.spacing24,
          ),
          sliver: SliverList.builder(
            itemCount: songs.length,
            itemBuilder: (context, index) => _SongRow(
              song: songs[index],
              isCurrent: songs[index].id == current?.id,
              onTap: () => player.play(songs, index),
            ),
          ),
        ),
      ],
    );
  }
}

/// The dark ground of the music, with [color] shining in from its edges.
BoxDecoration _shine(Color color, BorderRadius radius) => BoxDecoration(
  borderRadius: radius,
  border: Border.all(color: color.withValues(alpha: 0.6)),
  gradient: RadialGradient(
    radius: 0.95,
    colors: [
      const Color(0xFF0B0714),
      Color.lerp(const Color(0xFF0B0714), color, 0.12)!,
      Color.lerp(const Color(0xFF0B0714), color, 0.6)!,
    ],
    stops: const [0, 0.55, 1],
  ),
);

class _Cover extends StatelessWidget {
  final MusicPlayer player;

  /// What would play, while nothing does.
  final List<Song> listed;
  final Playlist? playlist;

  const _Cover({
    required this.player,
    required this.listed,
    required this.playlist,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final texts = Theme.of(
      context,
    ).textTheme.apply(bodyColor: Colors.white, displayColor: Colors.white);
    final song = player.current;
    final playback = player.playback;
    final hasMore = song != null && playback!.count > 1;
    Widget peek(bool isLeft) {
      final color = songColor(Song(song!.id + (isLeft ? 5 : 1), ''));
      return Container(
        width: 20,
        height: 190,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.horizontal(
            left: isLeft ? Radius.zero : const Radius.circular(24),
            right: isLeft ? const Radius.circular(24) : Radius.zero,
          ),
          gradient: LinearGradient(
            begin: isLeft ? Alignment.centerRight : Alignment.centerLeft,
            end: isLeft ? Alignment.centerLeft : Alignment.centerRight,
            colors: [
              Color.lerp(const Color(0xFF0B0714), color, 0.75)!,
              Color.lerp(const Color(0xFF0B0714), color, 0.2)!,
            ],
          ),
        ),
      );
    }

    return Row(
      spacing: Dimens.spacing12,
      children: [
        if (hasMore) peek(true) else const SizedBox(width: 20),
        Expanded(
          child: GestureDetector(
            // The buttons do the same, for those who cannot swipe.
            onHorizontalDragEnd: !hasMore
                ? null
                : (drag) {
                    final speed = drag.primaryVelocity ?? 0;
                    if (speed < -200) player.next();
                    if (speed > 200) player.previous();
                  },
            child: Container(
              decoration: _shine(songColor(song), BorderRadius.circular(44)),
              padding: const EdgeInsets.all(Dimens.spacing24),
              child: Column(
                children: [
                  SongDisc(song, size: 168),
                  const SizedBox(height: Dimens.spacing16),
                  Text(
                    song?.title ?? playlistLabel(l10n, playlist),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: texts.headlineSmall?.copyWith(fontSize: 22),
                  ),
                  Text(
                    song == null
                        ? l10n.musicSongs(listed.length)
                        : [
                            ?song.artist,
                            l10n.musicPlace(
                              playback!.index + 1,
                              playback.count,
                            ),
                          ].join('\n'),
                    textAlign: TextAlign.center,
                    style: texts.bodyMedium?.copyWith(
                      color: const Color(0xFFD2C6F5),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (hasMore) peek(false) else const SizedBox(width: 20),
      ],
    );
  }
}

/// How far the song is, to move along.
class _Position extends StatefulWidget {
  final MusicPlayer player;

  const _Position(this.player);

  @override
  State<_Position> createState() => _PositionState();
}

class _PositionState extends State<_Position> {
  late final Timer _timer;

  /// Where the finger is, until it lets go.
  double? _dragged;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (widget.player.playback?.isPlaying ?? false) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final song = widget.player.current;
    if (song == null || song.duration <= Duration.zero) {
      return const SizedBox(height: Dimens.spacing24);
    }
    final theme = Theme.of(context);
    final length = song.duration.inMilliseconds.toDouble();
    final now = widget.player.playback!
        .positionAt(DateTime.now())
        .inMilliseconds
        .toDouble()
        .clamp(0.0, length);
    final value = _dragged ?? now;
    String at(double value) =>
        formatLength(Duration(milliseconds: value.round()));
    final quiet = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      children: [
        SliderTheme(
          data: SliderThemeData(
            trackHeight: 40,
            trackShape: _WaveTrack(song.id),
            thumbShape: SliderComponentShape.noThumb,
            overlayShape: SliderComponentShape.noOverlay,
            activeTrackColor: theme.colorScheme.onSurface,
            inactiveTrackColor: PhysiqueOSColors.music.withValues(alpha: 0.45),
          ),
          child: Semantics(
            identifier: 'music-position',
            child: Slider(
              max: length,
              value: value,
              semanticFormatterCallback: at,
              onChanged: (value) => setState(() => _dragged = value),
              onChangeEnd: (value) {
                widget.player.seek(Duration(milliseconds: value.round()));
                setState(() => _dragged = null);
              },
            ),
          ),
        ),
        ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(at(value), style: quiet),
              Text(at(length), style: quiet),
            ],
          ),
        ),
      ],
    );
  }
}

/// Bars in place of a line. Only a look, the same for a song each time: the
/// sound itself is not measured.
class _WaveTrack extends SliderTrackShape with BaseSliderTrackShape {
  final int seed;

  const _WaveTrack(this.seed);

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
  }) {
    final track = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
    );
    final isRtl = textDirection == TextDirection.rtl;
    final random = math.Random(seed);
    final count = track.width ~/ 9;
    for (var bar = 0; bar < count; bar++) {
      final x = track.left + (bar + 0.5) * track.width / count;
      final share = 0.25 + 0.75 * random.nextDouble();
      // Lower towards both ends.
      final end = math.sin((bar + 1) / (count + 1) * math.pi);
      final height = math.max(6.0, track.height * share * math.sqrt(end));
      final isPast = isRtl ? x >= thumbCenter.dx : x <= thumbCenter.dx;
      context.canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(x, track.center.dy),
            width: 4,
            height: height,
          ),
          const Radius.circular(2),
        ),
        Paint()
          ..color = isPast
              ? sliderTheme.activeTrackColor!
              : sliderTheme.inactiveTrackColor!,
      );
    }
  }
}

class _Controls extends StatelessWidget {
  final MusicPlayer player;
  final VoidCallback? onPlay;

  const _Controls({required this.player, required this.onPlay});

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final scheme = Theme.of(context).colorScheme;
    final playback = player.playback;
    final isPlaying = playback?.isPlaying ?? false;
    final violet = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFB79AFF)
        : const Color(0xFF6A3FD0);
    Widget button(
      String id,
      IconData icon,
      String label,
      VoidCallback onTap, {
      bool? isOn,
      double size = 26,
    }) => Semantics(
      identifier: id,
      toggled: isOn,
      child: IconButton(
        tooltip: label,
        iconSize: size,
        color: isOn ?? false ? violet : scheme.onSurface,
        onPressed: playback == null ? null : onTap,
        icon: Icon(icon),
      ),
    );
    final repeat = playback?.repeat ?? RepeatSongs.off;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        button(
          'music-shuffle',
          Icons.shuffle_rounded,
          l10n.musicShuffle,
          player.toggleShuffle,
          isOn: playback?.shuffle ?? false,
        ),
        button(
          'music-previous',
          Icons.skip_previous_rounded,
          l10n.musicPrevious,
          player.previous,
          size: 34,
        ),
        Semantics(
          identifier: 'music-play',
          child: IconButton(
            tooltip: isPlaying ? l10n.musicPause : l10n.musicPlay,
            iconSize: 38,
            style: IconButton.styleFrom(
              fixedSize: const Size.square(72),
              backgroundColor: scheme.onSurface,
              foregroundColor: scheme.surface,
              disabledBackgroundColor: scheme.onSurface.withValues(alpha: 0.12),
            ),
            onPressed: onPlay,
            icon: Icon(
              isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
            ),
          ),
        ),
        button(
          'music-next',
          Icons.skip_next_rounded,
          l10n.musicNext,
          player.next,
          size: 34,
        ),
        button(
          'music-repeat',
          repeat == RepeatSongs.one
              ? Icons.repeat_one_rounded
              : Icons.repeat_rounded,
          switch (repeat) {
            RepeatSongs.off => l10n.musicRepeat,
            RepeatSongs.all => l10n.musicRepeatAll,
            RepeatSongs.one => l10n.musicRepeatOne,
          },
          player.changeRepeat,
          isOn: repeat != RepeatSongs.off,
        ),
      ],
    );
  }
}

class _SongRow extends StatelessWidget {
  final Song song;
  final bool isCurrent;
  final VoidCallback onTap;

  const _SongRow({
    required this.song,
    required this.isCurrent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      identifier: 'music-song-${song.id}',
      selected: isCurrent,
      child: Material(
        color: isCurrent
            ? PhysiqueOSColors.music.withValues(alpha: 0.18)
            : Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsetsDirectional.only(
            start: Dimens.spacing8,
            end: Dimens.spacing16,
          ),
          leading: SongDisc(song, size: 40),
          title: Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: song.artist == null
              ? null
              : Text(
                  song.artist!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
          trailing: song.duration <= Duration.zero
              ? null
              : Text(
                  formatLength(song.duration),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
          onTap: onTap,
        ),
      ),
    );
  }
}
