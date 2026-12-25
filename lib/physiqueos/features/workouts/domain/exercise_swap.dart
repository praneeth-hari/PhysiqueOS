// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';

/// What can stand in for [exercise], the closest first: it works a main muscle
/// the same, or is of the same group where the muscles are not known.
List<Exercise> relatedExercises(
  Exercise exercise,
  Iterable<Exercise> candidates, {
  required TrainedMuscles? Function(Exercise exercise) musclesOf,
}) {
  final wanted = musclesOf(exercise);
  int score(Exercise other) {
    final trained = musclesOf(other);
    final sameGroup = other.muscle == exercise.muscle;
    if (wanted == null || trained == null) return sameGroup ? 1 : 0;
    final main = wanted.main.intersection(trained.main).length;
    if (main == 0) return 0;
    final helping = wanted.helping.intersection(trained.helping).length;
    final extra = trained.main.difference(wanted.main).length;
    return 100 * main +
        10 * helping -
        5 * extra +
        (sameGroup ? 3 : 0) +
        (other.kind == exercise.kind ? 2 : 0);
  }

  final scored = [
    for (final other in candidates)
      if (other.id != exercise.id)
        if (score(other) case final points when points > 0)
          (exercise: other, points: points),
  ];
  // Stable, so equally close ones stay in the order given.
  mergeSort(scored, compare: (a, b) => b.points.compareTo(a.points));
  return [for (final entry in scored) entry.exercise];
}

/// [entry] with [to] in place of its exercise. What is done stays on the old
/// one; what is left to do goes to the new one, without the old weights.
List<SessionExercise> swapExercise(SessionExercise entry, Exercise to) {
  final done = [
    for (final set in entry.sets)
      if (set.isDone) set,
  ];
  final sameCount =
      (to.kind == ExerciseKind.timed) ==
      (entry.exercise.kind == ExerciseKind.timed);
  return [
    if (done.isNotEmpty) entry.withSets(done),
    SessionExercise(to, [
      for (final set in entry.sets)
        if (!set.isDone)
          WorkoutSet(
            count: sameCount ? set.count : null,
            isWarmUp: set.isWarmUp,
          ),
    ], goal: sameCount ? entry.goal : null),
  ];
}
