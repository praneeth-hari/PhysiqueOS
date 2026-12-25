// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/utils/id_generator.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/features/music/data/aeri_library_repository.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/aeri_player.dart';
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
    if (saved && context.mounted) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      final aeri = AeriPlayer.instance;
      WorkoutMusicPreset? promptPreset;
      if (aeri != null && !aeri.isPlaying) {
        final preset = aeri.presetForWorkout(routineId, name);
        if (preset != null) {
          if (preset.autoplay) {
            await aeri.playPreset(preset);
          } else {
            promptPreset = preset;
          }
        }
      }
      if (!context.mounted) return;
      final openFuture = WorkoutScreen.open(context, session);
      if (promptPreset != null && messenger != null) {
        final chosen = promptPreset;
        Future<void>.delayed(const Duration(milliseconds: 300), () {
          messenger.showSnackBar(
            SnackBar(
              content: Text('Workout playlist: ${chosen.label}'),
              action: SnackBarAction(
                label: 'Play',
                onPressed: () => aeri?.playPreset(chosen),
              ),
            ),
          );
        });
      }
      await openFuture;
    }
  }
}
