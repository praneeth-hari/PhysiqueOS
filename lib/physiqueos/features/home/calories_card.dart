// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/calc/unit_calc.dart';
import 'package:opennutritracker/core/utils/energy_unit_provider.dart';
import 'package:opennutritracker/features/settings/presentation/widgets/kcal_goal_info_screen.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/arc_painter.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';
import 'package:provider/provider.dart';

typedef MacroOfDay = ({double eaten, double goal});

/// The day's calories and macros on Today, in the green of food (seam S3). In
/// place of upstream's gauge, and like it the way to how the goal comes about.
class CaloriesCard extends StatelessWidget {
  final double kcalGoal;
  final double kcalLeft;
  final double kcalEaten;
  final double kcalBurned;
  final MacroOfDay protein;
  final MacroOfDay carbs;
  final MacroOfDay fat;

  const CaloriesCard({
    super.key,
    required this.kcalGoal,
    required this.kcalLeft,
    required this.kcalEaten,
    required this.kcalBurned,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final l10n = physiqueStringsOf(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onCard = isDark ? Colors.white : const Color(0xFF121A02);
    final quiet = isDark ? const Color(0xFFB4BCA6) : const Color(0xFF35450B);
    final texts = Theme.of(
      context,
    ).textTheme.apply(bodyColor: onCard, displayColor: onCard);
    final inKj = context.watch<EnergyUnitProvider>().usesKilojoules;
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    );
    String energy(double kcal) =>
        number.format((inKj ? UnitCalc.kcalToKj(kcal) : kcal).round());
    final isOver = kcalLeft < 0;
    // Before anything is eaten, activity can leave more than the goal.
    final left = isOver ? -kcalLeft : math.min(kcalLeft, kcalGoal);
    final leftLabel = switch ((inKj, isOver)) {
      (true, true) => '${s.kjLabel} ${s.energyTooMuchLabel}',
      (true, false) => '${s.kjLabel} ${s.energyLeftLabel}',
      (false, true) => s.kcalTooMuchLabel,
      (false, false) => s.kcalLeftLabel,
    };
    final arc = isDark ? PhysiqueOSColors.food : const Color(0xFF4E8A00);
    final gauge = SizedBox.square(
      dimension: 136,
      child: CustomPaint(
        painter: ArcPainter(
          share: kcalGoal <= 0 ? 0 : 1 - kcalLeft / kcalGoal,
          color: isOver ? Theme.of(context).colorScheme.error : arc,
          track: Colors.white.withValues(alpha: isDark ? 0.12 : 0.75),
          glows: isDark,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              children: [
                Text(energy(left), style: texts.headlineMedium),
                Text(leftLabel, style: texts.bodySmall?.copyWith(color: quiet)),
              ],
            ),
          ),
        ),
      ),
    );
    final macros = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Dimens.spacing12,
      children: [
        for (final (label, macro, color) in [
          (s.proteinLabel, protein, const Color(0xFF37C99A)),
          (s.carbsLabel, carbs, const Color(0xFFF0A72B)),
          (s.fatLabel, fat, const Color(0xFFFF7C62)),
        ])
          MergeSemantics(
            child: Row(
              spacing: Dimens.spacing12,
              children: [
                _Level(
                  share: macro.goal <= 0 ? 0 : macro.eaten / macro.goal,
                  color: color,
                  track: onCard.withValues(alpha: 0.14),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.todayMacro(
                          '${macro.eaten.toInt()}',
                          '${macro.goal.toInt()}',
                        ),
                        style: texts.titleSmall?.copyWith(fontSize: 15),
                      ),
                      Text(
                        label,
                        style: texts.bodySmall?.copyWith(color: quiet),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
    final isWide = MediaQuery.textScalerOf(context).scale(10) <= 14;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimens.spacing16,
        vertical: Dimens.spacing4,
      ),
      child: Semantics(
        identifier: 'home-kcal-gauge',
        button: true,
        hint: s.settingsKcalGoalInfoLabel,
        child: Material(
          clipBehavior: Clip.antiAlias,
          borderRadius: BorderRadius.circular(32),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              border: isDark
                  ? Border.all(
                      color: PhysiqueOSColors.food.withValues(alpha: 0.16),
                    )
                  : null,
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: isDark
                    ? const [Color(0xFF26340B), Color(0xFF12170A)]
                    : const [Color(0xFFC9F36B), Color(0xFFC9F36B)],
              ),
            ),
            child: InkWell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const KcalGoalInfoScreen(),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(Dimens.spacing16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: Dimens.spacing8,
                  children: [
                    if (isWide)
                      Row(
                        spacing: Dimens.spacing20,
                        children: [
                          gauge,
                          Expanded(child: macros),
                        ],
                      )
                    else ...[
                      Center(child: gauge),
                      macros,
                    ],
                    Text(
                      [
                        l10n.todayEaten(
                          energy(kcalEaten),
                          '${energy(kcalGoal)} ${inKj ? s.kjLabel : s.kcalLabel}',
                        ),
                        if (kcalBurned >= 0.5)
                          l10n.todayBurned(energy(kcalBurned)),
                      ].join(', '),
                      style: texts.bodySmall?.copyWith(color: quiet),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// How much of a macro's goal is eaten, as an upright bar.
class _Level extends StatelessWidget {
  final double share;
  final Color color;
  final Color track;

  const _Level({required this.share, required this.color, required this.track});

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(3),
    child: Container(
      width: 6,
      height: 36,
      color: track,
      alignment: Alignment.bottomCenter,
      child: FractionallySizedBox(
        heightFactor: share.clamp(0.0, 1.0),
        child: ColoredBox(color: color, child: const SizedBox.expand()),
      ),
    ),
  );
}
