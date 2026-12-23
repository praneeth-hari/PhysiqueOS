// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/core/presentation/dialogs.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/presentation/meal_labels.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/domain/plan_draft.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_picker.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Holds the changed entry, or nothing when it is to be left out.
typedef Edited<T> = ({T? value});

/// Null when nothing was changed.
Future<Edited<LiftDraft>?> editLift(BuildContext context, LiftDraft lift) =>
    _sheet(context, _LiftSheet(lift));

/// Null when nothing was changed.
Future<Edited<MealDraft>?> editMeal(BuildContext context, MealDraft meal) =>
    _sheet(context, _MealSheet(meal));

Future<T?> _sheet<T>(BuildContext context, Widget child) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Dimens.spacing16,
            0,
            Dimens.spacing16,
            Dimens.spacing16,
          ),
          child: child,
        ),
      ),
    );

/// Whole numbers only, unless [decimal].
Widget _number(
  String id,
  String label,
  TextEditingController controller,
  VoidCallback onChanged, {
  bool decimal = false,
}) => Semantics(
  identifier: id,
  child: TextField(
    controller: controller,
    keyboardType: TextInputType.numberWithOptions(decimal: decimal),
    inputFormatters: [
      decimal
          ? FilteringTextInputFormatter.allow(RegExp('[0-9.,]'))
          : FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(6),
    ],
    decoration: InputDecoration(labelText: label),
    onChanged: (_) => onChanged(),
  ),
);

class _Buttons extends StatelessWidget {
  final VoidCallback onRemove;
  final VoidCallback? onDone;

  const _Buttons({required this.onRemove, required this.onDone});

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Padding(
      padding: const EdgeInsets.only(top: Dimens.spacing16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            identifier: 'plan-entry-done',
            child: FilledButton(
              onPressed: onDone,
              child: Text(l10n.planImportDone),
            ),
          ),
          Semantics(
            identifier: 'plan-entry-remove',
            child: TextButton(
              onPressed: onRemove,
              child: Text(l10n.planImportRemove),
            ),
          ),
        ],
      ),
    );
  }
}

class _LiftSheet extends StatefulWidget {
  final LiftDraft lift;

  const _LiftSheet(this.lift);

  @override
  State<_LiftSheet> createState() => _LiftSheetState();
}

class _LiftSheetState extends State<_LiftSheet> {
  late Exercise? _exercise = widget.lift.exercise;
  late final _sets = TextEditingController(text: '${widget.lift.sets}');
  late final _from = TextEditingController(
    text: '${widget.lift.goal?.from ?? ''}',
  );
  late final _to = TextEditingController(text: '${widget.lift.goal?.to ?? ''}');

