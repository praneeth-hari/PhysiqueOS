// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:math' as math;

import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle_recovery.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_plan.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_week.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';

/// A workout and the day suggested for it.
typedef PlacedWorkout = ({DateTime day, WeekWorkout workout});

/// The rest of a week after a missed workout. Only ever an offer.
class WeekSuggestion {
  /// By day. Without what was already done.
  final List<PlacedWorkout> workouts;
  final List<WeekWorkout> skipped;

  /// Whether every muscle of [skipped] is trained by another workout of the
  /// week.
  final bool coversSkipped;

  const WeekSuggestion({
    required this.workouts,
    required this.skipped,
    required this.coversSkipped,
  });

  bool get movesAny =>
      workouts.any((placed) => placed.day != placed.workout.day);
}

/// Sets by the muscle they train most. Helping muscles are left out: nearly
/// every workout has them.
typedef _Load = Map<Muscle, int>;

/// Fits the missed and the remaining workouts into the days that are left.
/// Null when none was missed.
///
/// It looks at every way to do so, keeps those the rules allow and takes the
/// one that keeps the most workouts and moves the fewest:
/// - one workout a day, with its own sets: a missed one is never added on top;
/// - no more training days in a row than the plan has;
/// - 48 hours between two workouts for a muscle, 72 after 8 or more sets, as
///   on the muscle map, also towards the next week.
///
/// The rules apply to what moves. What stays on its day is the user's own
/// plan.
WeekSuggestion? suggestWeek({
  required List<WeekWorkout> workouts,
  required DateTime today,
  required TrainingPlan plan,
  required List<DoneWorkout> done,
  required List<({DateTime day, Routine routine})> nextWeek,
  required TrainedMuscles? Function(Exercise) musclesOf,
}) {
  final open = [
    for (final workout in workouts)
      if (workout.state == WorkoutState.missed ||
          workout.state == WorkoutState.planned)
        workout,
  ];
  if (!open.any((workout) => workout.state == WorkoutState.missed)) return null;

  _Load loadOf(List<SessionExercise> exercises, {bool onlyDone = false}) =>
      _loadOf(exercises, musclesOf, onlyDone: onlyDone);
  final loads = [for (final workout in open) loadOf(workout.routine.exercises)];
  // By the days since today, so yesterday is -1.
  final past = [
    for (final workout in done)
      (
        day: daysBetween(today, workout.day),
        load: loadOf(workout.session.exercises, onlyDone: true),
      ),
  ];
  final next = [
    for (final workout in nextWeek)
      (
        day: daysBetween(today, workout.day),
        load: loadOf(workout.routine.exercises),
      ),
  ];
  final otherDays = {
    for (final other in past) other.day,
    for (final other in next) other.day,
  };
  final daysLeft = DateTime.sunday - today.weekday + 1;
  final home = [for (final w in open) daysBetween(today, w.day)];
  final longestRun = plan.longestRun;

  bool isAllowed(Map<int, int> placed) {
    final days = {...otherDays, ...placed.keys};
    for (final MapEntry(key: day, value: index) in placed.entries) {
      final moved = home[index] != day;
      for (final other in placed.entries) {
        if (other.key <= day) continue;
        if (!moved && home[other.value] == other.key) continue;
        if (_isTooSoon(loads[index], loads[other.value], other.key - day)) {
          return false;
        }
      }
      if (!moved) continue;
      if (past.any((o) => _isTooSoon(o.load, loads[index], day - o.day)) ||
          next.any((o) => _isTooSoon(loads[index], o.load, o.day - day))) {
        return false;
      }
      var run = 1;
      for (var d = day - 1; days.contains(d); d--) {
        run++;
      }
      for (var d = day + 1; days.contains(d); d++) {
        run++;
      }
      if (run > longestRun) return false;
    }
    return true;
  }

  // A muscle that helps is trained too.
  Set<Muscle> trainedBy(List<SessionExercise> exercises) => {
    for (final exercise in exercises)
      if (musclesOf(exercise.exercise) case final muscles?) ...{
        ...muscles.main,
        ...muscles.helping,
      },
    ...loadOf(exercises).keys,
  };
  final trained = [
    for (final workout in open) trainedBy(workout.routine.exercises),
  ];
  final doneThisWeek = {
    for (final workout in done)
      if (daysBetween(today, workout.day) >= 1 - today.weekday)
        ...trainedBy(workout.session.onlyDone.exercises),
  };
  Set<Muscle> uncovered(Map<int, int> placed) {
    final kept = placed.values.toSet();
    return {
      for (final (index, load) in loads.indexed)
        if (!kept.contains(index)) ...load.keys,
    }..removeAll({
      ...doneThisWeek,
      for (final index in kept) ...trained[index],
    });
  }

  /// The lower the better, the first number first.
  List<int> costOf(Map<int, int> placed) {
    final kept = placed.values.toSet();
    final order = [
      for (final day in placed.keys.toList()..sort()) placed[day]!,
    ];
    var swapped = 0;
    for (var i = 0; i < order.length; i++) {
      swapped += order.skip(i + 1).where((later) => later < order[i]).length;
    }
    return [
      open.length - kept.length,
      [
        for (final (index, workout) in open.indexed)
          if (workout.state == WorkoutState.planned && !kept.contains(index))
            index,
      ].length,
      uncovered(placed).length,
      placed.entries.where((e) => home[e.value] != e.key).length,
      placed.keys
          .where((d) => !plan.weekdays.contains(addDays(today, d).weekday))
          .length,
      swapped,
      placed.keys.fold(0, math.max),
      placed.keys.fold(0, (sum, day) => sum + day),
    ];
  }

  var best = {
    for (final (index, workout) in open.indexed)
      if (workout.state == WorkoutState.planned) home[index]: index,
  };
  var bestCost = costOf(best);
  final placed = <int, int>{};
  void place(int day) {
    if (day == daysLeft) {
      if (placed.isEmpty || !isAllowed(placed)) return;
      final cost = costOf(placed);
      if (_isLower(cost, bestCost)) {
        best = {...placed};
        bestCost = cost;
      }
      return;
    }
    place(day + 1);
    // One workout a day, also today.
    if (otherDays.contains(day)) return;
    for (var index = 0; index < open.length; index++) {
      if (placed.containsValue(index)) continue;
      placed[day] = index;
      place(day + 1);
      placed.remove(day);
    }
  }

  place(0);
  final kept = best.values.toSet();
  return WeekSuggestion(
    workouts: [
      for (final day in best.keys.toList()..sort())
        (day: addDays(today, day), workout: open[best[day]!]),
    ],
    skipped: [
      for (final (index, workout) in open.indexed)
        if (!kept.contains(index)) workout,
    ],
    coversSkipped: uncovered(best).isEmpty,
  );
}

bool _isLower(List<int> a, List<int> b) {
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return a[i] < b[i];
  }
  return false;
}

/// Whether [later] comes too soon after [earlier] for a muscle of both.
bool _isTooSoon(_Load earlier, _Load later, int days) => earlier.entries.any(
  (muscle) =>
      later.containsKey(muscle.key) &&
      days <
          (muscle.value >= MuscleHistory.hardSets
                  ? MuscleHistory.recoveryAfterHard
                  : MuscleHistory.recovery)
              .inDays,
);

_Load _loadOf(
  List<SessionExercise> exercises,
  TrainedMuscles? Function(Exercise) musclesOf, {
  required bool onlyDone,
}) {
  final load = <Muscle, int>{};
  for (final exercise in exercises) {
    final sets = exercise.sets
        .where((set) => onlyDone ? set.counts : !set.isWarmUp)
        .length;
    if (sets == 0) continue;
    // Of an exercise of the user's own only the group may be known.
    final muscles =
        musclesOf(exercise.exercise)?.main ??
        {
          for (final muscle in Muscle.values)
            if (muscle.group == exercise.exercise.muscle) muscle,
        };
    for (final muscle in muscles) {
      load[muscle] = (load[muscle] ?? 0) + sets;
    }
  }
  return load;
}
