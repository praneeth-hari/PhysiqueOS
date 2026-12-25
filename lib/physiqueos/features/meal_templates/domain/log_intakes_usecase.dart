// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/usecase/add_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/add_tracked_day_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_kcal_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_macro_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_tracked_day_usecase.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/utils/physique_ids.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/meal_template.dart';

/// Logs several foods at once: all of them, or none (plan AD-11).
class LogIntakesUsecase {
  static final _log = Logger('LogIntakesUsecase');

  final AddIntakeUsecase _addIntake;
  final DeleteIntakeUsecase _deleteIntake;
  final GetIntakeUsecase _getIntake;
  final AddTrackedDayUsecase _addTrackedDay;
  final GetTrackedDayUsecase _getTrackedDay;
  final GetKcalGoalUsecase _getKcalGoal;
  final GetMacroGoalUsecase _getMacroGoal;
  final GetConfigUsecase _getConfig;

  const LogIntakesUsecase(
    this._addIntake,
    this._deleteIntake,
    this._getIntake,
    this._addTrackedDay,
    this._getTrackedDay,
    this._getKcalGoal,
    this._getMacroGoal,
    this._getConfig,
  );

  /// Logs [items] on the day [day] belongs to. Repeating a call with the same
  /// [operationId], after a double tap or a crash, adds only what is missing.
  /// Returns false, having written nothing, when the profile changed since
  /// [startedOn].
  ///
  /// With [replacing], that entry goes as they come.
  Future<bool> logItems(
    List<TemplateItem> items, {
    required DateTime day,
    required String operationId,
    ProfileStamp? startedOn,
    IntakeEntity? replacing,
  }) async =>
      await withTrackedDayLockOnProfile<bool>(() async {
        final config = await _getConfig.getConfig();
        final label = DateTime.parse(
          DayBoundaryCalc.dayKeyOf(day, config.dayStartOffsetTotalMinutes),
        );
        await _createDay(label);

        final written = <IntakeEntity>[];
        IntakeEntity? deleted;
        try {
          for (final (index, item) in items.indexed) {
            final intake = IntakeEntity(
              id: physiqueId('intake', '$operationId/$index'),
              unit: item.unit,
              amount: item.amount,
              type: item.type,
              meal: item.meal,
              dateTime: label,
            );
            if (await _getIntake.getIntakeById(intake.id) != null) continue;
            await _addIntake.addIntake(intake);
            written.add(intake);
          }
          if (replacing != null &&
              await _getIntake.getIntakeById(replacing.id) != null) {
            await _deleteIntake.deleteIntake(replacing);
            deleted = replacing;
          }
          await _updateTotals(label);
        } on Object catch (e, stack) {
          _log.warning('Taking a template back out', e, stack);
          await _undo(written, deleted, label);
          rethrow;
        }
        return true;
      }, startedOn: startedOn) ??
      false;

  /// Logs [intake], which was deleted, on [day] again as it was. False when
  /// the profile changed since [startedOn].
  Future<bool> putBack(
    IntakeEntity intake, {
    required DateTime day,
    ProfileStamp? startedOn,
  }) async =>
      await withTrackedDayLockOnProfile<bool>(() async {
        if (await _getIntake.getIntakeById(intake.id) != null) return true;
        final config = await _getConfig.getConfig();
        final label = DateTime.parse(
          DayBoundaryCalc.dayKeyOf(day, config.dayStartOffsetTotalMinutes),
        );
        await _createDay(label);
        await _addIntake.addIntake(intake);
        await _updateTotals(label);
        return true;
      }, startedOn: startedOn) ??
      false;

  /// Upstream's own steps for the first entry of a day.
  Future<void> _createDay(DateTime day) async {
    if (await _addTrackedDay.hasTrackedDay(day)) return;
    final kcal = await _getKcalGoal.getKcalGoal();
    await _addTrackedDay.addNewTrackedDayIfAbsent(
      day,
      kcal,
      await _getMacroGoal.getCarbsGoal(kcal),
      await _getMacroGoal.getFatsGoal(kcal),
      await _getMacroGoal.getProteinsGoal(kcal),
    );
  }

  /// The totals from everything logged on [day], as upstream's reconciler
  /// counts them.
  Future<void> _updateTotals(DateTime day) async {
    final config = await _getConfig.getConfig();
    var kcal = 0.0, carbs = 0.0, fat = 0.0, protein = 0.0;
    for (final read in [
      _getIntake.getBreakfastIntakeByDay,
      _getIntake.getLunchIntakeByDay,
      _getIntake.getDinnerIntakeByDay,
      _getIntake.getSnackIntakeByDay,
    ]) {
      final intakes = await read(
        day,
        dayStartOffsetHours: config.dayStartOffsetHours,
        dayStartOffsetMinutes: config.dayStartOffsetMinutes,
      );
      for (final intake in intakes) {
        kcal += _finite(intake.totalKcal);
        carbs += _finite(intake.totalCarbsGram);
        fat += _finite(intake.totalFatsGram);
        protein += _finite(intake.totalProteinsGram);
      }
    }
    await _addTrackedDay.reconcileDayTracked(day, kcal, carbs, fat, protein);
  }

  static double _finite(double value) => value.isFinite ? value : 0;

  Future<void> _undo(
    List<IntakeEntity> written,
    IntakeEntity? deleted,
    DateTime day,
  ) async {
    try {
      for (final intake in written) {
        await _deleteIntake.deleteIntake(intake);
      }
      if (deleted != null) await _addIntake.addIntake(deleted);
      if (await _getTrackedDay.getTrackedDay(day) != null) {
        await _updateTotals(day);
      }
    } on Object catch (e, stack) {
      // Upstream recounts the day at the next start.
      _log.severe('Could not take a template back out', e, stack);
    }
  }
}
