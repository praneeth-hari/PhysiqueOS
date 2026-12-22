// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/id_generator.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_picker.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/plans_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/routine_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/session_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

typedef _Gym = ({
  LiftUnit unit,
  List<Routine> routines,
  List<WorkoutSession> sessions,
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
  bool _starting = false;

  Future<_Gym> _load() async {
    final workouts = locator<WorkoutRepository>();
    return (
      unit: LiftUnit.of(await locator<GetConfigUsecase>().getConfig()),
      routines: await workouts.getRoutines(),
      sessions: await workouts.getSessions(),
    );
  }

  Future<void> _start(Routine? routine) async {
    if (_starting) return;
    _starting = true;
    final session = WorkoutSession(
      id: IdGenerator.getUniqueID(),
      name: routine?.name ?? physiqueStringsOf(context).gymWorkout,
      start: DateTime.now(),
      exercises: routine?.exercises ?? const [],
    );
    final stamp = ProfileStamp.now();
    final saved = await saveOrTell(
      context,
      () => locator<WorkoutRepository>().saveSession(session, startedOn: stamp),
    );
    _starting = false;
    if (saved && mounted) await WorkoutScreen.open(context, session);
  }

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
      return ListView(
        // Room for the docked Add button.
        padding: const EdgeInsets.only(bottom: 88),
        children: [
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
            identifier: 'gym-plans',
            child: ListTile(
              leading: const Icon(Icons.auto_awesome_motion_rounded),
              title: Text(l10n.gymPlans),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => PlansScreen.open(context),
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
