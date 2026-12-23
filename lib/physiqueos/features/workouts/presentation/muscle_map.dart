// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle_recovery.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/body_figure.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

extension MuscleStatusColor on MuscleStatus {
  Color color(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? switch (this) {
          MuscleStatus.recentlyTrained => const Color(0xFFFF8A73),
          MuscleStatus.trainAgainSoon => const Color(0xFFF5B14C),
          MuscleStatus.potentiallyRecovered => const Color(0xFF45C4B8),
          MuscleStatus.insufficientData => const Color(0xFF3D4A60),
        }
      : switch (this) {
          MuscleStatus.recentlyTrained => const Color(0xFFD4502F),
          MuscleStatus.trainAgainSoon => const Color(0xFFD08A14),
          MuscleStatus.potentiallyRecovered => const Color(0xFF1E8E82),
          MuscleStatus.insufficientData => const Color(0xFFD2D9E3),
        };
}

/// The body from the front and the back, every muscle in its status's color.
class MuscleMap extends StatelessWidget {
  final Map<Muscle, MuscleStatus> statuses;
  final ValueChanged<Muscle> onTap;

  const MuscleMap({super.key, required this.statuses, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Row(
          children: [
            for (final (id, side, figure) in [
              ('front', l10n.musclesFront, BodyFigure.front),
              ('back', l10n.musclesBack, BodyFigure.back),
            ])
              Expanded(
                child: Column(
                  spacing: Dimens.spacing4,
                  children: [
                    Semantics(
                      identifier: 'muscles-$id',
                      image: true,
                      label: l10n.musclesFigure(side),
                      child: _figure(context, figure),
                    ),
                    ExcludeSemantics(
                      child: Text(
                        side,
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _figure(BuildContext context, BodyFigure figure) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AspectRatio(
      aspectRatio: BodyFigure.size.aspectRatio,
      child: LayoutBuilder(
        builder: (context, space) => GestureDetector(
          // The list below the map is the way in for a screen reader.
          excludeFromSemantics: true,
          behavior: HitTestBehavior.opaque,
          onTapUp: (tap) {
            final scale = BodyFigure.size.width / space.maxWidth;
            final muscle = figure.at(tap.localPosition * scale);
            if (muscle != null) onTap(muscle);
          },
          child: CustomPaint(
            size: Size.infinite,
            painter: BodyPainter(
              figure,
              {
                for (final muscle in figure.muscles.keys)
                  muscle: (statuses[muscle] ?? MuscleStatus.insufficientData)
                      .color(context),
              },
              rest: isDark ? const Color(0xFF2A3548) : const Color(0xFFE6EBF1),
              skin: isDark ? const Color(0xFF172031) : const Color(0xFFFFFFFF),
              line: isDark ? const Color(0xFF52617A) : const Color(0xFFB4C0D0),
            ),
          ),
        ),
      ),
    );
  }
}

/// Draws a body with its muscles in [colors].
class BodyPainter extends CustomPainter {
  final BodyFigure figure;
  final Map<Muscle, Color> colors;

  /// Of the muscles [colors] does not name, and of the other parts.
  final Color rest;
  final Color skin;
  final Color line;

  /// Whether the muscles of [colors] shine.
  final bool glows;

  const BodyPainter(
    this.figure,
    this.colors, {
    required this.rest,
    required this.skin,
    required this.line,
    this.glows = false,
  });

  /// Muscles that shine on a dark card.
  const BodyPainter.glowing(this.figure, this.colors)
    : rest = const Color(0xFF453A33),
      skin = const Color(0xFF1F1713),
      line = const Color(0xFF7D6F66),
      glows = true;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / BodyFigure.size.width);
    for (final part in [figure.outline, BodyFigure.head]) {
      canvas
        ..drawPath(part, Paint()..color = skin)
        ..drawPath(
          part,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = line,
        );
    }
    canvas.drawPath(figure.details, Paint()..color = rest);
    if (glows) {
      for (final MapEntry(:key, :value) in colors.entries) {
        final muscle = figure.muscles[key];
        if (muscle == null) continue;
        canvas.drawPath(
          muscle,
          Paint()
            ..color = value.withValues(alpha: 0.55)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
        );
      }
    }
    for (final MapEntry(:key, :value) in figure.muscles.entries) {
      canvas.drawPath(value, Paint()..color = colors[key] ?? rest);
    }
  }

  @override
  bool shouldRepaint(BodyPainter old) => true;
}

/// A status in its color and in words.
class MuscleStatusTag extends StatelessWidget {
  final MuscleStatus status;

  const MuscleStatusTag(this.status, {super.key});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: Dimens.spacing8,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(
          color: status.color(context),
          borderRadius: BorderRadius.circular(4),
        ),
        child: const SizedBox.square(dimension: 14),
      ),
      Flexible(child: Text(status.label(physiqueStringsOf(context)))),
    ],
  );
}
