// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/store/json_records.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';

/// The active profile's workouts, routines and own exercises.
class WorkoutRepository {
  static const backupFileName = 'physiqueos/workouts.json';

  final JsonRecords<WorkoutSession> _sessions;
  final JsonRecords<Routine> _routines;
  final JsonRecords<Exercise> _exercises;

  WorkoutRepository(PhysiqueStore store)
    : _sessions = JsonRecords(
        store,
        prefix: 'workout',
        fromJson: WorkoutSession.fromJson,
        toJson: (session) => session.toJson(),
      ),
      _routines = JsonRecords(
        store,
        prefix: 'routine',
        fromJson: Routine.fromJson,
        toJson: (routine) => routine.toJson(),
      ),
      _exercises = JsonRecords(
        store,
        prefix: 'exercise',
        fromJson: Exercise.fromJson,
        toJson: (exercise) => exercise.toJson(),
      );

  RecordsBackupContributor get backup => RecordsBackupContributor(
    backupFileName,
    [_sessions, _routines, _exercises],
  );

  /// Newest first, a running one included.
  Future<List<WorkoutSession>> getSessions() async => (await _sessions.getAll())
      .values
      .sorted((a, b) => b.start.compareTo(a.start));

  Future<WorkoutSession?> getSession(String id) => _sessions.get(id);

  Future<void> saveSession(WorkoutSession session, {ProfileStamp? startedOn}) =>
      _sessions.put(session.id, session, startedOn: startedOn).orThrow;

  Future<void> deleteSession(String id, {ProfileStamp? startedOn}) =>
      _sessions.delete(id, startedOn: startedOn).orThrow;

  /// By name.
  Future<List<Routine>> getRoutines() async => (await _routines.getAll()).values
      .sortedBy((routine) => routine.name.toLowerCase());

  Future<void> saveRoutine(Routine routine, {ProfileStamp? startedOn}) =>
      _routines.put(routine.id, routine, startedOn: startedOn).orThrow;

  Future<void> deleteRoutine(String id, {ProfileStamp? startedOn}) =>
      _routines.delete(id, startedOn: startedOn).orThrow;

  /// The built-in exercises and the user's own, by name.
  Future<List<Exercise>> getExercises() async => [
    ...builtInExercises,
    ...(await _exercises.getAll()).values,
  ].sortedBy((exercise) => exercise.name.toLowerCase());

  Future<void> saveExercise(Exercise exercise, {ProfileStamp? startedOn}) =>
      _exercises.put(exercise.id, exercise, startedOn: startedOn).orThrow;
}
