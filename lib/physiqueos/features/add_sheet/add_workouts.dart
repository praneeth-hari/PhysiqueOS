// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/features/add_activity/presentation/add_activity_screen.dart';
import 'package:opennutritracker/physiqueos/core/presentation/inset_group.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/training_week_loader.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/start_workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

typedef _Workouts = ({WorkoutSession? running, Routine? due});

/// The Add sheet's workouts: what is running or planned for today, an empty
/// one, and upstream's list of other activities.
class AddWorkouts extends StatelessWidget {
  final DateTime day;

  /// Workouts start now, so not on another day.
  final bool canStart;
  final bool showsActivities;

  const AddWorkouts({
    super.key,
    required this.day,
    required this.canStart,
    required this.showsActivities,
  });

  Future<_Workouts> _load() async => canStart
      ? (
          running: (await locator<WorkoutRepository>().getSessions())
              .firstWhereOrNull((session) => !session.isFinished),
          due: (await loadTrainingWeek())?.dueToday?.routine,
        )
      : (running: null, due: null);

  void _start(BuildContext context, String name, [Routine? routine]) {
    final navigator = Navigator.of(context)..pop();
    WorkoutStarter().start(
      navigator.context,
      name: name,
      exercises: routine?.exercises ?? const [],
      routineId: routine?.id,
    );
  }

  @override
  Widget build(BuildContext context) => LoadOrRetry<_Workouts>(
    load: _load,
    builder: (context, workouts, _) {
      final l10n = physiqueStringsOf(context);
      final (:running, :due) = workouts;
      return InsetGroup(
        children: [
          if (running != null)
            InsetTile(
              id: 'add-workout-resume',
              icon: Icons.play_arrow_rounded,
              color: PhysiqueOSColors.training,
              title: l10n.gymResume,
              subtitle: running.name,
              onTap: () {
                final navigator = Navigator.of(context)..pop();
                WorkoutScreen.open(navigator.context, running);
              },
            )
          else if (canStart) ...[
            if (due != null)
              InsetTile(
                id: 'add-workout-today',
                icon: Icons.fitness_center_rounded,
                color: PhysiqueOSColors.training,
                title: due.name,
                value: l10n.todayStart,
                onTap: () => _start(context, due.name, due),
              ),
            InsetTile(
              id: 'add-workout-empty',
              icon: Icons.add_rounded,
              color: const Color(0xFF6A6D76),
              title: l10n.gymStartEmpty,
              onTap: () => _start(context, l10n.gymWorkout),
            ),
          ],
          if (showsActivities)
            InsetTile(
              id: 'add-item-activity',
              icon: Icons.directions_run_rounded,
              color: const Color(0xFF14808A),
              title: l10n.addActivity,
              subtitle: l10n.addActivityHelp,
              onTap: () => Navigator.of(context)
                ..pop()
                ..pushNamed(
                  NavigationOptions.addActivityRoute,
                  arguments: AddActivityScreenArguments(day: day),
                ),
            ),
        ],
      );
    },
  );
}
