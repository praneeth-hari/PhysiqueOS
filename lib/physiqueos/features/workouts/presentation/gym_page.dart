// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/core/presentation/inset_group.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/music_player.dart';
import 'package:opennutritracker/physiqueos/features/music/presentation/music_screen.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/photos_screen.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/presentation/plan_import_screen.dart';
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
  TrainedMuscles? Function(Exercise) musclesOf,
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
      musclesOf: await loadKnownMuscles(),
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
          padding: EdgeInsets.fromLTRB(
            Dimens.spacing16,
            Dimens.spacing8,
            Dimens.spacing16,
            0,
          ),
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
            musclesOf: gym.musclesOf,
            onStart: running == null ? _start : null,
          ),
        ),
      ];
      return ListView(
        padding: const EdgeInsets.only(bottom: Dimens.spacing32),
        children: [
          // A running workout comes first; else the splits do.
          if (running == null) ...splits,
          Padding(
            padding: const EdgeInsets.all(Dimens.spacing16),
            child: running == null
                ? Semantics(
                    identifier: 'gym-start-empty',
                    child: OutlinedButton.icon(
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
                          style: FilledButton.styleFrom(
                            backgroundColor: PhysiqueOSColors.training,
                            foregroundColor: const Color(0xFF1B0C02),
                          ),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text(l10n.gymResume),
                          onPressed: () => WorkoutScreen.open(context, running),
                        ),
                      ),
                    ],
                  ),
          ),
          if (running != null) ...splits,
          InsetGroup(
            title: l10n.gymRoutines,
            children: [
              if (gym.routines.isEmpty) _hint(l10n.gymRoutineHelp),
              for (final (index, routine) in gym.routines.indexed)
                InsetTile(
                  id: 'gym-routine-${index + 1}',
                  icon: Icons.fitness_center_rounded,
                  color: PhysiqueOSColors.training,
                  title: routine.name,
                  subtitle: routine.exercises
                      .map((e) => e.exercise.name)
                      .join(', '),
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
              InsetTile(
                id: 'gym-routine-new',
                icon: Icons.add_rounded,
                color: const Color(0xFF6E7781),
                title: l10n.gymRoutineNew,
                onTap: () => RoutineScreen.open(context, null),
              ),
            ],
          ),
          InsetGroup(
            title: l10n.gymTools,
            children: [
              if (MusicPlayer.instance case final player?)
                InsetTile(
                  id: 'gym-music',
                  icon: Icons.music_note_rounded,
                  color: PhysiqueOSColors.music,
                  title: l10n.music,
                  subtitle: l10n.musicHelp,
                  onTap: () => MusicScreen.open(context, player),
                ),
              InsetTile(
                id: 'gym-import-plan',
                icon: Icons.picture_as_pdf_rounded,
                color: const Color(0xFFE5484D),
                title: l10n.planImport,
                subtitle: l10n.planImportHelp,
                onTap: () => PlanImportScreen.open(context),
              ),
              InsetTile(
                id: 'gym-plan-home',
                icon: Icons.home_rounded,
                color: const Color(0xFF5A9E0C),
                title: l10n.gymPlanNoEquipment,
                onTap: () => PlanScreen.open(context, WorkoutPlan.noEquipment),
              ),
              InsetTile(
                id: 'gym-exercises',
                icon: Icons.menu_book_rounded,
                color: const Color(0xFF1F7AE0),
                title: l10n.gymExercises,
                subtitle: l10n.gymExercisesHelp,
                onTap: () => ExercisePicker.openToBrowse(context),
              ),
              InsetTile(
                id: 'gym-muscles',
                icon: Icons.accessibility_new_rounded,
                color: const Color(0xFFFF4F6E),
                title: l10n.muscles,
                subtitle: l10n.musclesHelp,
                onTap: () => MuscleMapScreen.open(context),
              ),
              InsetTile(
                id: 'gym-records',
                icon: Icons.emoji_events_rounded,
                color: const Color(0xFFFFC81E),
                title: l10n.records,
                subtitle: l10n.recordsHelp,
                onTap: () => RecordsScreen.open(context),
              ),
              InsetTile(
                id: 'gym-photos',
                icon: Icons.photo_library_rounded,
                color: const Color(0xFF14A3A8),
                title: l10n.photos,
                subtitle: l10n.photosHelp,
                onTap: () => PhotosScreen.open(context),
              ),
            ],
          ),
          InsetGroup(
            title: l10n.gymHistory,
            children: [
              if (finished.isEmpty) _hint(l10n.gymHistoryEmpty),
              for (final (index, session) in finished.indexed)
                InsetTile(
                  id: 'gym-session-${index + 1}',
                  icon: Icons.check_rounded,
                  color: PhysiqueOSColors.training,
                  title: session.name,
                  subtitle: [
                    DateFormat.MMMEd(_locale(context)).format(session.start),
                    l10n.gymMinutes(session.minutes.round()),
                    l10n.gymSets(session.countingSets),
                    if (session.volume > 0)
                      gym.unit.formatTotal(context, session.volume),
                  ].join(', '),
                  onTap: () => SessionScreen.open(context, session.id),
                ),
            ],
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
    padding: const EdgeInsets.all(Dimens.spacing16),
    child: Text(text),
  );
}
