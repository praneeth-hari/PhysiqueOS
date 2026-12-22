// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:opennutritracker/core/domain/entity/tracked_day_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_macro_goal_usecase.dart';
import 'package:opennutritracker/core/utils/calc/macro_calc.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_service.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_calculator.dart';

/// Upstream's macro goals for today, or the user's own when targets apply.
/// Registered in place of [GetMacroGoalUsecase] (plan AD-7).
///
/// The caller passes today's kcal goal, activity included. What it has over
/// the day's base is the activity bonus, split 60/25/15 as upstream splits it
/// into the stored day (R2), so Home and the Diary agree.
class PhysiqueGetMacroGoalUsecase extends GetMacroGoalUsecase {
  final TargetService _service;

  PhysiqueGetMacroGoalUsecase(super.configRepository, this._service);

  @override
  Future<double> getCarbsGoal(double totalCalorieGoal) async =>
      await _goal(
        totalCalorieGoal,
        (base) => base.carbs,
        (row) => row.carbsGoal,
        MacroCalc.getTotalCarbsGoal,
      ) ??
      await super.getCarbsGoal(totalCalorieGoal);

  @override
  Future<double> getFatsGoal(double totalCalorieGoal) async =>
      await _goal(
        totalCalorieGoal,
        (base) => base.fat,
        (row) => row.fatGoal,
        MacroCalc.getTotalFatsGoal,
      ) ??
      await super.getFatsGoal(totalCalorieGoal);

  @override
  Future<double> getProteinsGoal(double totalCalorieGoal) async =>
      await _goal(
        totalCalorieGoal,
        (base) => base.protein,
        (row) => row.proteinGoal,
        MacroCalc.getTotalProteinsGoal,
      ) ??
      await super.getProteinsGoal(totalCalorieGoal);

  Future<double?> _goal(
    double totalKcal,
    double Function(BaseTargets base) macroOf,
    double? Function(TrackedDayEntity row) storedMacroOf,
    double Function(double kcal) bonusOf,
  ) => _service.whenActive<double>((targets) async {
    final today = targets.todayKey;
    final upstream = await targets.upstreamDay(today);
    if (upstream != null) {
      final row = upstream.row;
      // Only for the goal of that row, as the kcal use case returns it.
      return row != null && row.calorieGoal == totalKcal
          ? storedMacroOf(row)
          : null;
    }
    final base = await targets.baseFor(await targets.dayTypeOf(today));
    return macroOf(base) + bonusOf(totalKcal - base.kcal);
  });
}
