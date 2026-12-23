// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:opennutritracker/core/domain/entity/tracked_day_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_activity_entity.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/physiqueos/features/steps/domain/daily_steps.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/personal_records.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';

/// Everything stored that a [ProgressReport] or a weekly recap is made from, by
/// day key where it belongs to a day.
class ProgressData {
  final Map<String, TrackedDayEntity> days;

  /// The day types that belong to the goals in [days].
  final Map<String, TargetDayType> dayTypes;
  final Map<String, double> weightKg;
  final List<WorkoutSession> workouts;
  final Map<String, DailySteps> steps;

  /// Every activity in the diary, also the ones a workout put there.
  final Map<String, List<UserActivityEntity>> activities;
  final Map<String, int> waterMl;

  /// The key of the day a workout counts for.
  final String Function(DateTime moment) dayOf;

  const ProgressData({
    required this.days,
    required this.dayTypes,
    required this.weightKg,
    required this.workouts,
    required this.steps,
    required this.activities,
    required this.waterMl,
    required this.dayOf,
  });
}

/// Averages over some logged days: what was eaten, and the goals those days
/// had, never today's.
class FoodAverages {
  /// How far from its goal a day may be to be on target.
  static const tolerance = 0.1;

  final int days;
  final int onTarget;
  final double kcal;
  final double kcalGoal;
  final ({double eaten, double goal})? protein;
  final ({double eaten, double goal})? carbs;
  final ({double eaten, double goal})? fat;

  const FoodAverages._({
    required this.days,
    required this.onTarget,
    required this.kcal,
    required this.kcalGoal,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  /// Null for no days.
  static FoodAverages? of(Iterable<TrackedDayEntity> days) {
    if (days.isEmpty) return null;
    ({double eaten, double goal})? macro(
      double? Function(TrackedDayEntity day) eaten,
      double? Function(TrackedDayEntity day) goal,
    ) {
      final known = [
        for (final day in days)
          if ((eaten(day), goal(day)) case (final eaten?, final goal?))
            (eaten: eaten, goal: goal),
      ];
      if (known.isEmpty) return null;
      return (
        eaten: known.map((day) => day.eaten).average,
        goal: known.map((day) => day.goal).average,
      );
    }

    return FoodAverages._(
      days: days.length,
      onTarget: days
          .where(
            (day) =>
                (day.caloriesTracked - day.calorieGoal).abs() <=
                day.calorieGoal * tolerance,
          )
          .length,
      kcal: days.map((day) => day.caloriesTracked).average,
      kcalGoal: days.map((day) => day.calorieGoal).average,
      protein: macro((day) => day.proteinTracked, (day) => day.proteinGoal),
      carbs: macro((day) => day.carbsTracked, (day) => day.carbsGoal),
      fat: macro((day) => day.fatTracked, (day) => day.fatGoal),
    );
  }
}

/// What the user did on the [length] days from [first] on.
class ProgressReport {
  final DateTime first;
  final int length;

  /// Over the days something was eaten on; null when there are none.
  final FoodAverages? food;

  /// The same by day type, where the user had different targets.
  final Map<TargetDayType, FoodAverages> foodByType;

  /// The first and last weight of the period; the same when weighed once.
  final ({double first, double last, int count})? weightKg;
  final List<WorkoutSession> workouts;

  /// How many personal records the workouts brought.
  final int records;

  /// Days with steps from any source.
  final List<DailySteps> steps;

  const ProgressReport._({
    required this.first,
    required this.length,
    required this.food,
    required this.foodByType,
    required this.weightKg,
    required this.workouts,
    required this.records,
    required this.steps,
  });

  factory ProgressReport.of(
    ProgressData data, {
    required DateTime first,
    required int length,
  }) {
    final keys = [
      for (var i = 0; i < length; i++)
        DayBoundaryCalc.dayKeyOf(
          DateTime(first.year, first.month, first.day + i),
          null,
        ),
    ];
    final inPeriod = keys.toSet();
    final eaten = {
      for (final key in keys)
        if (data.days[key] case final day? when day.hasConsumed) key: day,
    };
    final byType = <TargetDayType, List<TrackedDayEntity>>{};
    for (final MapEntry(:key, value: day) in eaten.entries) {
      if (data.dayTypes[key] case final type?) (byType[type] ??= []).add(day);
    }
    final weights = [for (final key in keys) ?data.weightKg[key]];
    final workouts = [
      for (final session in data.workouts)
        if (session.isFinished && inPeriod.contains(data.dayOf(session.start)))
          session,
    ];
    return ProgressReport._(
      first: first,
      length: length,
      food: FoodAverages.of(eaten.values),
      foodByType: byType.length < 2
          ? const {}
          : {
              for (final type in TargetDayType.values)
                if (byType[type] case final days?) type: FoodAverages.of(days)!,
            },
      weightKg: weights.isEmpty
          ? null
          : (first: weights.first, last: weights.last, count: weights.length),
      workouts: workouts,
      records: workouts
          .map((session) => newRecords(session, data.workouts).length)
          .sum,
      steps: [
        for (final key in keys)
          if (data.steps[key] case final day? when day.steps != null) day,
      ],
    );
  }

  DateTime get last =>
      DateTime(first.year, first.month, first.day + length - 1);

  bool get isEmpty =>
      food == null && weightKg == null && workouts.isEmpty && steps.isEmpty;

  double get workoutMinutes => workouts.map((session) => session.minutes).sum;

  double get volume => workouts.map((session) => session.volume).sum;

  /// Over the days that have any: a day without is not a day without walking.
  double? get averageSteps =>
      steps.isEmpty ? null : steps.map((day) => day.steps!).average;

  int get partialStepDays =>
      steps.where((day) => day.source == StepSource.sensor).length;
}
