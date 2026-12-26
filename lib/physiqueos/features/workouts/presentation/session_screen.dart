// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/core/domain/entity/user_activity_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/id_generator.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_look.dart';
import 'package:opennutritracker/physiqueos/core/presentation/dialogs.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/core/refresh_logged_days.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_service.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/apply_day_type.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/training_week_loader.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/warm_up.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/personal_records.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout_activity_linker.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/edit_session_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_history_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/record_widgets.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/routine_card.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

typedef _Loaded = ({
  WorkoutSession session,
  List<NewRecord> records,
  LiftUnit unit,
  List<RoutineMove> stretches,

  /// The same workout imported from a health app, if there is one.
  UserActivityEntity? twin,

  /// Today, when it could get training targets for this workout.
  DateTime? suggestTrainingFor,
});

/// A finished workout.
class SessionScreen extends StatefulWidget {
  final String id;

  const SessionScreen({super.key, required this.id});

  static Future<void> open(BuildContext context, String id) => Navigator.of(
    context,
  ).push(TrainingRoute<void>(builder: (_) => SessionScreen(id: id)));

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  final _stamp = ProfileStamp.now();
  bool _busy = false;

  Future<_Loaded> _load() async {
    final sessions = await locator<WorkoutRepository>().getSessions();
    final session = sessions.firstWhere((session) => session.id == widget.id);
    final config = await locator<GetConfigUsecase>().getConfig();
    final today = await locator<TargetService>().today();
    final isToday =
        today != null &&
        DayBoundaryCalc.dayKeyOf(
              session.start,
              config.dayStartOffsetTotalMinutes,
            ) ==
            DayBoundaryCalc.dayKeyOf(today.day, null);
    return (
      session: session,
      records: newRecords(session, sessions),
      unit: LiftUnit.of(config),
      stretches: stretchesFor(
        mainMuscles(session.exercises, await loadKnownMuscles()),
      ),
      twin: await locator<WorkoutActivityLinker>().importedTwin(session),
      suggestTrainingFor:
          isToday &&
              today.types.contains(TargetDayType.training) &&
              today.type != null &&
              today.type != TargetDayType.training
          ? today.day
          : null,
    );
  }

  Future<void> _run(
    Future<void> Function() action,
    Future<void> Function() reload,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    await action();
    if (!mounted) return;
    setState(() => _busy = false);
    await reload();
  }

  Future<void> _resolve(_Loaded data, KeepActivity keep) async {
    await saveOrTell(context, () async {
      await locator<WorkoutActivityLinker>().resolveTwin(
        data.session,
        data.twin!,
        keep,
        startedOn: _stamp,
      );
    });
    refreshLoggedDays();
  }

