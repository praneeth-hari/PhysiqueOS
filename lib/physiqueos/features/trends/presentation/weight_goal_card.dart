// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/domain/entity/body_weight_unit_entity.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/features/profile/presentation/utils/profile_display_format.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_look.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:opennutritracker/physiqueos/features/trends/domain/training_history.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The way to the user's target weight, as a gold arc. Opens every weight.
class WeightGoalCard extends StatelessWidget {
  /// Oldest first.
  final List<double> weightsKg;
  final double? goalKg;
  final BodyWeightUnit unit;

  const WeightGoalCard({
    super.key,
    required this.weightsKg,
    required this.goalKg,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final s = S.of(context);
    final theme = Theme.of(context);
    final texts = theme.textTheme;
    const quiet = Color(0xFFE3D6A8);
    final journey = WeightJourney.of(weightsKg, goalKg);
    String weight(double kg) => formatBodyWeight(
      kg,
      unit,
      kgLabel: s.kgLabel,
      lbLabel: s.lbsLabel,
      stLabel: s.stLabel,
    );
    final detail = switch (journey) {
      null => weightsKg.isEmpty ? l10n.trendsWeightNone : l10n.trendsNoGoal,
      WeightJourney(isReached: true) => s.profileTargetWeightReached,
      WeightJourney(hasMoved: false) => l10n.trendsLeft(weight(journey.leftKg)),
      WeightJourney(isGain: true) => l10n.trendsGained(
        weight(journey.doneKg),
        weight(journey.leftKg),
      ),
      _ => l10n.trendsLost(weight(journey.doneKg), weight(journey.leftKg)),
    };
    return Semantics(
      identifier: 'trends-weight-goal',
      button: true,
      child: Material(
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(28),
        child: Ink(
          decoration: glowCard(PhysiqueOSColors.walking),
          child: InkWell(
            onTap: () => Navigator.of(
              context,
            ).pushNamed(NavigationOptions.weightHistoryRoute),
            child: Padding(
              padding: const EdgeInsets.all(Dimens.spacing20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: Dimens.spacing8,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.end,
                    spacing: Dimens.spacing12,
                    children: [
                      Text(
                        weightsKg.isEmpty
                            ? s.weightHistoryWeightLabel
                            : weight(weightsKg.last),
                        style: texts.headlineSmall,
                      ),
                      if (goalKg case final goal?)
                        Text(
                          l10n.trendsGoal(weight(goal)),
                          style: texts.bodyMedium?.copyWith(color: quiet),
                        ),
                    ],
                  ),
                  if (journey != null)
                    SizedBox(
                      height: 62,
                      child: CustomPaint(
                        painter: _WayPainter(
                          share: journey.share,
                          color: PhysiqueOSColors.walking,
                          track: const Color(0x33FFFFFF),
                        ),
                      ),
                    ),
                  Text(detail, style: texts.bodySmall?.copyWith(color: quiet)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A low arc from the start to the goal, with a dot where the user is.
class _WayPainter extends CustomPainter {
  final double share;
  final Color color;
  final Color track;

  const _WayPainter({
    required this.share,
    required this.color,
    required this.track,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const edge = 12.0;
    final way = Path()
      ..moveTo(edge, size.height - edge)
      ..quadraticBezierTo(
        size.width / 2,
        2 * edge - size.height,
        size.width - edge,
        size.height - edge,
      );
    final metric = way.computeMetrics().single;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 12;
    canvas.drawPath(way, paint..color = track);
    final length = metric.length * share.clamp(0.0, 1.0);
    if (length > 0) {
      final done = metric.extractPath(0, length);
      canvas
        ..drawPath(
          done,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 12
            ..color = color.withValues(alpha: 0.5)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
        )
        ..drawPath(done, paint..color = color);
    }
    final here = metric.getTangentForOffset(length)!.position;
    canvas
      ..drawCircle(here, 10, Paint()..color = color)
      ..drawCircle(here, 8, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_WayPainter old) =>
      share != old.share || color != old.color || track != old.track;
}
