// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_look.dart';
import 'package:opennutritracker/physiqueos/core/presentation/dialogs.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/features/recap/domain/weekly_recap.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/training_week_loader.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_plan.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout_plan.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/plan_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/week_widgets.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

typedef _Loaded = ({TrainingPlan? plan, List<Routine> routines});

/// Picks the training days and what is trained on them.
class PlanWeekScreen extends StatelessWidget {
  const PlanWeekScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(
    context,
  ).push(TrainingRoute<void>(builder: (_) => const PlanWeekScreen()));

  static Future<_Loaded> _load() async {
    final workouts = locator<WorkoutRepository>();
    return (
      plan: await workouts.getPlan(),
      routines: await workouts.getRoutines(),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(physiqueStringsOf(context).weekPlan)),
    body: SafeArea(
      child: LoadOrRetry(
        load: _load,
        builder: (context, data, _) =>
            _Form(plan: data.plan, routines: data.routines),
      ),
    ),
  );
}

class _Form extends StatefulWidget {
  final TrainingPlan? plan;
  final List<Routine> routines;

  const _Form({required this.plan, required this.routines});

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  final _stamp = ProfileStamp.now();
  late final Map<String, String> _names = {
    for (final routine in widget.routines) routine.id: routine.name,
  };

  /// The ready-made plan, or null for the user's own routines.
  WorkoutPlan? _split;
  late final Set<int> _weekdays;

  /// The user's own choice, in order.
  late final List<String> _own;
  bool _busy = false;

  static List<String> _idsOf(WorkoutPlan split) => [
    for (final day in split.workouts) day.routineId,
  ];

  @override
  void initState() {
    super.initState();
    final plan = widget.plan;
    if (plan == null) {
      _split = WorkoutPlan.fullBody;
      _weekdays = {...WorkoutPlan.fullBody.weekdays};
      _own = [];
      return;
    }
    _weekdays = {...plan.weekdays};
    final ids = plan.routineIds.join('|');
    for (final split in WorkoutPlan.values) {
      if (_idsOf(split).join('|') == ids) _split = split;
    }
    _own = [
      if (_split == null)
        for (final id in plan.routineIds)
          if (_names.containsKey(id)) id,
    ];
  }

  List<String> get _routineIds => switch (_split) {
    final split? => _idsOf(split),
    null => _own,
  };

  /// What the form says, to compare.
  String get _choice =>
      [...(_weekdays.toList()..sort()), ..._routineIds].join('|');
  late final String _before = _choice;

  bool get _canSave => !_busy && _weekdays.isNotEmpty && _routineIds.isNotEmpty;

  /// A routine made from a plan may have been renamed.
  String _nameOf(PhysiqueStrings l10n, String id) =>
      _names[id] ??
      PlanDay.values.firstWhere((day) => day.routineId == id).label(l10n);

  Future<void> _finish(Future<void> Function() write) async {
    setState(() => _busy = true);
    final done = await saveOrTell(context, write);
    if (!mounted) return;
    setState(() => _busy = false);
    if (done) Navigator.pop(context);
  }

  Future<void> _save() {
    final l10n = physiqueStringsOf(context);
    return _finish(() async {
      final today = await loadToday();
      if (_split case final split?) {
        await addPlanRoutines(l10n, split, startedOn: _stamp);
      }
      await locator<WorkoutRepository>().savePlan(
        TrainingPlan(
          weekdays: _weekdays,
          routineIds: _routineIds,
          since: today,
        ),
        monday: mondayOf(today),
        startedOn: _stamp,
      );
    });
  }