  Future<void> _delete(WorkoutSession session) async {
    final l10n = physiqueStringsOf(context);
    var both = session.link == ActivityLink.linked;
    final sure = await confirmDelete(
      context,
      l10n.gymDeleteAsk,
      extra: !both
          ? null
          : StatefulBuilder(
              builder: (context, setState) => Semantics(
                identifier: 'session-delete-activity',
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.gymDeleteActivity),
                  value: both,
                  onChanged: (on) => setState(() => both = on),
                ),
              ),
            ),
    );
    if (!sure || !mounted) return;
    final deleted = await saveOrTell(
      context,
      () => both
          ? locator<WorkoutActivityLinker>().deleteBoth(
              widget.id,
              startedOn: _stamp,
            )
          : locator<WorkoutRepository>().deleteSession(
              widget.id,
              startedOn: _stamp,
            ),
    );
    if (deleted && both) refreshLoggedDays();
    if (deleted && mounted) Navigator.pop(context);
  }

  Future<void> _saveRoutine(WorkoutSession session) async {
    final l10n = physiqueStringsOf(context);
    final messenger = ScaffoldMessenger.of(context);
    final name = await askForText(
      context,
      title: l10n.gymRoutineName,
      initial: session.name,
    );
    if (name == null || !mounted) return;
    final saved = await saveOrTell(
      context,
      () => locator<WorkoutRepository>().saveRoutine(
        Routine(
          id: IdGenerator.getUniqueID(),
          name: name,
          exercises: [
            for (final exercise in session.exercises)
              exercise.withSets([
                for (final set in exercise.sets) set.copyWith(isDone: false),
              ]),
          ],
        ),
        startedOn: _stamp,
      ),
    );
    if (saved) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.gymRoutineSaved)));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: LoadOrRetry<_Loaded>(
      load: _load,
      builder: (context, data, reload) {
        final l10n = physiqueStringsOf(context);
        final session = data.session;
        return Scaffold(
          appBar: AppBar(
            title: Text(session.name),
            actions: [
              Semantics(
                identifier: 'session-edit',
                child: IconButton(
                  tooltip: l10n.gymEdit,
                  icon: const Icon(Icons.edit_rounded),
                  onPressed: () async {
                    await EditSessionScreen.open(context, session);
                    await reload();
                  },
                ),
              ),
              Semantics(
                identifier: 'session-save-routine',
                child: IconButton(
                  tooltip: l10n.gymSaveRoutine,
                  icon: const Icon(Icons.playlist_add_rounded),
                  onPressed: () => _saveRoutine(session),
                ),
              ),
              Semantics(
                identifier: 'session-delete',
                child: IconButton(
                  tooltip: l10n.gymDelete,
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () => _delete(session),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(Dimens.spacing16),
              children: [
                Text(
                  DateFormat.yMMMEd(
                    Localizations.localeOf(context).toLanguageTag(),
                  ).add_jm().format(session.start),
                ),
                const SizedBox(height: Dimens.spacing12),
                Wrap(
                  spacing: Dimens.spacing24,
                  runSpacing: Dimens.spacing12,
                  children: [
                    _stat(
                      context,
                      l10n.gymDurationLabel,
                      l10n.gymMinutes(session.minutes.round()),
                    ),
                    _stat(
                      context,
                      l10n.gymSetsLabel,
                      '${session.countingSets}',
                    ),
                    if (session.volume > 0)
                      _stat(
                        context,
                        l10n.gymVolume,
                        data.unit.formatTotal(context, session.volume),
                      ),
                  ],
                ),
                const SizedBox(height: Dimens.spacing12),
                Text(switch (session.link) {
                  ActivityLink.linked => l10n.gymLinked,
                  ActivityLink.pending => l10n.gymPending,
                  ActivityLink.unlinkedByUser => l10n.gymUnlinked,
                  ActivityLink.none => l10n.gymNotLinked,
                }, style: Theme.of(context).textTheme.bodySmall),
                if (data.stretches.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: Dimens.spacing16),
                    child: RoutineCard(
                      sessionId: session.id,
                      isWarmUp: false,
                      moves: data.stretches,
                    ),
                  ),
                if (data.twin case final twin?)
                  _card([
                    Text(
                      l10n.gymTwinTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      l10n.gymTwinHelp(
                        twin.physicalActivityEntity.getName(context),
                      ),
                    ),
                    _button(
                      'session-twin-keep-workout',
                      l10n.gymTwinKeepWorkout,
                      () => _run(
                        () => _resolve(data, KeepActivity.workout),
                        reload,
                      ),
                    ),
                    _button(
                      'session-twin-keep-imported',
                      l10n.gymTwinKeepImported,
                      () => _run(
                        () => _resolve(data, KeepActivity.imported),
                        reload,
                      ),
                    ),
                  ]),
                if (data.suggestTrainingFor case final today?)
                  _card([
                    Text(l10n.gymTraining),
                    _button(
                      'session-use-training',
                      l10n.gymTrainingUse,
                      () => _run(
                        () => applyDayType(
                          context,
                          today,
                          TargetDayType.training,
                          startedOn: _stamp,
                        ),
                        reload,
                      ),
                    ),
                  ]),
                if (data.records.isNotEmpty)
                  _card([
                    Text(
                      l10n.gymRecords,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    for (final record in data.records)
                      RecordTile(record: record, unit: data.unit),
                  ]),
                const SizedBox(height: Dimens.spacing12),
                for (final (index, done) in session.exercises.indexed)
                  Semantics(
                    identifier: 'session-exercise-${index + 1}',
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(done.exercise.name),
                      subtitle: Text(
                        [
                          for (final set in done.sets)
                            if (set.isWarmUp)
                              '${l10n.gymWarmUp} ${describeSet(context, data.unit, done.exercise.kind, set)}'
                            else
                              describeSet(
                                context,
                                data.unit,
                                done.exercise.kind,
                                set,
                              ),
                        ].join(', '),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () =>
                          ExerciseHistoryScreen.open(context, done.exercise),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );

  Widget _card(List<Widget> children) => Padding(
    padding: const EdgeInsets.only(top: Dimens.spacing16),
    child: AppCard(
      padding: const EdgeInsets.all(Dimens.spacing16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );

  Widget _button(String id, String label, VoidCallback onPressed) => Padding(
    padding: const EdgeInsets.only(top: Dimens.spacing8),
    child: Semantics(
      identifier: id,
      child: OutlinedButton(
        onPressed: _busy ? null : onPressed,
        child: Text(label),
      ),
    ),
  );

  static Widget _stat(BuildContext context, String label, String value) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.bodySmall),
        Text(value, style: text.titleLarge),
      ],
    );
  }
}