  @override
  void dispose() {
    _sets.dispose();
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  /// The entry as typed. Null while a number makes no sense.
  LiftDraft? get _edited {
    final sets = int.tryParse(_sets.text) ?? 0;
    final from = int.tryParse(_from.text);
    final to = int.tryParse(_to.text) ?? from;
    if (sets < 1 || sets > 20) return null;
    if (from == null) {
      if (_from.text.isNotEmpty || _to.text.isNotEmpty) return null;
    } else if (from < 1 || to! < from) {
      return null;
    }
    return widget.lift.copyWith(
      exercise: _exercise,
      sets: sets,
      goal: () => from == null ? null : (from: from, to: to!),
    );
  }

  Future<void> _pick() async {
    final picked = await ExercisePicker.open(context);
    if (picked != null && mounted) setState(() => _exercise = picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final lift = widget.lift;
    final edited = _edited;
    void changed() => setState(() {});
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _exercise?.name ?? lift.plan.name,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Text(l10n.planImportInPlan(lift.plan.name)),
        if (lift.choices.length > 1) ...[
          const SizedBox(height: Dimens.spacing12),
          Text(l10n.planImportOr),
          Wrap(
            spacing: Dimens.spacing8,
            children: [
              for (final (index, choice) in lift.choices.indexed)
                Semantics(
                  identifier: 'plan-entry-choice-${index + 1}',
                  child: ChoiceChip(
                    label: Text(choice.name),
                    selected: _exercise?.id == choice.id,
                    onSelected: (_) => setState(() => _exercise = choice),
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: Dimens.spacing8),
        Semantics(
          identifier: 'plan-entry-other',
          child: OutlinedButton.icon(
            icon: const Icon(Icons.search_rounded),
            label: Text(l10n.planImportOtherExercise),
            onPressed: _pick,
          ),
        ),
        const SizedBox(height: Dimens.spacing12),
        Row(
          spacing: Dimens.spacing12,
          children: [
            Expanded(
              child: _number(
                'plan-entry-sets',
                l10n.planImportSetsLabel,
                _sets,
                changed,
              ),
            ),
            Expanded(
              child: _number(
                'plan-entry-from',
                l10n.planImportFrom,
                _from,
                changed,
              ),
            ),
            Expanded(
              child: _number('plan-entry-to', l10n.planImportTo, _to, changed),
            ),
          ],
        ),
        _Buttons(
          onRemove: () =>
              Navigator.pop<Edited<LiftDraft>>(context, (value: null)),
          onDone: edited == null
              ? null
              : () =>
                    Navigator.pop<Edited<LiftDraft>>(context, (value: edited)),
        ),
      ],
    );
  }
}

class _MealSheet extends StatefulWidget {
  final MealDraft meal;

  const _MealSheet(this.meal);

  @override
  State<_MealSheet> createState() => _MealSheetState();
}

class _MealSheetState extends State<_MealSheet> {
  late IntakeTypeEntity _type = widget.meal.type;
  late final _food = TextEditingController(text: widget.meal.food);
  late final _kcal = _field(widget.meal.kcal);
  late final _protein = _field(widget.meal.protein);
  late final _carbs = _field(widget.meal.carbs);
  late final _fat = _field(widget.meal.fat);

  static TextEditingController _field(double? value) =>
      TextEditingController(text: value == null ? '' : formatNumber(value));

  @override
  void dispose() {
    for (final field in [_food, _kcal, _protein, _carbs, _fat]) {
      field.dispose();
    }
    super.dispose();
  }

  /// The entry as typed. Null while something is missing.
  MealDraft? get _edited {
    final kcal = parseNumber(_kcal.text);
    final food = _food.text.trim();
    final macros = [_protein, _carbs, _fat];
    if (food.isEmpty ||
        kcal == null ||
        kcal > 10000 ||
        macros.any((f) => f.text.isNotEmpty && parseNumber(f.text) == null)) {
      return null;
    }
    return MealDraft(
      when: widget.meal.when,
      type: _type,
      food: food,
      kcal: kcal,
      protein: parseNumber(_protein.text),
      carbs: parseNumber(_carbs.text),
      fat: parseNumber(_fat.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final edited = _edited;
    void changed() => setState(() {});
    Widget number(String id, String label, TextEditingController field) =>
        Expanded(child: _number(id, label, field, changed, decimal: true));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: Dimens.spacing8,
          children: [
            for (final type in IntakeTypeEntity.values)
              Semantics(
                identifier: 'plan-entry-as-${type.name}',
                child: ChoiceChip(
                  label: Text(type.label(context)),
                  selected: _type == type,
                  onSelected: (_) => setState(() => _type = type),
                ),
              ),
          ],
        ),
        const SizedBox(height: Dimens.spacing12),
        Semantics(
          identifier: 'plan-entry-food',
          child: TextField(
            controller: _food,
            maxLines: null,
            decoration: InputDecoration(labelText: l10n.planImportFood),
            onChanged: (_) => changed(),
          ),
        ),
        const SizedBox(height: Dimens.spacing12),
        Row(
          spacing: Dimens.spacing12,
          children: [
            number('plan-entry-kcal', l10n.planImportKcal, _kcal),
            number('plan-entry-protein', l10n.planImportProtein, _protein),
          ],
        ),
        const SizedBox(height: Dimens.spacing12),
        Row(
          spacing: Dimens.spacing12,
          children: [
            number('plan-entry-carbs', l10n.planImportCarbs, _carbs),
            number('plan-entry-fat', l10n.planImportFat, _fat),
          ],
        ),
        _Buttons(
          onRemove: () =>
              Navigator.pop<Edited<MealDraft>>(context, (value: null)),
          onDone: edited == null
              ? null
              : () =>
                    Navigator.pop<Edited<MealDraft>>(context, (value: edited)),
        ),
      ],
    );
  }
}
