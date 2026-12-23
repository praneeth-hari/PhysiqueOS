// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/utils/id_generator.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_screen.dart';

/// Starts workouts from a page that offers several ways to: a second tap
/// while one is being stored does nothing.
class WorkoutStarter {
  bool _starting = false;

  Future<void> start(
    BuildContext context, {
    required String name,
    List<SessionExercise> exercises = const [],
    String? routineId,
  }) async {
    if (_starting) return;
    _starting = true;
    final session = WorkoutSession(
      id: IdGenerator.getUniqueID(),
      name: name,
      start: DateTime.now(),
      exercises: exercises,
      routineId: routineId,
    );
    final stamp = ProfileStamp.now();
    final saved = await saveOrTell(
      context,
      () => locator<WorkoutRepository>().saveSession(session, startedOn: stamp),
    );
    _starting = false;
    if (saved && context.mounted) await WorkoutScreen.open(context, session);
  }
}
