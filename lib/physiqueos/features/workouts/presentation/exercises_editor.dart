// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/core/presentation/change_order.dart';
import 'package:opennutritracker/physiqueos/core/presentation/dialogs.dart';
import 'package:opennutritracker/physiqueos/core/presentation/undo.dart';
import 'package:opennutritracker/physiqueos/core/sound/app_sounds.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise_swap.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_history_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_picker.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_picture.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/swap_sheet.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The exercises and sets of a workout or a routine, as a list to edit.
class ExercisesEditor extends StatefulWidget {
  final List<SessionExercise> initial;
  final LiftUnit unit;

  /// What was done last time, by exercise id: shown where a value is missing,
  /// and taken over when the set is ticked.
  final Map<String, List<WorkoutSet>> last;

  /// Whether sets can be ticked: in a workout, not in a routine.
  final bool canTick;
  final void Function(List<SessionExercise> exercises) onChanged;

  const ExercisesEditor({
    super.key,
    required this.initial,
    required this.unit,
    required this.onChanged,
    this.last = const {},
    this.canTick = false,
  });

  @override
  State<ExercisesEditor> createState() => _ExercisesEditorState();
}

class _Entry {
  final key = UniqueKey();
  final Exercise exercise;
  final RepRange? goal;
  final List<({Key key, WorkoutSet set})> sets;

  _Entry(this.exercise, Iterable<WorkoutSet> sets, {this.goal})
    : sets = [for (final set in sets) (key: UniqueKey(), set: set)];
}

class _ExercisesEditorState extends State<ExercisesEditor> with OffersUndo {
  late final List<_Entry> _entries = [
    for (final exercise in widget.initial)
      _Entry(exercise.exercise, exercise.sets, goal: exercise.goal),
  ];

  void _removeExercise(_Entry entry) {
    final index = _entries.indexOf(entry);
    _change(() => _entries.removeAt(index));
    offerUndo(
      physiqueStringsOf(context).removed(entry.exercise.name),
      () => _change(
        () => _entries.insert(math.min(index, _entries.length), entry),
      ),
    );
  }

  void _removeSet(_Entry entry, Key key) {
    final index = entry.sets.indexWhere((row) => row.key == key);
    final row = entry.sets[index];
    _change(() => entry.sets.removeAt(index));
    offerUndo(
      physiqueStringsOf(context).gymSetRemoved,
      () => _change(
        () => entry.sets.insert(math.min(index, entry.sets.length), row),
      ),
    );
  }

  Future<void> _swapExercise(_Entry entry) async {
    final to = await SwapSheet.open(
      context,
      entry.exercise,
      taken: {for (final entry in _entries) entry.exercise.id},
    );
    if (to == null || !mounted || to.id == entry.exercise.id) return;
    final index = _entries.indexOf(entry);
    if (index < 0) return;
    final replacements = [
      for (final part in swapExercise(
        SessionExercise(entry.exercise, [
          for (final row in entry.sets) row.set,
        ], goal: entry.goal),
        to,
      ))
        _Entry(part.exercise, part.sets, goal: part.goal),
    ];
    _change(() => _entries.replaceRange(index, index + 1, replacements));
    offerUndo(
      physiqueStringsOf(context).gymSwapped(to.name),
      () => _change(() {
        final at = _entries.indexOf(replacements.first);
        if (at < 0) return;
        _entries.removeWhere(replacements.contains);
        _entries.insert(math.min(at, _entries.length), entry);
      }),
    );
  }

  Future<void> _changeOrder() async {
    final order = await changeOrder(
      context,
      _entries,
      labelOf: (entry) => entry.exercise.name,
    );
    if (order == null || !mounted) return;
    _change(
      () => _entries
        ..clear()
        ..addAll(order),
    );
  }

  void _change(VoidCallback change) {
    setState(change);
    widget.onChanged([
      for (final entry in _entries)
        SessionExercise(entry.exercise, [
          for (final row in entry.sets) row.set,
        ], goal: entry.goal),
    ]);
  }

