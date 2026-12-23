// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/recap/domain/weekly_recap.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/exercise_library.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_week.dart';

/// What an exercise trains: by the app, the library or the user's own answer.
/// Null for one nobody told.
Future<TrainedMuscles? Function(Exercise)> loadKnownMuscles() async {
  final library = await ExerciseLibraryLoader.library;
  final chosen = await locator<WorkoutRepository>().getMuscles();
  return (exercise) => library.musclesOf(exercise) ?? chosen[exercise.id];
}

/// The day the user is in; it may start later than midnight.
Future<DateTime> loadToday() async {
  final config = await locator<GetConfigUsecase>().getConfig();
  return DayBoundaryCalc.currentLogicalDayLabel(
    config.dayStartOffsetHours,
    config.dayStartOffsetMinutes,
  );
}

/// Every workout on the day it counts for, a running one included.
Future<List<DoneWorkout>> loadDoneWorkouts() async {
  final config = await locator<GetConfigUsecase>().getConfig();
  return [
    for (final session in await locator<WorkoutRepository>().getSessions())
      (
        day: DayBoundaryCalc.logicalDayOfMinutes(
          session.start,
          config.dayStartOffsetTotalMinutes,
        ),
        session: session,
      ),
  ];
}

/// This week by the user's plan. Null when they have none.
Future<TrainingWeek?> loadTrainingWeek() async {
  final workouts = locator<WorkoutRepository>();
  final plan = await workouts.getPlan();
  if (plan == null) return null;
  final today = await loadToday();
  return TrainingWeek.of(
    plan: plan,
    change: await workouts.getWeekChange(mondayOf(today)),
    routines: {
      for (final routine in await workouts.getRoutines()) routine.id: routine,
    },
    done: await loadDoneWorkouts(),
    today: today,
    musclesOf: await loadKnownMuscles(),
  );
}
