// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_look.dart';
import 'package:opennutritracker/physiqueos/core/presentation/dialogs.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/youtube_station.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/exercise_library.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/training_week_loader.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/warm_up.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/finish_workout_sheet.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/live_workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/record_widgets.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/routine_card.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/session_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

typedef _Loaded = ({
  LiftUnit unit,
  Map<String, List<WorkoutSet>> last,
  TrainedMuscles? Function(Exercise) musclesOf,
});

/// Records a running workout. Every change is stored at once, so nothing is
/// lost when the app is closed.
class WorkoutScreen extends StatefulWidget {
  final WorkoutSession session;

  const WorkoutScreen({super.key, required this.session});

  static Future<void> open(BuildContext context, WorkoutSession session) =>
      Navigator.of(context).push(
        TrainingRoute<void>(builder: (_) => WorkoutScreen(session: session)),
      );

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  final _stamp = ProfileStamp.now();
  late WorkoutSession _session = widget.session;

  Future<_Loaded> _load() async {
    final earlier = [
      for (final session in await locator<WorkoutRepository>().getSessions())
        if (session.isFinished && session.start.isBefore(_session.start))
          session,
    ];
    // For the bar and its plates.
    await ExerciseLibraryLoader.library;
    return (
      musclesOf: await loadKnownMuscles(),
      unit: LiftUnit.of(await locator<GetConfigUsecase>().getConfig()),
      last: {
        // Newest first, so the oldest is written first and the newest stays.
        for (final session in earlier.reversed)
          for (final exercise in session.exercises)
            exercise.exercise.id: exercise.sets,
      },
    );
  }

  Future<bool> _save(List<SessionExercise> exercises) {
    _session = _session.copyWith(exercises: exercises);
    return saveOrTell(
      context,
      () =>
          locator<WorkoutRepository>().saveSession(_session, startedOn: _stamp),
    );
  }

  Future<void> _finish() async {
    final done = _session.onlyDone;
    if (done.exercises.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(physiqueStringsOf(context).gymNothingDone)),
        );
      return;
    }
    final finished = await FinishWorkoutSheet.show(
      context,
      done,
      startedOn: _stamp,
    );
    if (!finished || !mounted) return;
    await NewRecordsDialog.showFor(context, _session.id);
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      TrainingRoute<void>(builder: (_) => SessionScreen(id: _session.id)),
    );
  }

  Future<void> _discard() async {
    final sure = await confirmDelete(
      context,
      physiqueStringsOf(context).gymDiscardAsk,
    );
    if (!sure || !mounted) return;
    final deleted = await saveOrTell(
      context,
      () => locator<WorkoutRepository>().deleteSession(
        _session.id,
        startedOn: _stamp,
      ),
    );
    if (deleted && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Scaffold(
      appBar: AppBar(
        title: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: Column(
            children: [
              RunningClock(since: _session.start),
              Text(
                _session.name,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (YouTubeStation.instance case final station?)
            ListenableBuilder(
              listenable: station,
              builder: (context, _) => Semantics(
                identifier: 'workout-youtube',
                toggled: station.isInWorkout,
                child: IconButton(
                  tooltip: l10n.youtube,
                  isSelected: station.isInWorkout,
                  icon: const Icon(Icons.smart_display_outlined),
                  selectedIcon: const Icon(Icons.smart_display_rounded),
                  onPressed: () {
                    station
                      ..load()
                      ..isInWorkout = !station.isInWorkout;
                  },
                ),
              ),
            ),
          Semantics(
            identifier: 'workout-discard',
            child: IconButton(
              tooltip: l10n.gymDiscard,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: _discard,
            ),
          ),
          Semantics(
            identifier: 'workout-finish',
            child: TextButton(onPressed: _finish, child: Text(l10n.gymFinish)),
          ),
        ],
      ),
      body: SafeArea(
        child: LoadOrRetry<_Loaded>(
          load: _load,
          builder: (context, loaded, _) => LiveWorkout(
            start: _session.start,
            initial: _session.exercises,
            unit: loaded.unit,
            last: loaded.last,
            onChanged: _save,
            onFinish: _finish,
            header: (exercises) => exercises.isEmpty
                ? null
                : RoutineCard(
                    sessionId: _session.id,
                    isWarmUp: true,
                    moves: warmUpFor(mainMuscles(exercises, loaded.musclesOf)),
                  ),
          ),
        ),
      ),
    );
  }
}
