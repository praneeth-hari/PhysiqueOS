// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';

/// Where a muscle is by a rule of thumb about time. It measures nothing, and
/// every place that shows it says so. The least recovered comes first.
enum MuscleStatus {
  recentlyTrained,
  trainAgainSoon,
  potentiallyRecovered,
  insufficientData,
}

/// What one workout did for a muscle, or for several taken together.
class MuscleWork {
  final WorkoutSession session;
  final List<SessionExercise> exercises;

  /// Sets that count; half of one where the muscle only helps.
  final double sets;

  /// Weight times repetitions in kg, halved in the same way.
  final double volume;

  const MuscleWork({
    required this.session,
    required this.exercises,
    required this.sets,
    required this.volume,
  });

  DateTime get end => session.end ?? session.start;

  /// When the rule calls the muscle potentially recovered.
  DateTime get recoveredAt => end.add(
    sets >= MuscleHistory.hardSets
        ? MuscleHistory.recoveryAfterHard
        : MuscleHistory.recovery,
  );
}

/// The workouts that trained a muscle, newest first.
class MuscleHistory {
  static const recent = Duration(hours: 24);
  static const recovery = Duration(hours: 48);
  static const recoveryAfterHard = Duration(hours: 72);
  static const hardSets = 8;

  /// Less than one set is no training of the muscle.
  static const _leastSets = 1;

  final List<MuscleWork> work;

  const MuscleHistory(this.work);

  /// The workouts of [sessions] that trained one of [muscles]. A set counts
  /// once, by the one it trains most. [musclesOf] is null for an exercise
  /// whose muscles are not known; it is left out.
  factory MuscleHistory.of(
    Set<Muscle> muscles,
    Iterable<WorkoutSession> sessions,
    TrainedMuscles? Function(Exercise) musclesOf,
  ) {
    final work = <MuscleWork>[];
    for (final session in sessions) {
      if (!session.isFinished) continue;
      final exercises = <SessionExercise>[];
      var sets = 0.0, volume = 0.0;
      for (final done in session.exercises) {
        final trained = musclesOf(done.exercise);
        if (trained == null) continue;
        final share = muscles.map(trained.shareOf).max;
        final counting = done.sets.where((set) => set.counts).length;
        if (share == 0 || counting == 0) continue;
        exercises.add(done);
        sets += counting * share;
        volume += done.volume * share;
      }
      if (sets < _leastSets) continue;
      work.add(
        MuscleWork(
          session: session,
          exercises: exercises,
          sets: sets,
          volume: volume,
        ),
      );
    }
    return MuscleHistory(work.sorted((a, b) => b.end.compareTo(a.end)));
  }

  MuscleWork? get last => work.firstOrNull;

  /// When the rule calls it potentially recovered: after the workout that
  /// takes longest, so a light one does not cut a hard one short.
  DateTime? get recoveredAt => work.map((done) => done.recoveredAt).maxOrNull;

  MuscleStatus statusAt(DateTime now) {
    final last = this.last;
    if (last == null) return MuscleStatus.insufficientData;
    if (now.difference(last.end) < recent) return MuscleStatus.recentlyTrained;
    return now.isBefore(recoveredAt!)
        ? MuscleStatus.trainAgainSoon
        : MuscleStatus.potentiallyRecovered;
  }

  /// The work of the [weeks] before [now].
  List<MuscleWork> lastWeeks(int weeks, DateTime now) {
    final from = now.subtract(Duration(days: 7 * weeks));
    return [
      for (final done in work)
        if (done.end.isAfter(from)) done,
    ];
  }
}

/// The exercises done in [sessions] whose muscles are not known, by name.
List<Exercise> exercisesWithoutMuscles(
  Iterable<WorkoutSession> sessions,
  TrainedMuscles? Function(Exercise) musclesOf,
) => {
  for (final session in sessions)
    if (session.isFinished)
      for (final done in session.exercises)
        if (musclesOf(done.exercise) == null) done.exercise.id: done.exercise,
}.values.sortedBy((exercise) => exercise.name.toLowerCase());
