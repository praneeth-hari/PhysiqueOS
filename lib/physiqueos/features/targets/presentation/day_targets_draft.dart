// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:opennutritracker/core/utils/calc/macro_calc.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_calculator.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';

enum MacroMode { percent, grams, bodyWeight }

/// One kind of day while it is being edited. Holds a value for every mode, so
/// switching modes back and forth loses nothing. A null value is a field that
/// is empty or not a number.
class DayTargetsDraft {
  bool fixedKcal;
  double? kcal;

  MacroMode macroMode;
  double? carbs;
  double? fat;
  double? protein;
  double? proteinPerKg;
  bool fatByPercent;
  double? fatPerKg;

  /// 0 to 100, as the user types it.
  double? fatPercent;

  DayTargetsDraft._({
    required this.fixedKcal,
    required this.kcal,
    required this.macroMode,
    required this.carbs,
    required this.fat,
    required this.protein,
    required this.proteinPerKg,
    required this.fatByPercent,
    required this.fatPerKg,
    required this.fatPercent,
  });

  /// Edits [targets]. The modes not in use start from what the day works out
  /// to now, [base], rounded: the user's own numbers, never a recommendation.
  factory DayTargetsDraft.of(
    DayTargets targets, {
    required BaseTargets base,
    required double weightKg,
  }) {
    double tidy(double value, double max, {double step = 1}) =>
        ((value / step).round() * step).clamp(0, max).toDouble();
    double perKg(double grams, double max) =>
        weightKg > 0 ? (tidy(grams / weightKg * 10, max * 10) / 10) : 0;

    final draft = DayTargetsDraft._(
      fixedKcal: false,
      kcal: tidy(
        base.kcal,
        FixedKcal.max,
        step: 10,
      ).clamp(FixedKcal.min, FixedKcal.max),
      macroMode: MacroMode.percent,
      carbs: tidy(base.carbs, MacroTarget.maxGrams),
      fat: tidy(base.fat, MacroTarget.maxGrams),
      protein: tidy(base.protein, MacroTarget.maxGrams),
      proteinPerKg: perKg(base.protein, BodyWeightMacros.maxProteinPerKg),
      fatByPercent: false,
      fatPerKg: perKg(base.fat, FatPerKg.max),
      fatPercent: base.kcal > 0
          ? tidy(base.fat * MacroCalc.fatKcalPerGram / base.kcal * 100, 100)
          : 0,
    );
    if (targets.kcal case FixedKcal(:final kcal)) {
      draft
        ..fixedKcal = true
        ..kcal = kcal;
    }
    switch (targets.macros) {
      case PercentMacros():
        break;
      case GramMacros(:final carbs, :final fat, :final protein):
        draft
          ..macroMode = MacroMode.grams
          ..carbs = carbs
          ..fat = fat
          ..protein = protein;
      case BodyWeightMacros(:final proteinPerKg, :final fat):
        draft
          ..macroMode = MacroMode.bodyWeight
          ..proteinPerKg = proteinPerKg;
        switch (fat) {
          case FatPerKg(:final gramsPerKg):
            draft.fatPerKg = gramsPerKg;
          case FatPercent(:final fraction):
            draft
              ..fatByPercent = true
              ..fatPercent = fraction * 100;
        }
    }
    return draft;
  }

  /// The targets as edited, or null while a value in use is missing or out of
  /// range.
  DayTargets? toTargets() {
    final KcalTarget? kcalTarget = switch ((fixedKcal, kcal)) {
      (false, _) => const CalculatedKcal(),
      (true, final kcal?) => FixedKcal(kcal),
      (true, null) => null,
    };
    final FatTarget? fatTarget = switch ((fatByPercent, fatPercent, fatPerKg)) {
      (true, final percent?, _) => FatPercent(percent / 100),
      (false, _, final grams?) => FatPerKg(grams),
      _ => null,
    };
    final MacroTarget? macros = switch (macroMode) {
      MacroMode.percent => const PercentMacros(),
      MacroMode.grams => switch ((carbs, fat, protein)) {
        (final carbs?, final fat?, final protein?) => GramMacros(
          carbs: carbs,
          fat: fat,
          protein: protein,
        ),
        _ => null,
      },
      MacroMode.bodyWeight => switch ((proteinPerKg, fatTarget)) {
        (final protein?, final fat?) => BodyWeightMacros(
          proteinPerKg: protein,
          fat: fat,
        ),
        _ => null,
      },
    };
    if (kcalTarget == null || macros == null) return null;
    final targets = DayTargets(kcal: kcalTarget, macros: macros);
    return targets.isValid ? targets : null;
  }
}
