// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/tracked_day_entity.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/arc_painter.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_look.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// What was eaten on a day against its goals, in the green of food.
class EatenCard extends StatelessWidget {
  final List<IntakeEntity> intakes;

  /// Null on a day without goals: nothing was logged on it yet.
  final TrackedDayEntity? goals;

  const EatenCard({super.key, required this.intakes, required this.goals});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final l10n = physiqueStringsOf(context);
    final texts = Theme.of(
      context,
    ).textTheme.apply(bodyColor: Colors.white, displayColor: Colors.white);
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    );
    String energy(double kcal) =>
        number.format(EnergyDisplay.displayValue(context, kcal));
    double sum(double Function(IntakeEntity) of) => intakes.fold(0, (sum, i) {
      final value = of(i);
      return value.isFinite ? sum + value : sum;
    });

    final unit = EnergyDisplay.unitLabel(context);
    final eaten = sum((i) => i.totalKcal);
    final goal = goals?.calorieGoal ?? 0;
    final isOver = goal > 0 && eaten > goal;
    final quiet = texts.bodySmall?.copyWith(color: const Color(0xFFB4BCA6));
    Widget figure(String value, String label) => MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: texts.titleMedium?.copyWith(height: 1.2)),
          Text(label, style: quiet),
        ],
      ),
    );
    final gauge = SizedBox.square(
      dimension: 152,
      child: CustomPaint(
        painter: ArcPainter(
          share: goal <= 0 ? 0 : eaten / goal,
          color: isOver
              ? Theme.of(context).colorScheme.error
              : PhysiqueOSColors.food,
          track: Colors.white.withValues(alpha: 0.12),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 26),
          child: MergeSemantics(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                children: [
                  Text(energy(eaten), style: texts.headlineMedium),
                  Text(l10n.diaryEaten(unit), style: quiet),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final figures = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Dimens.spacing8,
      children: [
        if (goal > 0)
          figure(
            energy((goal - eaten).abs()),
            isOver ? l10n.diaryOver(unit) : l10n.diaryLeft(unit),
          ),
        for (final (label, eaten, goal) in [
          (s.proteinLabel, sum((i) => i.totalProteinsGram), goals?.proteinGoal),
          (s.carbsLabel, sum((i) => i.totalCarbsGram), goals?.carbsGoal),
          (s.fatLabel, sum((i) => i.totalFatsGram), goals?.fatGoal),
        ])
          figure(
            goal == null || goal <= 0
                ? '${number.format(eaten.toInt())} ${s.gramUnit}'
                : l10n.todayMacro('${eaten.toInt()}', '${goal.toInt()}'),
            label,
          ),
      ],
    );
    final isWide = MediaQuery.textScalerOf(context).scale(10) <= 14;
    return Semantics(
      identifier: 'diary-eaten',
      container: true,
      explicitChildNodes: true,
      child: Container(
        decoration: glowCard(PhysiqueOSColors.food, radius: 32),
        padding: const EdgeInsets.all(Dimens.spacing16),
        child: isWide
            ? Row(
                spacing: Dimens.spacing20,
                children: [
                  gauge,
                  Expanded(child: figures),
                ],
              )
            : Column(spacing: Dimens.spacing8, children: [gauge, figures]),
      ),
    );
  }
}
