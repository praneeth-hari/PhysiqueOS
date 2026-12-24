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
          MuscleStatus.insufficientData => const Color(0xFF55555A),
        }
      : switch (this) {
          MuscleStatus.recentlyTrained => const Color(0xFFD4502F),
          MuscleStatus.trainAgainSoon => const Color(0xFFD08A14),
          MuscleStatus.potentiallyRecovered => const Color(0xFF1E8E82),
          MuscleStatus.insufficientData => const Color(0xFF6E6E73),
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
          child: BodyView(figure, {
            for (final muscle in figure.muscles.keys)
              // Without enough data, the muscle stays as the picture has it.
              if (statuses[muscle] case final status?
                  when status != MuscleStatus.insufficientData)
                muscle: status.color(context),
          }),
        ),
      ),
    );
  }
}

/// A body with its muscles in [colors].
class BodyView extends StatelessWidget {
  final BodyFigure figure;
  final Map<Muscle, Color> colors;

  /// Whether the muscles of [colors] shine.
  final bool glows;

  const BodyView(this.figure, this.colors, {super.key, this.glows = false});

  @override
  Widget build(BuildContext context) => CustomPaint(
    // Painted over the picture, so that the colors keep its shading.
    foregroundPainter: BodyPainter(figure, colors, glows: glows),
    child: Image.asset(
      figure.picture,
      fit: BoxFit.fill,
      excludeFromSemantics: true,
      gaplessPlayback: true,
    ),
  );
}

/// Lights up the muscles of [colors] on a body's picture.
class BodyPainter extends CustomPainter {
  final BodyFigure figure;
  final Map<Muscle, Color> colors;
  final bool glows;

  const BodyPainter(this.figure, this.colors, {this.glows = false});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / BodyFigure.size.width);
    for (final MapEntry(:key, :value) in colors.entries) {
      final muscle = figure.muscles[key];
      if (muscle == null) continue;
      if (glows) {
        canvas.drawPath(
          muscle,
          Paint()
            ..color = value.withValues(alpha: 0.45)
            ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 30),
        );
      }
      canvas.drawPath(
        muscle,
        Paint()
          ..blendMode = BlendMode.screen
          ..color = value.withValues(alpha: 0.8),
      );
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
