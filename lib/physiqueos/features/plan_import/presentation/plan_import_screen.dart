// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/dialogs.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/presentation/meal_labels.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/data/pdf_text.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/data/plan_importer.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/domain/page_text.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/domain/plan_draft.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/domain/plan_reader.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/presentation/plan_entry_sheets.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_picture.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Lets the user choose a file. Null when they did not.
typedef PickPlan = Future<Uint8List?> Function();

Future<Uint8List?> _pickPdf() async {
  final file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: const ['pdf'],
  );
  if (file == null) return null;
  try {
    return await file.readAsBytes();
  } finally {
    if (defaultTargetPlatform
        case TargetPlatform.android || TargetPlatform.iOS) {
      // The picker reads from a copy of its own.
      unawaited(FilePicker.clearTemporaryFiles().catchError((_) => false));
    }
  }
}

Future<PlanContent> _read(Uint8List bytes) async =>
    readPlan(await readPdfText(bytes));

/// Reads workouts and meals from a PDF, shows them to be corrected, and only
/// then saves them.
class PlanImportScreen extends StatefulWidget {
  final PickPlan pick;

  const PlanImportScreen({super.key, this.pick = _pickPdf});

  static Future<void> open(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const PlanImportScreen()));

  @override
  State<PlanImportScreen> createState() => _PlanImportScreenState();
}

class _PlanImportScreenState extends State<PlanImportScreen> {
  static const _maxBytes = 25 * 1024 * 1024;

  final _stamp = ProfileStamp.now();
  final _importer = PlanImporter();
  bool _busy = false;
  String? _problem;
  PlanDraft? _plan;
  bool _again = false;
  bool _asWeekPlan = true;
  bool _asGoal = true;

