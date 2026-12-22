// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';

enum RecordKind {
  /// The heaviest set, in kg.
  weight,

  /// The best estimated one-repetition maximum, in kg.
  oneRepMax,

  /// The most repetitions in a set without added weight.
  repetitions,

  /// The longest set, in seconds.
  time,
}

/// Above this many repetitions the formula says little about strength.
const _maxRepsForEstimate = 12;

/// Epley's formula: weight × (1 + repetitions / 30). A single repetition is
/// its own maximum.
double? estimatedOneRepMax(WorkoutSet set) {
  final weight = set.weightKg, reps = set.count;
  if (weight == null || weight <= 0 || reps == null || reps < 1) return null;
  if (reps > _maxRepsForEstimate) return null;
  return reps == 1 ? weight : weight * (1 + reps / 30);
}

/// The best of each kind in [sets] of an exercise of [kind].
Map<RecordKind, double> bestOf(ExerciseKind kind, Iterable<WorkoutSet> sets) {
  final best = <RecordKind, double>{};
  void offer(RecordKind record, double? value) {
    if (value != null && value > (best[record] ?? 0)) best[record] = value;
  }

  for (final set in sets) {
    if (!set.counts) continue;
    if (kind == ExerciseKind.timed) {
      offer(RecordKind.time, set.count!.toDouble());
      continue;
    }
    offer(RecordKind.weight, set.weightKg);
    offer(RecordKind.oneRepMax, estimatedOneRepMax(set));
    if (kind == ExerciseKind.bodyweight && (set.weightKg ?? 0) == 0) {
      offer(RecordKind.repetitions, set.count!.toDouble());
    }
  }
  return best;
}

/// Every counting set of the exercise [id] in [sessions].
Iterable<WorkoutSet> setsOf(String id, Iterable<WorkoutSession> sessions) =>
    sessions
        .where((session) => session.isFinished)
        .expand((session) => session.exercises)
        .where((exercise) => exercise.exercise.id == id)
        .expand((exercise) => exercise.sets);

typedef NewRecord = ({Exercise exercise, RecordKind kind, double value});

/// What [session] did better than every finished session that started before
/// it. An exercise done for the first time has nothing to beat.
List<NewRecord> newRecords(
  WorkoutSession session,
  Iterable<WorkoutSession> all,
) {
  final earlier = [
    for (final other in all)
      if (other.id != session.id && other.start.isBefore(session.start)) other,
  ];
  final exercises = {
    for (final done in session.exercises) done.exercise.id: done.exercise,
  };
  return [
    for (final exercise in exercises.values)
      if (bestOf(exercise.kind, setsOf(exercise.id, earlier)) case final before
          when before.isNotEmpty)
        for (final MapEntry(key: kind, :value) in bestOf(
          exercise.kind,
          session.exercises
              .where((done) => done.exercise.id == exercise.id)
              .expand((done) => done.sets),
        ).entries)
          if (before[kind] case final previous? when value > previous + 1e-9)
            (exercise: exercise, kind: kind, value: value),
  ];
}
