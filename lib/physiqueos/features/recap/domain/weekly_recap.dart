// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:opennutritracker/core/domain/entity/user_activity_entity.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/physiqueos/features/progress/domain/progress_report.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout_activity_linker.dart';

/// The week from Monday to Sunday [day] is in, by its Monday.
DateTime mondayOf(DateTime day) =>
    DateTime(day.year, day.month, day.day - (day.weekday - DateTime.monday));

/// One day of a [WeeklyRecap].
typedef RecapDay = ({
  /// Gym workouts and logged activities, and how long they took.
  int workouts,
  double workoutMinutes,

  /// Null when no food was logged.
  double? kcal,
  bool onKcalGoal,
});

/// One week, from what is stored. Never stored itself, so a week cannot have
/// two recaps, and a later correction in the diary shows here too.
///
/// What was not logged is null, not zero.
class WeeklyRecap {
  /// How much of the day's protein goal counts as reached.
  static const proteinReached = 0.9;

  final DateTime monday;
  final ProgressReport report;

  /// Monday to Sunday.
  final List<RecapDay> days;

  /// Always an estimate, even where a watch made it.
  final double? burnedKcal;

  /// Days that reached their protein goal, and days that had one and food.
  final ({int reached, int days})? protein;

  /// Over the days any was logged on.
  final double? averageWaterMl;

  const WeeklyRecap._({
    required this.monday,
    required this.report,
    required this.days,
    required this.burnedKcal,
    required this.protein,
    required this.averageWaterMl,
  });

  /// [estimateKcal] is for a workout that is not in the diary.
  static Future<WeeklyRecap> of(
    ProgressData data, {
    required DateTime monday,
    required Future<double> Function(WorkoutSession session) estimateKcal,
  }) async {
    final report = ProgressReport.of(data, first: monday, length: 7);
    final keys = [
      for (var i = 0; i < 7; i++)
        DayBoundaryCalc.dayKeyOf(
          DateTime(monday.year, monday.month, monday.day + i),
          null,
        ),
    ];

    // A workout can be in the diary twice more: as the activity it wrote, and
    // as a watch's record of it. It counts once, with the watch's calories
    // where there are any.
    final sessions = data.workouts.where((session) => session.isFinished);
    final sessionByActivityId = {
      for (final session in sessions)
        WorkoutActivityLinker.activityIdOf(session.id): session,
    };
    final written = <String, UserActivityEntity>{};
    final imported = <String, List<UserActivityEntity>>{};
    final others = <String, List<UserActivityEntity>>{};
    for (final MapEntry(:key, value: activities) in data.activities.entries) {
      for (final activity in activities) {
        if (sessionByActivityId[activity.id] case final session?) {
          written[session.id] = activity;
        } else if (sessions.firstWhereOrNull(
              (session) => _isRecordOf(activity, session),
            )
            case final session?) {
          (imported[session.id] ??= []).add(activity);
        } else {
          (others[key] ??= []).add(activity);
        }
      }
    }

    final burned = <double>[
      for (final session in report.workouts)
        if (imported[session.id] case final records?)
          records.map(_kcal).sum
        else if (written[session.id] case final activity?)
          _kcal(activity)
        else
          await estimateKcal(session),
      for (final key in keys) ...?others[key]?.map(_kcal),
    ];

    final days = [
      for (final key in keys)
        _day(
          sessions: report.workouts.where(
            (session) => data.dayOf(session.start) == key,
          ),
          activities: others[key] ?? const [],
          kcal: switch (data.days[key]) {
            final day? when day.hasConsumed => (
              eaten: day.caloriesTracked,
              goal: day.calorieGoal,
            ),
            _ => null,
          },
        ),
    ];
    final protein = [
      for (final key in keys)
        if (data.days[key] case final day? when day.hasConsumed)
          if ((day.proteinTracked, day.proteinGoal) case (
            final eaten?,
            final goal?,
          ) when goal > 0)
            eaten >= goal * proteinReached,
    ];
    final water = [
      for (final key in keys)
        if (data.waterMl[key] case final ml? when ml > 0) ml,
    ];
    return WeeklyRecap._(
      monday: monday,
      report: report,
      days: days,
      burnedKcal: burned.sum > 0 ? burned.sum : null,
      protein: protein.isEmpty
          ? null
          : (
              reached: protein.where((reached) => reached).length,
              days: protein.length,
            ),
      averageWaterMl: water.isEmpty ? null : water.average,
    );
  }

  static RecapDay _day({
    required Iterable<WorkoutSession> sessions,
    required List<UserActivityEntity> activities,
    required ({double eaten, double goal})? kcal,
  }) => (
    workouts: sessions.length + activities.length,
    workoutMinutes: [
      ...sessions.map((session) => session.minutes),
      ...activities.map((activity) => activity.duration),
    ].sum,
    kcal: kcal?.eaten,
    onKcalGoal:
        kcal != null &&
        (kcal.eaten - kcal.goal).abs() <= kcal.goal * FoodAverages.tolerance,
  );

  /// What the device reported, not the share of it that was added to the goal.
  static double _kcal(UserActivityEntity activity) =>
      activity.sourceReportedKcal ?? activity.effectiveBurnedKcal;

  static bool _isRecordOf(UserActivityEntity activity, WorkoutSession session) {
    if (activity.externalId == null) return false;
    final end = activity.date.add(
      Duration(seconds: (activity.duration * 60).round()),
    );
    return activity.date.isBefore(session.end!) && end.isAfter(session.start);
  }

  DateTime get sunday => report.last;

  int get workouts => days.map((day) => day.workouts).sum;

  double get workoutMinutes => days.map((day) => day.workoutMinutes).sum;

  int get activeDays => days.where((day) => day.workouts > 0).length;

  bool get isEmpty => report.isEmpty && workouts == 0 && averageWaterMl == null;
}
