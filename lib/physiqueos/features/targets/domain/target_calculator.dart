// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:math';

import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_entity.dart';
import 'package:opennutritracker/core/utils/calc/calorie_goal_calc.dart';
import 'package:opennutritracker/core/utils/calc/macro_calc.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';

/// A day's goals before any activity raises them.
class BaseTargets {
  final double kcal;
  final double carbs;
  final double fat;
  final double protein;

  /// Protein and fat alone need more than [kcal], so carbs were cut to zero
  /// and the macros add up to more than the calorie target.
  final bool macrosExceedKcal;

  /// [kcal] is under upstream's recommended minimum for the user. A warning
  /// only: the target is never raised.
  final bool belowRecommendedKcal;

  const BaseTargets({
    required this.kcal,
    required this.carbs,
    required this.fat,
    required this.protein,
    this.macrosExceedKcal = false,
    this.belowRecommendedKcal = false,
  });

  /// The energy the macros add up to. Differs from [kcal] when the user set
  /// grams that do not match it.
  double get macroKcal =>
      carbs * MacroCalc.carbsKcalPerGram +
      fat * MacroCalc.fatKcalPerGram +
      protein * MacroCalc.proteinKcalPerGram;
}

/// Turns [DayTargets] into goals. Pure: the calculated and percent modes go
/// through upstream's own functions, so they equal upstream's goals exactly.
abstract final class TargetCalculator {
  static BaseTargets baseTargets(
    DayTargets targets, {
    required UserEntity user,
    required ConfigEntity config,
  }) {
    final kcal = switch (targets.kcal) {
      CalculatedKcal() => CalorieGoalCalc.getTotalKcalGoal(
        user,
        0,
        kcalUserAdjustment: config.userKcalAdjustment,
        caloriesTaperEnabled: user.caloriesTaperEnabled,
      ),
      FixedKcal(:final kcal) => kcal,
    };

    var macrosExceedKcal = false;
    final (:carbs, :fat, :protein) = switch (targets.macros) {
      PercentMacros() => (
        carbs: MacroCalc.getTotalCarbsGoal(
          kcal,
          userCarbsGoal: config.userCarbGoalPct,
        ),
        fat: MacroCalc.getTotalFatsGoal(
          kcal,
          userFatsGoal: config.userFatGoalPct,
        ),
        protein: MacroCalc.getTotalProteinsGoal(
          kcal,
          userProteinsGoal: config.userProteinGoalPct,
        ),
      ),
      GramMacros(:final carbs, :final fat, :final protein) => (
        carbs: carbs,
        fat: fat,
        protein: protein,
      ),
      final BodyWeightMacros target => () {
        final macros = bodyWeightMacros(
          target,
          kcal: kcal,
          weightKg: user.weightKG,
        );
        macrosExceedKcal = macros.exceedKcal;
        return (carbs: macros.carbs, fat: macros.fat, protein: macros.protein);
      }(),
    };

    return BaseTargets(
      kcal: kcal,
      carbs: carbs,
      fat: fat,
      protein: protein,
      macrosExceedKcal: macrosExceedKcal,
      belowRecommendedKcal: CalorieGoalCalc.isBelowRecommendedDailyKcalFloor(
        goalKcal: kcal,
        gender: user.gender,
        caloriesProfile: user.caloriesProfile,
      ),
    );
  }

  static ({double carbs, double fat, double protein, bool exceedKcal})
  bodyWeightMacros(
    BodyWeightMacros target, {
    required double kcal,
    required double weightKg,
  }) {
    final protein = target.proteinPerKg * weightKg;
    final fat = switch (target.fat) {
      FatPerKg(:final gramsPerKg) => gramsPerKg * weightKg,
      FatPercent(:final fraction) => kcal * fraction / MacroCalc.fatKcalPerGram,
    };
    final carbsKcal =
        kcal -
        protein * MacroCalc.proteinKcalPerGram -
        fat * MacroCalc.fatKcalPerGram;
    return (
      carbs: max(0.0, carbsKcal) / MacroCalc.carbsKcalPerGram,
      fat: fat,
      protein: protein,
      exceedKcal: carbsKcal < 0,
    );
  }
}
