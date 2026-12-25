// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/store/json_records.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_plan.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';

/// The active profile's workouts, routines and own exercises.
class WorkoutRepository {
  static const backupFileName = 'physiqueos/workouts.json';

  final JsonRecords<WorkoutSession> _sessions;
  final JsonRecords<Routine> _routines;
  final JsonRecords<Exercise> _exercises;
  final JsonRecords<TrainedMuscles> _muscles;
  final JsonRecords<TrainingPlan> _plan;
  final JsonRecords<WeekChange> _weeks;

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
      ),
      _muscles = JsonRecords(
        store,
        prefix: 'exerciseMuscles',
        fromJson: (_, json) => TrainedMuscles.fromJson(json),
        toJson: (muscles) => muscles.toJson(),
      ),
      _plan = JsonRecords(
        store,
        prefix: 'trainingPlan',
        fromJson: (_, json) => TrainingPlan.fromJson(json),
        toJson: (plan) => plan.toJson(),
      ),
      _weeks = JsonRecords(
        store,
        prefix: 'trainingWeek',
        fromJson: (_, json) => WeekChange.fromJson(json),
        toJson: (change) => change.toJson(),
      );

  RecordsBackupContributor get backup => RecordsBackupContributor(
    backupFileName,
    [_sessions, _routines, _exercises, _muscles, _plan, _weeks],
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

  /// Changes an exercise of the user's own, also in the routines and workouts
  /// that hold it.
  Future<void> changeExercise(
    Exercise exercise, {
    ProfileStamp? startedOn,
  }) async {
    List<SessionExercise>? changed(List<SessionExercise> exercises) =>
        exercises.any((entry) => entry.exercise.id == exercise.id)
        ? [
            for (final entry in exercises)
              entry.exercise.id == exercise.id
                  ? SessionExercise(exercise, entry.sets, goal: entry.goal)
                  : entry,
          ]
        : null;
    await saveExercise(exercise, startedOn: startedOn);
    for (final routine in await getRoutines()) {
      if (changed(routine.exercises) case final exercises?) {
        await saveRoutine(
          Routine(id: routine.id, name: routine.name, exercises: exercises),
          startedOn: startedOn,
        );
      }
    }
    for (final session in await getSessions()) {
      if (changed(session.exercises) case final exercises?) {
        await saveSession(
          session.copyWith(exercises: exercises),
          startedOn: startedOn,
        );
      }
    }
  }

  /// Routines and workouts keep their copy of it.
  Future<void> deleteExercise(String id, {ProfileStamp? startedOn}) =>
      _exercises.delete(id, startedOn: startedOn).orThrow;

  /// The muscles the user chose, by the exercise's id.
  Future<Map<String, TrainedMuscles>> getMuscles() => _muscles.getAll();

  Future<void> saveMuscles(
    String exerciseId,
    TrainedMuscles muscles, {
    ProfileStamp? startedOn,
  }) => _muscles.put(exerciseId, muscles, startedOn: startedOn).orThrow;

  /// The active profile's one plan for the week.
  static const _planId = 'plan';

  Future<TrainingPlan?> getPlan() => _plan.get(_planId);

  /// The week from [monday] on starts afresh with the plan.
  Future<void> savePlan(
    TrainingPlan plan, {
    required DateTime monday,
    ProfileStamp? startedOn,
  }) async {
    await _plan.put(_planId, plan, startedOn: startedOn).orThrow;
    await deleteWeekChange(monday, startedOn: startedOn);
  }

  Future<void> deletePlan({ProfileStamp? startedOn}) =>
      _plan.delete(_planId, startedOn: startedOn).orThrow;

  Future<WeekChange?> getWeekChange(DateTime monday) =>
      _weeks.get(dayKey(monday));

  Future<void> saveWeekChange(
    DateTime monday,
    WeekChange change, {
    ProfileStamp? startedOn,
  }) => _weeks.put(dayKey(monday), change, startedOn: startedOn).orThrow;

  Future<void> deleteWeekChange(DateTime monday, {ProfileStamp? startedOn}) =>
      _weeks.delete(dayKey(monday), startedOn: startedOn).orThrow;
}
