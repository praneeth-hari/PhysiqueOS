// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The brand colours (docs/physiqueos/BRAND.md).
abstract final class PhysiqueOSBrandColors {
  static const ink = Color(0xFF0E1012);
  static const lime = Color(0xFFC6FF00);
}

/// The "P" symbol, in the 500 x 650 units of
/// `assets/physiqueos/brand/physiqueos_symbol.svg` (a test keeps them equal).
abstract final class PhysiqueOSSymbolGeometry {
  static const width = 500.0;
  static const height = 650.0;

  static const bowl = <Offset>[
    Offset(0, 0),
    Offset(370, 0),
    Offset(500, 130),
    Offset(500, 340),
    Offset(370, 470),
    Offset(155, 470),
    Offset(295, 330),
    Offset(360, 330),
    Offset(360, 145),
    Offset(145, 145),
  ];

  static const stem = <Offset>[
    Offset(135, 175),
    Offset(135, 515),
    Offset(0, 650),
    Offset(0, 310),
  ];

  static const shapes = [bowl, stem];
}

/// The "P" symbol in [color], filling its box at the symbol's aspect ratio.
class PhysiqueOSSymbol extends StatelessWidget {
  final Color color;

  const PhysiqueOSSymbol({super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio:
          PhysiqueOSSymbolGeometry.width / PhysiqueOSSymbolGeometry.height,
      child: CustomPaint(painter: PhysiqueOSSymbolPainter(color)),
    );
  }
}

class PhysiqueOSSymbolPainter extends CustomPainter {
  final Color color;

  const PhysiqueOSSymbolPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(
      size.width / PhysiqueOSSymbolGeometry.width,
      size.height / PhysiqueOSSymbolGeometry.height,
    );
    final dx = (size.width - PhysiqueOSSymbolGeometry.width * scale) / 2;
    final dy = (size.height - PhysiqueOSSymbolGeometry.height * scale) / 2;
    final path = Path();
    for (final shape in PhysiqueOSSymbolGeometry.shapes) {
      path.addPolygon([
        for (final p in shape) Offset(dx + p.dx * scale, dy + p.dy * scale),
      ], true);
    }
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(PhysiqueOSSymbolPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// The in-app logo (home app bar, version banner, About dialog): the symbol
/// in lime on a dark theme and in ink on a light one, as on the brand board.
/// It follows the active theme, like upstream's logo did.
class PhysiqueOSLogo extends StatelessWidget {
  const PhysiqueOSLogo({super.key});

  static Color colorFor(Brightness brightness) => brightness == Brightness.dark
      ? PhysiqueOSBrandColors.lime
      : PhysiqueOSBrandColors.ink;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: PhysiqueOSSymbol(color: colorFor(Theme.of(context).brightness)),
    );
  }
}

/// The Flutter splash mark: the lime symbol on an ink circle, the same
/// picture as the Android 12+ system splash, so the hand-off is seamless.
/// [animation] runs 0 → 1 once; the symbol swells slightly and settles.
class PhysiqueOSSplashMark extends StatelessWidget {
  final Animation<double> animation;
  final double size;

  const PhysiqueOSSplashMark({
    super.key,
    required this.animation,
    required this.size,
  });

  /// The symbol's height on the circle: as on the adaptive-icon canvas,
  /// where the 72dp visible circle holds a symbol 49.4dp tall.
  static const symbolHeightFactor = 49.4 / 72;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: PhysiqueOSBrandColors.ink,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: AnimatedBuilder(
            animation: animation,
            builder: (context, child) => Transform.scale(
              // 1 → 1.08 → 1: a single pulse that ends where it started.
              scale: 1 + 0.08 * math.sin(math.pi * animation.value),
              child: child,
            ),
            child: SizedBox(
              height: size * symbolHeightFactor,
              child: const PhysiqueOSSymbol(color: PhysiqueOSBrandColors.lime),
            ),
          ),
        ),
      ),
    );
  }
}
