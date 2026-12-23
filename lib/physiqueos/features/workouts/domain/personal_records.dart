// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';

enum RecordKind {
  /// The heaviest set, in kg.
  weight,

  /// The best estimated one-repetition maximum, in kg.
  oneRepMax,

  /// The most repetitions in a set without added weight, or with the same
  /// weight where there are too many for [oneRepMax].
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

typedef NewRecord = ({
  Exercise exercise,
  RecordKind kind,
  double value,

  /// What it beat.
  double previous,

  /// For repetitions with a weight: which one.
  double? weightKg,
});

/// The best of some sets of one exercise.
class _Best {
  final ExerciseKind kind;
  final Map<RecordKind, double> values;

  /// The most repetitions with each weight, in hundredths of a kg.
  final Map<int, int> repsWith;

  _Best.of(this.kind, Iterable<WorkoutSet> sets)
    : values = bestOf(kind, sets),
      repsWith = {} {
    if (kind == ExerciseKind.timed) return;
    for (final set in sets) {
      final weight = ((set.weightKg ?? 0) * 100).round();
      if (!set.counts || weight == 0) continue;
      repsWith[weight] = math.max(repsWith[weight] ?? 0, set.count!);
    }
  }

  void add(_Best other) {
    other.values.forEach((kind, value) {
      values[kind] = math.max(values[kind] ?? 0, value);
    });
    other.repsWith.forEach((weight, reps) {
      repsWith[weight] = math.max(repsWith[weight] ?? 0, reps);
    });
  }

  /// What is better in this than in [before], which must not be empty.
  Iterable<NewRecord> beats(_Best before, Exercise exercise) sync* {
    for (final MapEntry(key: kind, :value) in values.entries) {
      if (before.values[kind] case final previous?
          when value > previous + 1e-9) {
        yield (
          exercise: exercise,
          kind: kind,
          value: value,
          previous: previous,
          weightKg: null,
        );
      }
    }
    // With the heaviest weight that has one, so a light set adds no second.
    final weights = repsWith.keys.sorted((a, b) => b.compareTo(a));
    for (final weight in weights) {
      final reps = repsWith[weight]!, previous = before.repsWith[weight];
      if (previous == null || reps <= _maxRepsForEstimate) continue;
      // As many with more weight was better already.
      final asHeavy = before.repsWith.entries
          .where((entry) => entry.key >= weight)
          .map((entry) => entry.value)
          .max;
      if (reps <= asHeavy) continue;
      yield (
        exercise: exercise,
        kind: RecordKind.repetitions,
        value: reps.toDouble(),
        previous: previous.toDouble(),
        weightKg: weight / 100,
      );
      return;
    }
  }
}

/// The exercises of [session], with everything done of each in it. One that was
/// added twice comes once.
Map<Exercise, _Best> _bestIn(WorkoutSession session) => {
  for (final exercise in {
    for (final done in session.exercises) done.exercise.id: done.exercise,
  }.values)
    exercise: _Best.of(
      exercise.kind,
      session.exercises
          .where((done) => done.exercise.id == exercise.id)
          .expand((done) => done.sets),
    ),
};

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
  return [
    for (final MapEntry(key: exercise, value: now) in _bestIn(session).entries)
      if (_Best.of(exercise.kind, setsOf(exercise.id, earlier))
          case final before when before.values.isNotEmpty)
        ...now.beats(before, exercise),
  ];
}

typedef RecordEvent = ({WorkoutSession session, NewRecord record});

/// Every record [sessions] brought, the newest first: for each session the
/// same as [newRecords]. Made from the workouts each time, so correcting or
/// deleting one corrects this too.
List<RecordEvent> recordTimeline(Iterable<WorkoutSession> sessions) {
  final events = <RecordEvent>[];
  final best = <String, _Best>{};
  final byStart = sessions
      .where((session) => session.isFinished)
      .groupListsBy((session) => session.start);
  for (final start in byStart.keys.sorted()) {
    final done = [
      for (final session in byStart[start]!) (session, _bestIn(session)),
    ];
    for (final (session, exercises) in done) {
      for (final MapEntry(key: exercise, value: now) in exercises.entries) {
        final before = best[exercise.id];
        if (before == null || before.values.isEmpty) continue;
        for (final record in now.beats(before, exercise)) {
          events.add((session: session, record: record));
        }
      }
    }
    for (final (_, exercises) in done) {
      exercises.forEach((exercise, now) {
        best.update(
          exercise.id,
          (before) => before..add(now),
          ifAbsent: () => now,
        );
      });
    }
  }
  return events.reversed.toList();
}

typedef ExercisePoint = ({DateTime time, double value, bool isRecord});

/// The best of [kind] in each session that has the exercise [id], oldest
/// first. The first one counts as no record.
List<ExercisePoint> progressionOf(
  String id,
  RecordKind kind,
  Iterable<WorkoutSession> sessions,
) {
  final points = <ExercisePoint>[];
  double? best;
  final finished = sessions
      .where((session) => session.isFinished)
      .sortedBy((session) => session.start);
  for (final session in finished) {
    final exercise = session.exercises
        .firstWhereOrNull((done) => done.exercise.id == id)
        ?.exercise;
    if (exercise == null) continue;
    final value = bestOf(exercise.kind, setsOf(id, [session]))[kind];
    if (value == null) continue;
    points.add((
      time: session.start,
      value: value,
      isRecord: best != null && value > best + 1e-9,
    ));
    best = math.max(best ?? 0, value);
  }
  return points;
}
