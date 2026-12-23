// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/photos_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/training_week_loader.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_week.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout_plan.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_picker.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/plan_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/muscle_map_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/records_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/routine_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/session_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/start_workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/week_card.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

typedef _Gym = ({
  LiftUnit unit,
  List<Routine> routines,
  List<WorkoutSession> sessions,
  TrainingWeek? week,
});

/// The Gym tab: start a workout, the routines, and what was done.
class GymPage extends StatefulWidget {
  const GymPage({super.key});

  @override
  State<GymPage> createState() => _GymPageState();
}

class _GymPageState extends State<GymPage> {
  final _changes = Listenable.merge([
    locator<HiveDBProvider>(),
    locator<PhysiqueStore>().replaced,
  ]);
  final _starter = WorkoutStarter();

  Future<_Gym> _load() async {
    final workouts = locator<WorkoutRepository>();
    return (
      unit: LiftUnit.of(await locator<GetConfigUsecase>().getConfig()),
      routines: await workouts.getRoutines(),
      sessions: await workouts.getSessions(),
      week: await loadTrainingWeek(),
    );
  }

  Future<void> _start(Routine? routine) => _starter.start(
    context,
    name: routine?.name ?? physiqueStringsOf(context).gymWorkout,
    exercises: routine?.exercises ?? const [],
    routineId: routine?.id,
  );

  @override
  Widget build(BuildContext context) => LoadOrRetry<_Gym>(
    refreshOn: _changes,
    load: _load,
    builder: (context, gym, _) {
      final l10n = physiqueStringsOf(context);
      final running = gym.sessions.firstWhereOrNull((s) => !s.isFinished);
      final finished = [
        for (final session in gym.sessions)
          if (session.isFinished) session,
      ];
      final splits = [
        _header(context, l10n.gymSplits),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: Dimens.spacing16),
          child: WorkoutSplits(),
        ),
        _header(context, l10n.weekTitle),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Dimens.spacing16,
            Dimens.spacing8,
            Dimens.spacing16,
            0,
          ),
          child: WeekCard(
            week: gym.week,
            onStart: running == null ? _start : null,
          ),
        ),
      ];
      return ListView(
        // Room for the docked Add button.
        padding: const EdgeInsets.only(bottom: 88),
        children: [
          // A running workout comes first; else the splits do.
          if (running == null) ...splits,
          Padding(
            padding: const EdgeInsets.all(Dimens.spacing16),
            child: running == null
                ? Semantics(
                    identifier: 'gym-start-empty',
                    child: FilledButton.icon(
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(l10n.gymStartEmpty),
                      onPressed: () => _start(null),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '${running.name} · ${l10n.gymRunning(_time(context, running.start))}',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: Dimens.spacing8),
                      Semantics(
                        identifier: 'gym-resume',
                        child: FilledButton.icon(
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text(l10n.gymResume),
                          onPressed: () => WorkoutScreen.open(context, running),
                        ),
                      ),
                    ],
                  ),
          ),
          if (running != null) ...splits,
          _header(context, l10n.gymRoutines),
          if (gym.routines.isEmpty) _hint(l10n.gymRoutineHelp),
          for (final (index, routine) in gym.routines.indexed)
            Semantics(
              identifier: 'gym-routine-${index + 1}',
              child: ListTile(
                leading: const Icon(Icons.list_alt_rounded),
                title: Text(routine.name),
                subtitle: Text(
                  routine.exercises.map((e) => e.exercise.name).join(', '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => RoutineScreen.open(context, routine),
                trailing: running != null
                    ? null
                    : Semantics(
                        identifier: 'gym-routine-start-${index + 1}',
                        child: IconButton(
                          tooltip: l10n.gymRoutineStart,
                          icon: const Icon(Icons.play_arrow_rounded),
                          onPressed: () => _start(routine),
                        ),
                      ),
              ),
            ),
          Semantics(
            identifier: 'gym-routine-new',
            child: ListTile(
              leading: const Icon(Icons.add_rounded),
              title: Text(l10n.gymRoutineNew),
              onTap: () => RoutineScreen.open(context, null),
            ),
          ),
          Semantics(
            identifier: 'gym-plan-home',
            child: ListTile(
              leading: const Icon(Icons.home_rounded),
              title: Text(l10n.gymPlanNoEquipment),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => PlanScreen.open(context, WorkoutPlan.noEquipment),
            ),
          ),
          Semantics(
            identifier: 'gym-exercises',
            child: ListTile(
              leading: const Icon(Icons.menu_book_rounded),
              title: Text(l10n.gymExercises),
              subtitle: Text(l10n.gymExercisesHelp),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => ExercisePicker.openToBrowse(context),
            ),
          ),
          Semantics(
            identifier: 'gym-muscles',
            child: ListTile(
              leading: const Icon(Icons.accessibility_new_rounded),
              title: Text(l10n.muscles),
              subtitle: Text(l10n.musclesHelp),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => MuscleMapScreen.open(context),
            ),
          ),
          Semantics(
            identifier: 'gym-records',
            child: ListTile(
              leading: const Icon(Icons.emoji_events_rounded),
              title: Text(l10n.records),
              subtitle: Text(l10n.recordsHelp),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => RecordsScreen.open(context),
            ),
          ),
          Semantics(
            identifier: 'gym-photos',
            child: ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: Text(l10n.photos),
              subtitle: Text(l10n.photosHelp),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => PhotosScreen.open(context),
            ),
          ),
          _header(context, l10n.gymHistory),
          if (finished.isEmpty) _hint(l10n.gymHistoryEmpty),
          for (final (index, session) in finished.indexed)
            Semantics(
              identifier: 'gym-session-${index + 1}',
              child: ListTile(
                leading: const Icon(Icons.fitness_center_rounded),
                title: Text(session.name),
                subtitle: Text(
                  [
                    DateFormat.MMMEd(_locale(context)).format(session.start),
                    l10n.gymMinutes(session.minutes.round()),
                    l10n.gymSets(session.countingSets),
                    if (session.volume > 0)
                      gym.unit.formatTotal(context, session.volume),
                  ].join(' · '),
                ),
                onTap: () => SessionScreen.open(context, session.id),
              ),
            ),
        ],
      );
    },
  );

  static String _locale(BuildContext context) =>
      Localizations.localeOf(context).toLanguageTag();

  static String _time(BuildContext context, DateTime time) =>
      TimeOfDay.fromDateTime(time).format(context);

  static Widget _header(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.fromLTRB(
      Dimens.spacing16,
      Dimens.spacing16,
      Dimens.spacing16,
      0,
    ),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );

  static Widget _hint(String text) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: Dimens.spacing16,
      vertical: Dimens.spacing8,
    ),
    child: Text(text),
  );
}
