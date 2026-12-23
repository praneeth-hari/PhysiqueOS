// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/song.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The name of [playlist]; null is all songs.
String playlistLabel(PhysiqueStrings l10n, Playlist? playlist) =>
    switch (playlist) {
      Playlist.gym => l10n.musicGym,
      Playlist.warmUp => l10n.musicWarmUp,
      null => l10n.musicAll,
    };

String formatLength(Duration length) =>
    '${length.inMinutes}:${'${length.inSeconds % 60}'.padLeft(2, '0')}';

/// The color a song always has: most files bring no picture.
Color songColor(Song? song) => song == null
    ? PhysiqueOSColors.music
    : const [
        PhysiqueOSColors.music,
        PhysiqueOSColors.training,
        PhysiqueOSColors.water,
        PhysiqueOSColors.progress,
        PhysiqueOSColors.walking,
        PhysiqueOSColors.food,
      ][song.id % 6];

/// A record in the color of [song].
class SongDisc extends StatelessWidget {
  final Song? song;
  final double size;

  const SongDisc(this.song, {super.key, required this.size});

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _DiscPainter(songColor(song)),
  );
}

class _DiscPainter extends CustomPainter {
  final Color color;

  const _DiscPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    final groove = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.025
      ..color = Colors.white.withValues(alpha: 0.4);
    canvas
      ..drawCircle(center, radius, Paint()..color = color)
      ..drawCircle(center, radius * 0.86, groove)
      ..drawCircle(center, radius * 0.52, groove)
      ..drawCircle(
        center,
        radius * 0.35,
        Paint()..color = const Color(0xFFE8ECF0),
      )
      ..drawCircle(
        center,
        radius * 0.11,
        Paint()..color = const Color(0xFF7D8896),
      );
  }

  @override
  bool shouldRepaint(_DiscPainter old) => old.color != color;
}