  Future<void> _stop() async {
    final sure = await confirmDelete(
      context,
      physiqueStringsOf(context).weekStopAsk,
    );
    if (!sure || !mounted) return;
    await _finish(
      () => locator<WorkoutRepository>().deletePlan(startedOn: _stamp),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final texts = Theme.of(context).textTheme;
    // Any Monday: it shows what a whole week looks like.
    final monday = DateTime(2024);
    final preview = TrainingPlan(
      weekdays: _weekdays,
      routineIds: _routineIds,
      since: monday,
    ).weekOf(monday);
    return AskBeforeLeaving(
      hasChanges: !_busy && _choice != _before,
      child: ListView(
        padding: const EdgeInsets.all(Dimens.spacing16),
        children: [
          Text(l10n.weekWhat, style: texts.titleMedium),
          const SizedBox(height: Dimens.spacing8),
          Wrap(
            spacing: Dimens.spacing8,
            children: [
              for (final split in WorkoutPlan.values)
                Semantics(
                  identifier: 'week-split-${split.id}',
                  child: ChoiceChip(
                    label: Text(split.label(l10n)),
                    selected: _split == split,
                    onSelected: (_) => setState(() {
                      _split = split;
                      _weekdays
                        ..clear()
                        ..addAll(split.weekdays);
                    }),
                  ),
                ),
              Semantics(
                identifier: 'week-split-own',
                child: ChoiceChip(
                  label: Text(l10n.weekOwn),
                  selected: _split == null,
                  onSelected: (_) => setState(() => _split = null),
                ),
              ),
            ],
          ),
          if (_split == null) ...[
            const SizedBox(height: Dimens.spacing8),
            Text(
              widget.routines.isEmpty ? l10n.weekOwnEmpty : l10n.weekOwnHelp,
            ),
            const SizedBox(height: Dimens.spacing8),
            Wrap(
              spacing: Dimens.spacing8,
              children: [
                for (final (index, routine) in widget.routines.indexed)
                  Semantics(
                    identifier: 'week-routine-${index + 1}',
                    child: FilterChip(
                      showCheckmark: false,
                      label: Text(
                        _own.contains(routine.id)
                            ? '${_own.indexOf(routine.id) + 1}. ${routine.name}'
                            : routine.name,
                      ),
                      selected: _own.contains(routine.id),
                      onSelected: (on) => setState(
                        () =>
                            on ? _own.add(routine.id) : _own.remove(routine.id),
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: Dimens.spacing24),
          Text(l10n.weekDays, style: texts.titleMedium),
          const SizedBox(height: Dimens.spacing8),
          Wrap(
            spacing: Dimens.spacing8,
            children: [
              for (var weekday = 1; weekday <= 7; weekday++)
                Semantics(
                  identifier: 'week-day-$weekday',
                  child: FilterChip(
                    showCheckmark: false,
                    label: Text(weekdayShort(context, weekday)),
                    selected: _weekdays.contains(weekday),
                    onSelected: (on) => setState(
                      () => on
                          ? _weekdays.add(weekday)
                          : _weekdays.remove(weekday),
                    ),
                  ),
                ),
            ],
          ),
          if (preview.isNotEmpty) ...[
            const SizedBox(height: Dimens.spacing24),
            AppCard(
              padding: const EdgeInsets.all(Dimens.spacing16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l10n.weekPreview, style: texts.titleMedium),
                  const SizedBox(height: Dimens.spacing8),
                  for (final (:day, :routineId) in preview)
                    WeekRow(
                      weekday: day.weekday,
                      title: _nameOf(l10n, routineId),
                    ),
                  if (_weekdays.length % _routineIds.length != 0) ...[
                    const SizedBox(height: Dimens.spacing8),
                    Text(l10n.weekPreviewNext, style: texts.bodySmall),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: Dimens.spacing24),
          Semantics(
            identifier: 'week-save',
            child: FilledButton(
              onPressed: _canSave ? _save : null,
              child: Text(S.of(context).buttonSaveLabel),
            ),
          ),
          if (widget.plan != null) ...[
            const SizedBox(height: Dimens.spacing8),
            Semantics(
              identifier: 'week-stop',
              child: TextButton(
                onPressed: _busy ? null : _stop,
                child: Text(l10n.weekStop),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
