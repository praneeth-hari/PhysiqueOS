// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:opennutritracker/core/data/repository/tracked_day_repository.dart';
import 'package:opennutritracker/core/data/repository/user_activity_repository.dart';
import 'package:opennutritracker/core/data/repository/water_intake_repository.dart';
import 'package:opennutritracker/core/data/repository/weight_log_repository.dart';
import 'package:opennutritracker/core/domain/entity/tracked_day_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_activity_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/features/progress/domain/progress_report.dart';
import 'package:opennutritracker/physiqueos/features/steps/data/step_repository.dart';
import 'package:opennutritracker/physiqueos/features/targets/data/target_repository.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';

typedef Progress = ({ProgressReport report, ProgressReport before});

/// Makes [ProgressReport]s from what is stored; stores nothing itself.
class ProgressService {
  final TrackedDayRepository _trackedDays;
  final UserActivityRepository _activities;
  final WeightLogRepository _weights;
  final TargetRepository _targets;
  final WorkoutRepository _workouts;
  final StepRepository _steps;
  final GetConfigUsecase _getConfig;
  final WaterIntakeRepository _water;

  const ProgressService(
    this._trackedDays,
    this._activities,
    this._weights,
    this._targets,
    this._workouts,
    this._steps,
    this._getConfig,
    this._water,
  );

  /// The last [days] days, and as many before them. Today is not one of them:
  /// a day that is not over would pull every average down.
  Future<Progress> lastDays(int days) async {
    final data = await read();
    final today = await this.today();
    ProgressReport from(int daysAgo) => ProgressReport.of(
      data,
      first: DateTime(today.year, today.month, today.day - daysAgo),
      length: days,
    );
    return (report: from(days), before: from(2 * days));
  }

  /// The day the user is on, by their start of the day.
  Future<DateTime> today() async {
    final config = await _getConfig.getConfig();
    return DayBoundaryCalc.currentLogicalDayLabel(
      config.dayStartOffsetHours,
      config.dayStartOffsetMinutes,
    );
  }

  /// Everything stored, all of one profile.
  Future<ProgressData> read() async {
    final data = await withTrackedDayLockOnProfile(
      () async =>
          _read((await _getConfig.getConfig()).dayStartOffsetTotalMinutes),
    );
    if (data == null) throw StateError('The profile changed meanwhile');
    return data;
  }

  Future<ProgressData> _read(int dayStart) async {
    String keyOf(DateTime moment, {bool clockReading = false}) =>
        DayBoundaryCalc.dayKeyOf(moment, dayStart, clockReading: clockReading);

    final days = {
      for (final row in await _trackedDays.getAllTrackedDaysDBO())
        keyOf(row.day): TrackedDayEntity.fromTrackedDayDBO(row),
    };
    final activities = <String, List<UserActivityEntity>>{};
    for (final dbo in await _activities.getAllUserActivityDBO()) {
      final activity = UserActivityEntity.fromUserActivityDBO(dbo);
      final key = keyOf(
        activity.date,
        clockReading: activity.externalId != null,
      );
      (activities[key] ??= []).add(activity);
    }
    final waterMl = <String, int>{};
    for (final entry in await _water.getAllEntries()) {
      final key = keyOf(entry.dateTime);
      waterMl[key] = (waterMl[key] ?? 0) + entry.amountMl;
    }
    return ProgressData(
      days: days,
      dayTypes: await _dayTypes(days, activities),
      weightKg: {
        for (final entry in await _weights.getAllEntries())
          keyOf(
            entry.filedDay ??
                DateTime(entry.date.year, entry.date.month, entry.date.day),
          ): entry.weightKg,
      },
      workouts: await _workouts.getSessions(),
      steps: await _steps.getAll(),
      activities: activities,
      waterMl: waterMl,
      dayOf: keyOf,
    );
  }

  /// From the snapshots, so changing the targets later changes no report. A
  /// snapshot that does not explain the goal its day has now says nothing: a
  /// CSV import replaces the row and leaves the snapshot.
  Future<Map<String, TargetDayType>> _dayTypes(
    Map<String, TrackedDayEntity> days,
    Map<String, List<UserActivityEntity>> activities,
  ) async {
    double burned(String key) => (activities[key] ?? const [])
        .map((activity) => activity.burnedKcal)
        .sum;
    return {
      for (final MapEntry(:key, value: snapshot)
          in (await _targets.getSnapshots()).entries)
        if (days[key] case final day?)
          if (snapshot.baseKnown &&
              (day.calorieGoal - burned(key) - snapshot.kcal).abs() < 1)
            key: ?snapshot.dayType,
    };
  }
}
