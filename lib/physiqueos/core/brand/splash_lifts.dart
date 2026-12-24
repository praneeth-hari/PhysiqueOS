// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';

/// Three lifts for the opening screen: a squat, a bench press and a pull-up in
/// slanted bands, one below the other. Each slides in from a side as a plain
/// colour, in which its photo appears. Later they slide on, and what is behind
/// them is seen.
class SplashLifts extends StatelessWidget {
  /// When the bands start to leave, on [seconds].
  static const leaveAt = 1.8;

  /// Seconds since the opening started.
  final Animation<double> seconds;

  const SplashLifts({super.key, required this.seconds});

  /// Each with the part of its photo to keep where not all of it fits.
  static const _bands = [
    (
      photo: 'squat',
      color: PhysiqueOSColors.training,
      keep: Alignment(0, -0.6),
    ),
    (photo: 'bench', color: PhysiqueOSColors.water, keep: Alignment(-0.9, 0)),
    (photo: 'pull-up', color: PhysiqueOSColors.music, keep: Alignment(0, -0.6)),
  ];

  static double _part(double at, double from, double to, [Curve? curve]) =>
      (curve ?? Curves.linear).transform(
        ((at - from) / (to - from)).clamp(0.0, 1.0),
      );

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRect(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          return Stack(
            children: [
              for (final (index, band) in _bands.indexed)
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: seconds,
                    // Made once, so that the photos are ready in time.
                    child: Image.asset(
                      'assets/physiqueos/photos/opening-${band.photo}.webp',
                      fit: BoxFit.cover,
                      alignment: band.keep,
                    ),
                    builder: (context, photo) =>
                        _band(size, index, band.color, photo!),
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );

  Widget _band(Size size, int index, Color color, Widget photo) {
    final slant = _slantOf(size);
    final at = seconds.value;
    final starts = 0.1 + index * 0.24;
    final arrived = _part(at, starts, starts + 0.55, Curves.easeOutQuint);
    final left = _part(
      at,
      leaveAt + index * 0.09,
      leaveAt + 0.65 + index * 0.09,
      Curves.easeInOutCubic,
    );
    // The middle one comes from the right, the others from the left. All of
    // them go on the way they came, along the slant.
    final way = index == 1 ? -1.0 : 1.0;
    final moved = way * (arrived - 1 + left) * 1.1;

    final path = _shapeOf(size, index);
    final bounds = path.getBounds();
    final seen = Rect.fromLTRB(
      bounds.left,
      math.max(bounds.top, 0),
      bounds.right,
      bounds.bottom,
    );
    final plain = 1 - _part(at, starts + 0.16, starts + 0.6);
    final tint = 0.85 * (1 - _part(at, starts + 0.45, starts + 1.05));
    final zoom = 1.14 - 0.14 * _part(at, starts, starts + 2, Curves.easeOut);

    return Transform.translate(
      offset: Offset(moved * size.width, -moved * slant),
      child: ClipPath(
        clipper: _Shape(path),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fromRect(
              rect: seen,
              child: ColorFiltered(
                colorFilter: ColorFilter.mode(
                  color.withValues(alpha: tint),
                  BlendMode.color,
                ),
                child: Transform.scale(scale: zoom, child: photo),
              ),
            ),
            Positioned.fromRect(
              rect: bounds,
              child: ColoredBox(color: color.withValues(alpha: plain)),
            ),
          ],
        ),
      ),
    );
  }

  /// How much higher a band is at the right than at the left.
  static double _slantOf(Size size) =>
      math.min(size.width * 0.22, size.height * 0.12);

  static Path _shapeOf(Size size, int index) {
    const gap = 4.0;
    final slant = _slantOf(size);
    // Where the cuts are at the left edge.
    final cuts = [(size.height + slant) / 3, (size.height + slant) * 2 / 3];
    final top = index == 0 ? null : cuts[index - 1] + gap / 2;
    final bottom = index == 2 ? null : cuts[index] - gap / 2;
    return Path()..addPolygon([
      // The first comes from further down, and the last leaves upwards: they
      // have more above and below for that.
      Offset(0, top ?? -2 * slant),
      Offset(size.width, top == null ? -2 * slant : top - slant),
      Offset(size.width, bottom == null ? size.height + slant : bottom - slant),
      Offset(0, bottom ?? size.height + slant),
    ], true);
  }
}

class _Shape extends CustomClipper<Path> {
  final Path path;

  const _Shape(this.path);

  @override
  Path getClip(Size size) => path;

  @override
  bool shouldReclip(_Shape oldClipper) => path != oldClipper.path;
}
