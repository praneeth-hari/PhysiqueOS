// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:math' as math;

import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/physiqueos/features/recap/domain/weekly_recap.dart';

/// A routine on a day.
typedef PlannedWorkout = ({DateTime day, String routineId});

/// The days the user trains on, and what they do in turn: three days and two
/// routines make A B A, and then B A B.
class TrainingPlan {
  /// 1 is Monday, as in [DateTime.weekday].
  final Set<int> weekdays;
  final List<String> routineIds;

  /// The plan starts on this day; nothing before it was missed.
  final DateTime since;

  const TrainingPlan({
    required this.weekdays,
    required this.routineIds,
    required this.since,
  });

  factory TrainingPlan.fromJson(Map<String, dynamic> json) => TrainingPlan(
    weekdays: {
      for (final day in json['weekdays'] as List<dynamic>)
        if (day is int && day >= DateTime.monday && day <= DateTime.sunday) day,
    },
    routineIds: (json['routines'] as List<dynamic>).cast(),
    since: DateTime.parse(json['since'] as String),
  );

  Map<String, dynamic> toJson() => {
    'weekdays': weekdays.toList()..sort(),
    'routines': routineIds,
    'since': dayKey(since),
  };

  /// What the plan has for the week from [monday] on.
  List<PlannedWorkout> weekOf(DateTime monday) {
    if (routineIds.isEmpty) return const [];
    final week = daysBetween(mondayOf(since), monday) ~/ 7;
    if (week < 0) return const [];
    final days = weekdays.toList()..sort();
    return [
      for (final (index, weekday) in days.indexed)
        if (addDays(monday, weekday - DateTime.monday) case final day
            when !day.isBefore(since))
          (
            day: day,
            routineId:
                routineIds[(week * days.length + index) % routineIds.length],
          ),
    ];
  }

  /// The most training days in a row, from week to week.
  int get longestRun {
    var longest = 0;
    var run = 0;
    for (var day = 0; day < 14; day++) {
      run = weekdays.contains(day % 7 + 1) ? run + 1 : 0;
      longest = math.max(longest, run);
    }
    return longest;
  }
}

/// A week the user accepted in place of the plan's.
class WeekChange {
  final List<PlannedWorkout> workouts;

  /// Workouts the user agreed to leave out.
  final List<PlannedWorkout> skipped;

  const WeekChange({required this.workouts, required this.skipped});

  factory WeekChange.fromJson(Map<String, dynamic> json) {
    List<PlannedWorkout> read(String key) => [
      for (final row in json[key] as List<dynamic>)
        if (row case {
          'day': final String day,
          'routine': final String routineId,
        })
          (day: DateTime.parse(day), routineId: routineId),
    ];
    return WeekChange(workouts: read('workouts'), skipped: read('skipped'));
  }

  Map<String, dynamic> toJson() => {
    'workouts': [for (final workout in workouts) _row(workout)],
    'skipped': [for (final workout in skipped) _row(workout)],
  };

  static Map<String, dynamic> _row(PlannedWorkout workout) => {
    'day': dayKey(workout.day),
    'routine': workout.routineId,
  };
}

/// "2026-10-14"
String dayKey(DateTime day) =>
    DayBoundaryCalc.dayKeyOf(DateTime(day.year, day.month, day.day), 0);

/// Calendar days, whatever the clocks do in between.
DateTime addDays(DateTime day, int days) =>
    DateTime(day.year, day.month, day.day + days);

int daysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