  Future<void> _choose() async {
    final l10n = physiqueStringsOf(context);
    // What was checked so far would go with the plan on the page.
    if (_plan != null && !await confirmDiscard(context)) return;
    if (!mounted) return;
    setState(() {
      _busy = true;
      _problem = null;
    });
    String? problem;
    PlanDraft? plan;
    try {
      final bytes = await widget.pick();
      if (bytes != null) {
        if (bytes.length > _maxBytes) {
          throw const PlanFileProblem(PlanFileFault.unreadable);
        }
        plan = PlanDraft.of(
          await compute(_read, bytes),
          await _importer.loadMatcher(),
        );
        _again = await _importer.hasImported();
        if (plan.isEmpty) {
          plan = null;
          problem = l10n.planImportNothing;
        }
      }
    } on PlanFileProblem catch (e) {
      problem = switch (e.fault) {
        PlanFileFault.locked => l10n.planImportLocked,
        PlanFileFault.noText => l10n.planImportNoText,
        PlanFileFault.unreadable => l10n.planImportUnreadable,
      };
    } on Object catch (e) {
      // Not the error itself: it could quote the plan.
      Logger('PlanImport').severe('Could not read a plan: ${e.runtimeType}');
      problem = l10n.planImportUnreadable;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _problem = problem;
      _plan = plan ?? _plan;
    });
  }

  Future<void> _save(PlanDraft plan) async {
    final l10n = physiqueStringsOf(context);
    final messenger = ScaffoldMessenger.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    setState(() => _busy = true);
    final saved = await saveOrTell(
      context,
      () => _importer.save(
        plan,
        wholeDay: l10n.planImportDay,
        nameOfDay: (weekday) => _weekday(locale, weekday),
        asWeekPlan: _asWeekPlan,
        asGoal: _asGoal,
        startedOn: _stamp,
      ),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!saved) return;
    messenger.showSnackBar(SnackBar(content: Text(l10n.planImportSaved)));
    setState(() => _plan = null);
    Navigator.pop(context);
  }

  static String _weekday(String locale, int weekday) =>
      DateFormat.EEEE(locale).format(DateTime(2024, 1, weekday));

  Future<void> _confirmDiscard() async {
    final s = S.of(context);
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.discardChangesTitle),
        content: Text(s.discardChangesContent),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.dialogCancelLabel),
          ),
          Semantics(
            identifier: 'plan-import-discard',
            child: TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(s.discardChangesConfirmLabel),
            ),
          ),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return PopScope(
      canPop: _plan == null && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy) _confirmDiscard();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.planImport)),
        body: SafeArea(
          child: switch (_plan) {
            final plan? => _review(context, l10n, plan),
            null => _start(context, l10n),
          },
        ),
      ),
    );
  }

  Widget _start(BuildContext context, PhysiqueStrings l10n) => ListView(
    padding: const EdgeInsets.all(Dimens.spacing24),
    children: [
      const Icon(Icons.picture_as_pdf_rounded, size: 56),
      const SizedBox(height: Dimens.spacing16),
      Text(l10n.planImportHow),
      const SizedBox(height: Dimens.spacing12),
      Text(
        l10n.planImportPrivate,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: Dimens.spacing24),
      ..._problemAndPick(context, l10n, l10n.planImportPick),
    ],
  );

  List<Widget> _problemAndPick(
    BuildContext context,
    PhysiqueStrings l10n,
    String label,
  ) => [
    if (_problem case final problem?)
      Padding(
        padding: const EdgeInsets.only(bottom: Dimens.spacing16),
        child: Text(
          problem,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      ),
    Semantics(
      identifier: 'plan-import-pick',
      child: _plan == null
          ? FilledButton.icon(
              icon: const Icon(Icons.upload_file_rounded),
              label: Text(_busy ? l10n.planImportReading : label),
              onPressed: _busy ? null : _choose,
            )
          : OutlinedButton.icon(
              icon: const Icon(Icons.upload_file_rounded),
              label: Text(_busy ? l10n.planImportReading : label),
              onPressed: _busy ? null : _choose,
            ),
    ),
  ];

  Widget _review(BuildContext context, PhysiqueStrings l10n, PlanDraft plan) {
    final texts = Theme.of(context).textTheme;
    final error = Theme.of(context).colorScheme.error;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(Dimens.spacing16),
            children: [
              Text(l10n.planImportCheck),
              const SizedBox(height: Dimens.spacing16),
              Text(l10n.planImportWorkouts, style: texts.titleLarge),
              if (plan.workouts.isEmpty) Text(l10n.planImportNoWorkouts),
              for (final workout in plan.workouts)
                Padding(
                  padding: const EdgeInsets.only(top: Dimens.spacing12),
                  child: _workoutCard(context, l10n, plan, workout),
                ),
              const SizedBox(height: Dimens.spacing24),
              Text(l10n.planImportMeals, style: texts.titleLarge),
              Text(
                plan.meals.isEmpty
                    ? l10n.planImportNoMeals
                    : l10n.planImportMealsHelp,
              ),
              if (plan.meals.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: Dimens.spacing12),
                  child: AppCard(
                    child: Column(
                      children: [
                        for (final (index, meal) in plan.meals.indexed)
                          _mealTile(context, l10n, plan, index, meal),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: Dimens.spacing16),
              if (plan.workouts.isNotEmpty)
                Semantics(
                  identifier: 'plan-import-week',
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.planImportWeek),
                    subtitle: Text(l10n.planImportWeekHelp),
                    value: _asWeekPlan,
                    onChanged: (on) => setState(() => _asWeekPlan = on),
                  ),
                ),
              if (plan.goal case final goal?)
                Semantics(
                  identifier: 'plan-import-goal',
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.planImportGoal),
                    subtitle: Text(
                      l10n.planImportGoalHelp(_describeGoal(context, goal)),
                    ),
                    value: _asGoal,
                    onChanged: (on) => setState(() => _asGoal = on),
                  ),
                ),
              const SizedBox(height: Dimens.spacing16),
              ..._problemAndPick(context, l10n, l10n.planImportOther),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(Dimens.spacing16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!plan.isComplete || _again)
                Padding(
                  padding: const EdgeInsets.only(bottom: Dimens.spacing8),
                  child: Text(
                    plan.isComplete ? l10n.planImportAgain : l10n.planImportFix,
                    textAlign: TextAlign.center,
                    style: plan.isComplete ? null : TextStyle(color: error),
                  ),
                ),
              Semantics(
                identifier: 'plan-import-save',
                child: FilledButton(
                  onPressed: _busy || plan.isEmpty || !plan.isComplete
                      ? null
                      : () => _save(plan),
                  child: Text(S.of(context).buttonSaveLabel),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _workoutCard(
    BuildContext context,
    PhysiqueStrings l10n,
    PlanDraft plan,
    WorkoutDraft workout,
  ) {
    final texts = Theme.of(context).textTheme;
    final day = workout.plan;
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: Dimens.spacing12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _weekday(
                    Localizations.localeOf(context).toLanguageTag(),
                    day.weekday,
                  ),
                  style: texts.titleMedium,
                ),
                if (day.focus.isNotEmpty) Text(day.focus),
                if (!day.addsUp)
                  Text(
                    l10n.planImportSets(
                      day.statedSets!,
                      day.lifts.fold(0, (sum, lift) => sum + lift.sets),
                    ),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
          for (final (index, lift) in workout.lifts.indexed)
            Semantics(
              identifier: 'plan-import-lift-${day.weekday}-${index + 1}',
              child: ListTile(
                leading: switch (lift.exercise) {
                  final exercise? => ExerciseThumbnail(
                    exercise,
                    otherwise: const SizedBox.square(
                      dimension: 48,
                      child: Icon(Icons.fitness_center_rounded),
                    ),
                  ),
                  null => const SizedBox.square(
                    dimension: 48,
                    child: Icon(Icons.help_outline_rounded),
                  ),
                },
                title: Text(lift.exercise?.name ?? lift.plan.name),
                subtitle: _liftNote(context, l10n, lift),
                trailing: const Icon(Icons.edit_rounded, size: 18),
                onTap: () async {
                  final changed = await editLift(context, lift);
                  if (changed == null || !mounted) return;
                  setState(() {
                    switch (changed.value) {
                      case final value?:
                        workout.lifts[index] = value;
                      case null:
                        workout.lifts.removeAt(index);
                        if (workout.lifts.isEmpty) {
                          plan.workouts.remove(workout);
                        }
                    }
                  });
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _liftNote(BuildContext context, PhysiqueStrings l10n, LiftDraft lift) {
    final kind = lift.exercise?.kind;
    final sets = switch (lift.goal) {
      final goal? when kind != null =>
        '${lift.sets} × ${goal.label(l10n, kind)}',
      _ => l10n.gymSets(lift.sets),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(sets),
        if (kind == null)
          Text(
            l10n.planImportChoose,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          )
        else if (lift.isNew)
          Text(l10n.planImportNew)
        else if (lift.exercise!.name.toLowerCase() !=
            lift.plan.name.toLowerCase())
          Text(l10n.planImportInPlan(lift.plan.name)),
      ],
    );
  }

  Widget _mealTile(
    BuildContext context,
    PhysiqueStrings l10n,
    PlanDraft plan,
    int index,
    MealDraft meal,
  ) => Semantics(
    identifier: 'plan-import-meal-${index + 1}',
    child: ListTile(
      title: Text(
        [
          meal.type.label(context),
          if (meal.when.isNotEmpty &&
              meal.when.toLowerCase() != meal.type.label(context).toLowerCase())
            meal.when,
        ].join(' · '),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(meal.food),
          if (meal.kcal case final kcal?)
            Text(
              _describe(context, kcal, meal.protein, meal.carbs, meal.fat),
              style: const TextStyle(fontWeight: FontWeight.w700),
            )
          else
            Text(
              l10n.planImportNoKcal,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
      trailing: const Icon(Icons.edit_rounded, size: 18),
      onTap: () async {
        final changed = await editMeal(context, meal);
        if (changed == null || !mounted) return;
        setState(() {
          switch (changed.value) {
            case final value?:
              plan.meals[index] = value;
            case null:
              plan.meals.removeAt(index);
          }
        });
      },
    ),
  );

  static String _describeGoal(BuildContext context, DayTargets goal) =>
      switch ((goal.kcal, goal.macros)) {
        (
          FixedKcal(:final kcal),
          GramMacros(:final protein, :final carbs, :final fat),
        ) =>
          _describe(context, kcal, protein, carbs, fat),
        (FixedKcal(:final kcal), _) => _describe(
          context,
          kcal,
          null,
          null,
          null,
        ),
        _ => '',
      };

  /// "815 kcal · 37 g protein · 80 g carbs · 41 g fat"
  static String _describe(
    BuildContext context,
    double kcal,
    double? protein,
    double? carbs,
    double? fat,
  ) {
    final s = S.of(context);
    return [
      EnergyDisplay.formatWithUnit(context, kcal),
      if (protein != null) '${protein.round()} g ${s.proteinLabel}',
      if (carbs != null) '${carbs.round()} g ${s.carbsLabel}',
      if (fat != null) '${fat.round()} g ${s.fatLabel}',
    ].join(' · ');
  }
}
