// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A share of a day's goal, as an arc open at the bottom.
class ArcPainter extends CustomPainter {
  final double share;
  final Color color;
  final Color track;
  final bool glows;

  const ArcPainter({
    required this.share,
    required this.color,
    required this.track,
    required this.glows,
  });

  static const _start = 140 * math.pi / 180;
  static const _sweep = 260 * math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    const width = 12.0;
    final bounds = (Offset.zero & size).deflate(width / 2 + 3);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width;
    canvas.drawArc(bounds, _start, _sweep, false, paint..color = track);
    final sweep = _sweep * share.clamp(0.0, 1.0);
    if (sweep == 0) return;
    if (glows) {
      canvas.drawArc(
        bounds,
        _start,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = width
          ..color = color.withValues(alpha: 0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
    }
    canvas.drawArc(bounds, _start, sweep, false, paint..color = color);
  }

  @override
  bool shouldRepaint(ArcPainter old) =>
      share != old.share || color != old.color || track != old.track;
}
