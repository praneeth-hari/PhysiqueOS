// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:opennutritracker/core/domain/entity/user_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_kcal_goal_usecase.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_service.dart';

/// Upstream's kcal goal for today, or the user's own target when one applies.
/// Registered in place of [GetKcalGoalUsecase] (plan AD-7).
class PhysiqueGetKcalGoalUsecase extends GetKcalGoalUsecase {
  final TargetService _service;

  PhysiqueGetKcalGoalUsecase(
    super.userRepository,
    super.configRepository,
    super.userActivityRepository,
    this._service,
  );

  @override
  Future<double> getKcalGoal({
    UserEntity? userEntity,
    double? totalKcalActivitiesParam,
    double? kcalUserAdjustment,
  }) async {
    final goal = await _service.whenActive<double>((targets) async {
      final today = targets.todayKey;
      final upstream = await targets.upstreamDay(today);
      if (upstream != null) {
        // What the Diary shows, activity included. A caller that brings its
        // own activity wants a base, which such a day does not have.
        return totalKcalActivitiesParam == null
            ? upstream.row?.calorieGoal
            : null;
      }
      final base = await targets.baseFor(
        await targets.dayTypeOf(today),
        user: userEntity,
      );
      return base.kcal +
          (totalKcalActivitiesParam ?? await targets.burnedOn(today));
    });
    return goal ??
        await super.getKcalGoal(
          userEntity: userEntity,
          totalKcalActivitiesParam: totalKcalActivitiesParam,
          kcalUserAdjustment: kcalUserAdjustment,
        );
  }
}
