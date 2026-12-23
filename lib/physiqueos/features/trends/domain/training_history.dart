// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:opennutritracker/physiqueos/features/recap/domain/weekly_recap.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_plan.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_week.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';

typedef BestSet = ({Exercise exercise, WorkoutSet set});

/// The training of the last [weeks] weeks, the running one included.
class TrainingHistory {
  static const _bestSets = 4;

  final DateTime today;
  final int weeks;

  /// The counting sets of each day of the period that has any.
  final Map<DateTime, int> setsByDay;
  final int workouts;

  /// The first day the period can say something about.
  final DateTime since;

  /// Weeks with a workout, one after the other, up to now. A running week
  /// without one yet does not end them.
  final int weeksInARow;
  final int longestWeeksInARow;

  /// The heaviest set of the exercises done most often in the period.
  final List<BestSet> bestSets;

  const TrainingHistory._({
    required this.today,
    required this.weeks,
    required this.setsByDay,
    required this.workouts,
    required this.since,
    required this.weeksInARow,
    required this.longestWeeksInARow,
    required this.bestSets,
  });

  factory TrainingHistory.of({
    required Iterable<DoneWorkout> done,
    required DateTime today,
    required int weeks,
  }) {
    final counting = [
      for (final workout in done)
        if (workout.session.isFinished &&
            workout.session.countingSets > 0 &&
            !workout.day.isAfter(today))
          workout,
    ];
    final first = addDays(mondayOf(today), -7 * (weeks - 1));
    final inPeriod = [
      for (final workout in counting)
        if (!workout.day.isBefore(first)) workout,
    ];
    final setsByDay = <DateTime, int>{};
    for (final (:day, :session) in inPeriod) {
      setsByDay[day] = (setsByDay[day] ?? 0) + session.countingSets;
    }
    final firstEver = counting.map((workout) => workout.day).minOrNull;
    final (:current, :longest) = _weeksInARow({
      for (final workout in counting) mondayOf(workout.day),
    }, mondayOf(today));
    return TrainingHistory._(
      today: today,
      weeks: weeks,
      setsByDay: setsByDay,
      workouts: inPeriod.length,
      since: firstEver != null && firstEver.isAfter(first) ? firstEver : first,
      weeksInARow: current,
      longestWeeksInARow: longest,
      bestSets: _best(inPeriod),
    );
  }

  DateTime get firstMonday => addDays(mondayOf(today), -7 * (weeks - 1));

  /// How many sets there were on [day] next to the fullest day: 0 for none, 1
  /// to 3 else.
  int levelOf(DateTime day) {
    final sets = setsByDay[day] ?? 0;
    return sets == 0 ? 0 : (sets / setsByDay.values.max * 3).ceil();
  }

  static ({int current, int longest}) _weeksInARow(
    Set<DateTime> trained,
    DateTime thisWeek,
  ) {
    int before(DateTime monday) {
      var weeks = 0;
      while (trained.contains(addDays(monday, -7 * (weeks + 1)))) {
        weeks++;
      }
      return weeks;
    }

    return (
      current: before(thisWeek) + (trained.contains(thisWeek) ? 1 : 0),
      longest: trained.map((monday) => before(monday) + 1).maxOrNull ?? 0,
    );
  }

  static List<BestSet> _best(List<DoneWorkout> workouts) {
    final times = <String, int>{};
    final best = <String, BestSet>{};
    for (final (day: _, :session) in workouts) {
      final here = <String>{};
      for (final SessionExercise(:exercise, :sets) in session.exercises) {
        if (exercise.kind == ExerciseKind.timed) continue;
        for (final set in sets.where((set) => set.counts)) {
          here.add(exercise.id);
          final before = best[exercise.id]?.set;
          if (before == null || _isBetter(set, before)) {
            best[exercise.id] = (exercise: exercise, set: set);
          }
        }
      }
      for (final id in here) {
        times[id] = (times[id] ?? 0) + 1;
      }
    }
    final ids = best.keys.sorted((a, b) {
      final byTimes = times[b]!.compareTo(times[a]!);
      if (byTimes != 0) return byTimes;
      final byWeight = (best[b]!.set.weightKg ?? 0).compareTo(
        best[a]!.set.weightKg ?? 0,
      );
      return byWeight != 0
          ? byWeight
          : best[a]!.exercise.name.compareTo(best[b]!.exercise.name);
    });
    return [for (final id in ids.take(_bestSets)) best[id]!];
  }

  static bool _isBetter(WorkoutSet set, WorkoutSet than) {
    final byWeight = (set.weightKg ?? 0).compareTo(than.weightKg ?? 0);
    return byWeight == 0 ? set.count! > than.count! : byWeight > 0;
  }
}

/// How far someone is on the way to the weight they want.
class WeightJourney {
  final double currentKg;
  final double goalKg;

  /// Where the way began: the logged weight farthest from the goal, on the
  /// side the user is on now.
  final double startKg;

  const WeightJourney._(this.currentKg, this.goalKg, this.startKg);

  /// [weightsKg] oldest first. Null without a goal or a weight.
  static WeightJourney? of(List<double> weightsKg, double? goalKg) {
    if (weightsKg.isEmpty || goalKg == null) return null;
    final current = weightsKg.last;
    return WeightJourney._(
      current,
      goalKg,
      weightsKg.reduce(current < goalKg ? math.min : math.max),
    );
  }

  double get doneKg => (currentKg - startKg).abs();
  double get leftKg => (goalKg - currentKg).abs();
  bool get isGain => goalKg > currentKg;

  /// As upstream's Profile has it.
  bool get isReached => leftKg < 0.1;
  bool get hasMoved => doneKg >= 0.1;

  double get share => isReached ? 1 : doneKg / (doneKg + leftKg);
}