  Future<void> _addExercise() async {
    final exercise = await ExercisePicker.open(context);
    if (exercise == null || !mounted) return;
    final last = widget.last[exercise.id];
    _change(
      () => _entries.add(
        _Entry(exercise, [
          for (var i = 0; i < (last?.length ?? 3).clamp(1, 10); i++)
            WorkoutSet(isWarmUp: last?.elementAtOrNull(i)?.isWarmUp ?? false),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, entry) in _entries.indexed)
          Padding(
            key: entry.key,
            padding: const EdgeInsets.only(bottom: Dimens.spacing12),
            child: _card(context, l10n, index, entry),
          ),
        Semantics(
          identifier: 'workout-add-exercise',
          child: OutlinedButton.icon(
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.gymAddExercise),
            onPressed: _addExercise,
          ),
        ),
        if (_entries.length > 1)
          Semantics(
            identifier: 'workout-change-order',
            child: TextButton.icon(
              icon: const Icon(Icons.swap_vert_rounded),
              label: Text(l10n.changeOrder),
              onPressed: _changeOrder,
            ),
          ),
      ],
    );
  }

  Widget _card(
    BuildContext context,
    PhysiqueStrings l10n,
    int index,
    _Entry entry,
  ) => AppCard(
    padding: const EdgeInsets.all(Dimens.spacing12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                identifier: 'workout-exercise-${index + 1}',
                button: true,
                child: InkWell(
                  onTap: () =>
                      ExerciseHistoryScreen.open(context, entry.exercise),
                  child: Row(
                    children: [
                      ExerciseThumbnail(
                        entry.exercise,
                        padding: const EdgeInsetsDirectional.only(
                          end: Dimens.spacing12,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.exercise.name,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            if (entry.goal case final goal?)
                              Text(
                                l10n.gymGoal(
                                  goal.label(l10n, entry.exercise.kind),
                                ),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Nothing is left to hand over once every set is done.
            if (entry.sets.isEmpty || entry.sets.any((row) => !row.set.isDone))
              Semantics(
                identifier: 'workout-swap-exercise-${index + 1}',
                child: IconButton(
                  tooltip: l10n.gymSwapExercise,
                  icon: const Icon(Icons.swap_horiz_rounded),
                  onPressed: () => _swapExercise(entry),
                ),
              ),
            Semantics(
              identifier: 'workout-remove-exercise-${index + 1}',
              child: IconButton(
                tooltip: l10n.gymRemoveExercise,
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () => _removeExercise(entry),
              ),
            ),
          ],
        ),
        for (final (setIndex, row) in entry.sets.indexed)
          Padding(
            key: row.key,
            padding: const EdgeInsets.only(top: Dimens.spacing12),
            child: _SetRow(
              id: '${index + 1}-${setIndex + 1}',
              number: setIndex + 1,
              kind: entry.exercise.kind,
              goal: entry.goal,
              unit: widget.unit,
              set: row.set,
              last: widget.last[entry.exercise.id]?.elementAtOrNull(setIndex),
              canTick: widget.canTick,
              onChanged: (set) => _change(
                () =>
                    entry.sets[entry.sets.indexWhere((r) => r.key == row.key)] =
                        (key: row.key, set: set),
              ),
              onRemoved: () => _removeSet(entry, row.key),
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Semantics(
            identifier: 'workout-add-set-${index + 1}',
            child: TextButton.icon(
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.gymAddSet),
              onPressed: () => _change(
                () => entry.sets.add((
                  key: UniqueKey(),
                  set: WorkoutSet(
                    weightKg: entry.sets.lastOrNull?.set.weightKg,
                    count: entry.sets.lastOrNull?.set.count,
                    isEntered: entry.sets.lastOrNull?.set.isEntered ?? false,
                  ),
                )),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _SetRow extends StatefulWidget {
  final String id;
  final int number;
  final ExerciseKind kind;
  final RepRange? goal;
  final LiftUnit unit;
  final WorkoutSet set;
  final WorkoutSet? last;
  final bool canTick;
  final void Function(WorkoutSet set) onChanged;
  final VoidCallback onRemoved;

  const _SetRow({
    required this.id,
    required this.number,
    required this.kind,
    required this.goal,
    required this.unit,
    required this.set,
    required this.last,
    required this.canTick,
    required this.onChanged,
    required this.onRemoved,
  });

  @override
  State<_SetRow> createState() => _SetRowState();
}

class _SetRowState extends State<_SetRow> {
  late final _weight = TextEditingController(text: _weightOf(widget.set) ?? '');
  late final _count = TextEditingController(
    text: _isPlanned ? '' : widget.set.count?.toString() ?? '',
  );

  /// Still what the plan filled in: the field is left for what was done.
  bool get _isPlanned =>
      !widget.set.isDone &&
      !widget.set.isEntered &&
      widget.goal != null &&
      widget.set.count == widget.goal!.from;

  String? _weightOf(WorkoutSet? set) => switch (set?.weightKg) {
    final kg? => widget.unit.number(kg),
    null => null,
  };

  @override
  void dispose() {
    _weight.dispose();
    _count.dispose();
    super.dispose();
  }

  void _weightChanged(String text) {
    final value = parseNumber(text);
    widget.onChanged(
      widget.set.copyWith(
        weightKg: () =>
            value == null || value < 0 ? null : widget.unit.toKg(value),
      ),
    );
  }

  void _countChanged(String text) {
    final count = int.tryParse(text);
    widget.onChanged(
      widget.set.copyWith(
        count: () => count,
        // Only the plan's own number needs telling apart from the plan.
        isEntered: count != null && count == widget.goal?.from,
      ),
    );
  }

  void _tick(bool done) {
    var set = widget.set.copyWith(isDone: done);
    if (done) {
      AppSounds.instance?.play(AppSound.setDone);
      final last = widget.last;
      if (set.weightKg == null &&
          last?.weightKg != null &&
          _weight.text.isEmpty) {
        set = set.copyWith(weightKg: () => last!.weightKg);
        _weight.text = _weightOf(last)!;
      }
      if (set.count == null && last?.count != null && _count.text.isEmpty) {
        set = set.copyWith(count: () => last!.count);
        _count.text = '${last!.count}';
      }
      // What a tick keeps is shown, also when it is the plan's number.
      if (_count.text.isEmpty && set.count != null) {
        _count.text = '${set.count}';
      }
    }
    widget.onChanged(set);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final colors = Theme.of(context).colorScheme;
    final timed = widget.kind == ExerciseKind.timed;
    final unit = widget.unit.label(context);
    final planned = switch (widget.goal) {
      (:final from, :final to) => from == to ? '$from' : '$from–$to',
      null => null,
    };
    return Row(
      children: [
        Semantics(
          identifier: 'workout-warm-up-${widget.id}',
          child: IconButton(
            tooltip: l10n.gymWarmUpToggle,
            onPressed: () => widget.onChanged(
              widget.set.copyWith(isWarmUp: !widget.set.isWarmUp),
            ),
            icon: widget.set.isWarmUp
                ? Icon(Icons.local_fire_department_rounded, color: colors.error)
                : Text('${widget.number}'),
          ),
        ),
        if (!timed) ...[
          Expanded(
            child: Semantics(
              identifier: 'workout-weight-${widget.id}',
              child: TextField(
                controller: _weight,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  LengthLimitingTextInputFormatter(7),
                ],
                decoration: InputDecoration(
                  labelText: widget.kind == ExerciseKind.bodyweight
                      ? l10n.gymAddedWeight(unit)
                      : unit,
                  hintText: _weightOf(widget.last),
                ),
                onChanged: _weightChanged,
              ),
            ),
          ),
          const SizedBox(width: Dimens.spacing8),
        ],
        Expanded(
          child: Semantics(
            identifier: 'workout-count-${widget.id}',
            child: TextField(
              controller: _count,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(5),
              ],
              decoration: InputDecoration(
                labelText: timed ? l10n.gymSeconds : l10n.gymReps,
                hintText: planned ?? widget.last?.count?.toString(),
                // A hint only shows beside a label that is up.
                floatingLabelBehavior: planned == null
                    ? null
                    : FloatingLabelBehavior.always,
                hintStyle: TextStyle(
                  color: colors.onSurfaceVariant.withValues(alpha: 0.5),
                ),
              ),
              onChanged: _countChanged,
            ),
          ),
        ),
        if (widget.canTick)
          Semantics(
            identifier: 'workout-done-${widget.id}',
            label: l10n.gymSetDone,
            child: Checkbox(
              value: widget.set.isDone,
              onChanged: (done) => _tick(done!),
            ),
          ),
        Semantics(
          identifier: 'workout-remove-set-${widget.id}',
          child: IconButton(
            tooltip: l10n.gymRemoveSet,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close_rounded),
            onPressed: widget.onRemoved,
          ),
        ),
      ],
    );
  }
}
