// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:opennutritracker/physiqueos/features/recap/domain/weekly_recap.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_plan.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/week_planner.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';

enum WorkoutState { done, missed, skipped, planned }

/// A planned workout of the week and what became of it.
typedef WeekWorkout = ({DateTime day, Routine routine, WorkoutState state});

/// A workout that was done, and the day it counts for.
typedef DoneWorkout = ({DateTime day, WorkoutSession session});

/// The week the user is in, by their plan. Nothing here changes it: a
/// [suggestion] is only an offer.
class TrainingWeek {
  final DateTime monday;
  final DateTime today;

  /// By day.
  final List<WeekWorkout> workouts;

  /// Whether the user changed this week.
  final bool isChanged;

  /// Null unless a workout was missed.
  final WeekSuggestion? suggestion;

  const TrainingWeek._({
    required this.monday,
    required this.today,
    required this.workouts,
    required this.isChanged,
    required this.suggestion,
  });

  /// [done] are the finished workouts of at least this week and the one
  /// before.
  factory TrainingWeek.of({
    required TrainingPlan plan,
    required WeekChange? change,
    required Map<String, Routine> routines,
    required List<DoneWorkout> done,
    required DateTime today,
    required TrainedMuscles? Function(Exercise) musclesOf,
  }) {
    final monday = mondayOf(today);
    // A routine the user deleted is planned no more.
    List<PlannedWorkout> existing(List<PlannedWorkout> workouts) => [
      for (final workout in workouts)
        if (routines.containsKey(workout.routineId)) workout,
    ];
    final planned = existing(
      change?.workouts ?? plan.weekOf(monday),
    ).sortedBy((workout) => workout.day);
    final counting = [
      for (final workout in done)
        if (workout.session.isFinished && workout.session.countingSets > 0)
          workout,
    ];
    final finished = _finished(planned, routines, [
      for (final workout in counting)
        if (!workout.day.isBefore(monday)) workout,
    ]);
    final workouts = [
      for (final (index, workout) in planned.indexed)
        (
          day: workout.day,
          routine: routines[workout.routineId]!,
          state: finished.contains(index)
              ? WorkoutState.done
              : workout.day.isBefore(today)
              ? WorkoutState.missed
              : WorkoutState.planned,
        ),
      for (final workout in existing(change?.skipped ?? const []))
        (
          day: workout.day,
          routine: routines[workout.routineId]!,
          state: WorkoutState.skipped,
        ),
    ].sortedBy((workout) => workout.day);
    return TrainingWeek._(
      monday: monday,
      today: today,
      workouts: workouts,
      isChanged: change != null,
      suggestion: suggestWeek(
        workouts: workouts,
        today: today,
        plan: plan,
        done: counting,
        nextWeek: [
          for (final workout in existing(plan.weekOf(addDays(monday, 7))))
            (day: workout.day, routine: routines[workout.routineId]!),
        ],
        musclesOf: musclesOf,
      ),
    );
  }

  List<WeekWorkout> get missed => [
    for (final workout in workouts)
      if (workout.state == WorkoutState.missed) workout,
  ];

  /// What is still to do today.
  WeekWorkout? get dueToday => workouts.firstWhereOrNull(
    (workout) => workout.state == WorkoutState.planned && workout.day == today,
  );

  /// The indexes in [planned] of the workouts that were done. A workout counts
  /// on whatever day of the week it was done. On a planned day another workout
  /// counts too: the user did train.
  static Set<int> _finished(
    List<PlannedWorkout> planned,
    Map<String, Routine> routines,
    List<DoneWorkout> done,
  ) {
    final left = done.sortedBy((workout) => workout.day).toList();
    final finished = <int>{};
    bool isSame(PlannedWorkout planned, WorkoutSession session) =>
        session.routineId == null
        ? session.name == routines[planned.routineId]!.name
        : session.routineId == planned.routineId;
    for (final matches in <bool Function(PlannedWorkout, DoneWorkout)>[
      (planned, done) =>
          planned.day == done.day && isSame(planned, done.session),
      (planned, done) => isSame(planned, done.session),
      (planned, done) => planned.day == done.day,
    ]) {
      for (final (index, workout) in planned.indexed) {
        if (finished.contains(index)) continue;
        final match = left.indexWhere((done) => matches(workout, done));
        if (match < 0) continue;
        left.removeAt(match);
        finished.add(index);
      }
    }
    return finished;
  }

  /// The week with the missed workouts left out and all else as it is.
  WeekChange get withoutMissed => WeekChange(
    workouts: _where(
      (state) => state == WorkoutState.done || state == WorkoutState.planned,
    ),
    skipped: _where(
      (state) => state == WorkoutState.missed || state == WorkoutState.skipped,
    ),
  );

  /// The week as [suggestion] has it.
  WeekChange get asSuggested => WeekChange(
    workouts: [
      ..._where((state) => state == WorkoutState.done),
      for (final placed in suggestion!.workouts)
        (day: placed.day, routineId: placed.workout.routine.id),
    ],
    skipped: [
      ..._where((state) => state == WorkoutState.skipped),
      for (final workout in suggestion!.skipped)
        (day: workout.day, routineId: workout.routine.id),
    ],
  );

  List<PlannedWorkout> _where(bool Function(WorkoutState) test) => [
    for (final workout in workouts)
      if (test(workout.state))
        (day: workout.day, routineId: workout.routine.id),
  ];
}
