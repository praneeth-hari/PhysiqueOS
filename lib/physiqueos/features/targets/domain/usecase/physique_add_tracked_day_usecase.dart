// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:opennutritracker/core/domain/usecase/add_tracked_day_usecase.dart';
import 'package:opennutritracker/core/utils/calc/macro_calc.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_service.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_snapshot.dart';

/// Writes a day's goals from the user's own targets when they apply, and
/// records what they started from. Registered in place of
/// [AddTrackedDayUsecase] (plan AD-7).
///
/// Upstream's callers compute "the goal" for today and pass it for whichever
/// day they write. With targets on those arguments are ignored: each day's
/// goals are worked out here, for that day.
class PhysiqueAddTrackedDayUsecase extends AddTrackedDayUsecase {
  final TargetService _service;

  PhysiqueAddTrackedDayUsecase(super.trackedDayRepository, this._service);

  @override
  Future<void> addNewTrackedDay(
    DateTime day,
    double totalKcalGoal,
    double totalCarbsGoal,
    double totalFatGoal,
    double totalProteinGoal,
  ) async {
    final handled = await _create(day, (kcal, carbs, fat, protein) async {
      await super.addNewTrackedDay(day, kcal, carbs, fat, protein);
      return true;
    });
    if (handled != null) return;
    await super.addNewTrackedDay(
      day,
      totalKcalGoal,
      totalCarbsGoal,
      totalFatGoal,
      totalProteinGoal,
    );
  }

  @override
  Future<bool> addNewTrackedDayIfAbsent(
    DateTime day,
    double totalKcalGoal,
    double totalCarbsGoal,
    double totalFatGoal,
    double totalProteinGoal,
  ) async =>
      await _create(
        day,
        (kcal, carbs, fat, protein) =>
            super.addNewTrackedDayIfAbsent(day, kcal, carbs, fat, protein),
      ) ??
      await super.addNewTrackedDayIfAbsent(
        day,
        totalKcalGoal,
        totalCarbsGoal,
        totalFatGoal,
        totalProteinGoal,
      );

  /// Creates [day] with [write] from its base goals, without any activity:
  /// upstream stores an activity first, then creates the day, then adds the
  /// bonus, so counting it here would count it twice. Returns what [write]
  /// did, or null when upstream's goals apply.
  Future<bool?> _create(
    DateTime day,
    Future<bool> Function(double kcal, double carbs, double fat, double protein)
    write,
  ) => _service.whenActive<bool>((targets) async {
    final key = targets.keyOf(day);
    if (await targets.isBeforeCutOver(key)) return null;
    final type = await targets.dayTypeOf(key);
    final base = await targets.baseFor(type);
    final created = await write(base.kcal, base.carbs, base.fat, base.protein);
    if (created) {
      await targets.saveSnapshot(
        key,
        TargetSnapshot.ofBase(base, type, TargetSnapshotReason.created),
      );
    }
    return created;
  });

  @override
  Future<void> updateDayCalorieGoal(DateTime day, double calorieGoal) async {
    if (await _applySettings(day) != null) return;
    await super.updateDayCalorieGoal(day, calorieGoal);
    await _service.forgetSnapshot(day);
  }

  @override
  Future<void> updateDayMacroGoals(
    DateTime day, {
    double? carbsGoal,
    double? fatGoal,
    double? proteinGoal,
  }) async {
    if (await _applySettings(day) != null) return;
    await super.updateDayMacroGoals(
      day,
      carbsGoal: carbsGoal,
      fatGoal: fatGoal,
      proteinGoal: proteinGoal,
    );
    await _service.forgetSnapshot(day);
  }

  /// The user changed a setting or their profile: writes every goal of [day]
  /// anew, activity included. Upstream asks for calories and macros in two
  /// calls, or for calories alone after a weight change; either way both are
  /// brought up to date.
  Future<bool?> _applySettings(DateTime day) =>
      _service.whenActive<bool>((targets) async {
        final key = targets.keyOf(day);
        if (await targets.isBeforeCutOver(key)) return null;
        // Like upstream, never creates the day.
        if (!await hasTrackedDay(day)) return false;
        await _writeGoals(
          targets,
          day,
          await targets.dayTypeOf(key),
          TargetSnapshotReason.settingsChange,
        );
        return true;
      });

  /// The user chose [type] for [day], which thereby gets their targets as they
  /// are now, whatever its goals were. No other day changes. A day without a
  /// row stays without one, and is created as [type] later.
  ///
  /// Returns false, having written nothing, when targets are off, the day is
  /// from before PhysiqueOS, or a profile switch overtook the call.
  Future<bool> applyDayType(
    DateTime day,
    TargetDayType type, {
    ProfileStamp? startedOn,
  }) async =>
      await _service.whenActive<bool>((targets) async {
        final key = targets.keyOf(day);
        if (await targets.isBeforeCutOver(key)) return false;
        final kept = await targets.upstreamDay(key) != null;
        await targets.markDay(key, type);
        if (await hasTrackedDay(day)) {
          await _writeGoals(
            targets,
            day,
            type,
            kept
                ? TargetSnapshotReason.userAppliedTarget
                : TargetSnapshotReason.userMarked,
          );
        }
        return true;
      }, startedOn: startedOn) ??
      false;

  /// Writes every goal of [day] anew. The total is set, not adjusted, so it
  /// does not matter what the day had before.
  Future<void> _writeGoals(
    ActiveTargets targets,
    DateTime day,
    TargetDayType type,
    TargetSnapshotReason reason,
  ) async {
    final key = targets.keyOf(day);
    final base = await targets.baseFor(type);
    final burned = await targets.burnedOn(key);
    await super.updateDayCalorieGoal(day, base.kcal + burned);
    await super.updateDayMacroGoals(
      day,
      carbsGoal: base.carbs + MacroCalc.getTotalCarbsGoal(burned),
      fatGoal: base.fat + MacroCalc.getTotalFatsGoal(burned),
      proteinGoal: base.protein + MacroCalc.getTotalProteinsGoal(burned),
    );
    await targets.saveSnapshot(key, TargetSnapshot.ofBase(base, type, reason));
  }

  // The activity bonus. It changes the day's goals but never its snapshot.

  @override
  Future<void> increaseDayCalorieGoal(DateTime day, double amount) =>
      _changeBonus(day, () => super.increaseDayCalorieGoal(day, amount));

  @override
  Future<void> reduceDayCalorieGoal(DateTime day, double amount) =>
      _changeBonus(day, () => super.reduceDayCalorieGoal(day, amount));

  @override
  Future<void> increaseDayMacroGoals(
    DateTime day, {
    double? carbsAmount,
    double? fatAmount,
    double? proteinAmount,
  }) => _changeBonus(
    day,
    () => super.increaseDayMacroGoals(
      day,
      carbsAmount: carbsAmount,
      fatAmount: fatAmount,
      proteinAmount: proteinAmount,
    ),
  );

  @override
  Future<void> reduceDayMacroGoals(
    DateTime day, {
    double? carbsAmount,
    double? fatAmount,
    double? proteinAmount,
  }) => _changeBonus(
    day,
    () => super.reduceDayMacroGoals(
      day,
      carbsAmount: carbsAmount,
      fatAmount: fatAmount,
      proteinAmount: proteinAmount,
    ),
  );

  Future<void> _changeBonus(
    DateTime day,
    Future<void> Function() change,
  ) async {
    final handled = await _service.whenActive<bool>((targets) async {
      await targets.captureUpstreamDay(targets.keyOf(day));
      await change();
      return true;
    });
    if (handled == null) await change();
  }
}
