// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/core/utils/id_generator.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/core/refresh_logged_days.dart';
import 'package:opennutritracker/physiqueos/features/diet/presentation/diet_screen.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/data/meal_ideas_repository.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/domain/idea_foods.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/domain/meal_ideas.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/domain/meal_ideas_service.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/domain/nutrition.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/presentation/meal_idea_labels.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/log_intakes_usecase.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/meal_template.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/presentation/meal_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// What is left of today's calories and macros, and ideas that fit.
class MealIdeasScreen extends StatefulWidget {
  const MealIdeasScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const MealIdeasScreen()));

  @override
  State<MealIdeasScreen> createState() => _MealIdeasScreenState();
}

class _MealIdeasScreenState extends State<MealIdeasScreen> {
  static const _shownAtOnce = 3;

  final _stamp = ProfileStamp.now();

  /// The user's choice; else the meal for this time of day.
  IntakeTypeEntity? _meal;

  /// Which of the ideas each place shows.
  List<int> _shown = [for (var i = 0; i < _shownAtOnce; i++) i];
  bool _adding = false;

  /// New for each idea added, so a double tap adds it once.
  String _operationId = IdGenerator.getUniqueID();

  void _startOver() => _shown = [for (var i = 0; i < _shownAtOnce; i++) i];

  /// The next idea that is not on screen, and the first again after the last.
  void _replace(int place, int count) => setState(() {
    var next = _shown[place];
    do {
      next = (next + 1) % count;
    } while (_shown.contains(next));
    _shown[place] = next;
  });

  Future<void> _save(
    MealIdeaPreferences preferences,
    Future<void> Function() reload,
  ) async {
    final saved = await saveOrTell(
      context,
      () => locator<MealIdeasRepository>().save(preferences, startedOn: _stamp),
    );
    if (!saved) return;
    _startOver();
    await reload();
  }

  Future<void> _add(
    MealIdea idea,
    IntakeTypeEntity meal,
    DateTime day,
    Future<void> Function() reload,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final done = S.of(context).infoAddedIntakeLabel;
    final failed = physiqueStringsOf(context).templatesLogError;
    setState(() => _adding = true);
    var added = false;
    try {
      added = await locator<LogIntakesUsecase>().logItems(
        [
          for (final item in idea.items)
            TemplateItem(
              meal: item.meal,
              amount: item.grams,
              unit: 'g',
              type: meal,
            ),
        ],
        day: day,
        operationId: _operationId,
        startedOn: _stamp,
      );
    } on Object catch (e, stack) {
      Logger('MealIdeasScreen').severe('Could not add an idea', e, stack);
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(added ? done : failed)));
    if (added) refreshLoggedDays();
    if (!mounted) return;
    if (added) {
      _operationId = IdGenerator.getUniqueID();
      _startOver();
      await reload();
    }
    if (mounted) setState(() => _adding = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.ideas)),
      body: SafeArea(
        child: LoadOrRetry<MealIdeasToday>(
          load: () => locator<MealIdeasService>().today(),
          builder: (context, today, reload) {
            final meal = today.shares.containsKey(_meal)
                ? _meal!
                : today.suggested;
            final left = today.nutrition.left;
            final isFull = left.kcal < leastKcalForIdea;
            final ideas = today.ideasFor(meal);
            final eats = today.preferences.eats;
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                Dimens.spacing16,
                Dimens.spacing8,
                Dimens.spacing16,
                Dimens.spacing24,
              ),
              children: [
                _LeftCard(today.nutrition),
                const SizedBox(height: Dimens.spacing16),
                if (eats == null)
                  _EatsQuestion(
                    onPicked: (eats) => _save((
                      eats: eats,
                      pantry: today.preferences.pantry,
                    ), reload),
                  )
                else if (isFull)
                  _message(l10n.ideasDone)
                else ...[
                  Wrap(
                    spacing: Dimens.spacing8,
                    children: [
                      for (final option in today.shares.keys)
                        Semantics(
                          identifier: 'ideas-meal-${option.name}',
                          child: ChoiceChip(
                            label: Text(option.label(context)),
                            selected: option == meal,
                            onSelected: (_) => setState(() {
                              _meal = option;
                              _startOver();
                            }),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: Dimens.spacing8),
                  _Preferences(
                    preferences: today.preferences,
                    onChanged: (preferences) => _save(preferences, reload),
                    onDairy: () async {
                      await DietScreen.open(context);
                      _startOver();
                      await reload();
                    },
                  ),
                  if (ideas.isEmpty) _message(l10n.ideasNone),
                  for (final (place, index) in _shown.indexed)
                    if (index < ideas.length)
                      _IdeaCard(
                        key: ValueKey((meal, index)),
                        number: place + 1,
                        idea: ideas[index],
                        meal: meal,
                        left: left,
                        onReplace: ideas.length > _shownAtOnce && !_adding
                            ? () => _replace(place, ideas.length)
                            : null,
                        onAdd: _adding
                            ? null
                            : () => _add(ideas[index], meal, today.day, reload),
                      ),
                ],
                Padding(
                  padding: const EdgeInsets.only(top: Dimens.spacing16),
                  child: Text(
                    l10n.ideasNote,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  static Widget _message(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Dimens.spacing24),
    child: Text(text, textAlign: TextAlign.center),
  );
}

/// Eaten, goal and what is left, for the calories and each macro.
class _LeftCard extends StatelessWidget {
  final DayNutrition nutrition;

  const _LeftCard(this.nutrition);

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark
        ? AppPalette.dark
        : AppPalette.light;
    String energy(double kcal) => EnergyDisplay.formatWithUnit(context, kcal);
    String grams(double value) => l10n.ideasGrams('${value.round()}');
    final (goal, eaten) = (nutrition.goal, nutrition.eaten);
    return AppCard(
      padding: const EdgeInsets.all(Dimens.spacing16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Dimens.spacing12,
        children: [
          Text(l10n.ideasLeft, style: theme.textTheme.titleMedium),
          for (final (label, eaten, goal, format, color) in [
            (
              l10n.ideasCalories,
              eaten.kcal,
              goal.kcal,
              energy,
              theme.colorScheme.primary,
            ),
            (
              l10n.ideasProtein,
              eaten.protein,
              goal.protein,
              grams,
              palette.proteinColor,
            ),
            (
              l10n.ideasCarbs,
              eaten.carbs,
              goal.carbs,
              grams,
              palette.carbsColor,
            ),
            (l10n.ideasFat, eaten.fat, goal.fat, grams, palette.fatColor),
          ])
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: Dimens.spacing4,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.end,
                    children: [
                      Text(label),
                      Text(
                        leftLabel(l10n, goal - eaten, format),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: (goal - eaten).round() < 0
                              ? theme.colorScheme.error
                              : null,
                        ),
                      ),
                    ],
                  ),
                  ExcludeSemantics(
                    child: LinearProgressIndicator(
                      value: goal > 0 ? (eaten / goal).clamp(0, 1) : 0,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(3),
                      color: color,
                      backgroundColor: theme.colorScheme.outlineVariant,
                    ),
                  ),
                  Text(
                    l10n.ideasEatenOf(format(eaten), format(goal)),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Asked once, before the first ideas.
class _EatsQuestion extends StatelessWidget {
  final ValueChanged<Eats> onPicked;

  const _EatsQuestion({required this.onPicked});

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return AppCard(
      padding: const EdgeInsets.all(Dimens.spacing16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Dimens.spacing8,
        children: [
          Text(
            l10n.ideasEatsAsk,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(l10n.ideasEatsAskHelp),
          for (final eats in Eats.values.reversed)
            Semantics(
              identifier: 'ideas-eats-${eats.name}',
              child: OutlinedButton(
                onPressed: () => onPicked(eats),
                child: Text(eats.label(l10n)),
              ),
            ),
        ],
      ),
    );
  }
}

class _Preferences extends StatelessWidget {
  final MealIdeaPreferences preferences;
  final ValueChanged<MealIdeaPreferences> onChanged;
  final VoidCallback onDairy;

  const _Preferences({
    required this.preferences,
    required this.onChanged,
    required this.onDairy,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final text = Theme.of(context).textTheme;
    final eats = preferences.eats!;
    final pantry = preferences.pantry;
    final offered = Pantry.values.where(
      (item) => item.kind.index >= eats.index,
    );
    return AppCard(
      child: Semantics(
        identifier: 'ideas-preferences',
        child: ExpansionTile(
          leading: const Icon(Icons.tune_rounded),
          shape: const Border(),
          title: Text(l10n.ideasPreferences),
          subtitle: Text(
            [
              eats.label(l10n),
              if (pantry.isEmpty)
                l10n.ideasPreferencesAny
              else
                pantry.map((item) => item.label(l10n)).join(', '),
            ].join(' · '),
          ),
          childrenPadding: const EdgeInsets.fromLTRB(
            Dimens.spacing16,
            0,
            Dimens.spacing16,
            Dimens.spacing16,
          ),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.ideasEatsAsk, style: text.titleSmall),
            Wrap(
              spacing: Dimens.spacing8,
              children: [
                for (final option in Eats.values.reversed)
                  Semantics(
                    identifier: 'ideas-eats-${option.name}',
                    child: ChoiceChip(
                      label: Text(option.label(l10n)),
                      selected: option == eats,
                      onSelected: (_) => onChanged((
                        eats: option,
                        // A food that is no longer offered could not be
                        // unpicked.
                        pantry: {
                          for (final item in pantry)
                            if (item.kind.index >= option.index) item,
                        },
                      )),
                    ),
                  ),
                Semantics(
                  identifier: 'ideas-dairy',
                  child: ActionChip(
                    label: Text(l10n.ideasDairy),
                    avatar: const Icon(Icons.chevron_right_rounded),
                    onPressed: onDairy,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Dimens.spacing12),
            Text(l10n.ideasPantry, style: text.titleSmall),
            Text(l10n.ideasPantryHelp, style: text.bodySmall),
            Wrap(
              spacing: Dimens.spacing8,
              children: [
                for (final item in offered)
                  Semantics(
                    identifier: 'ideas-pantry-${item.name}',
                    child: FilterChip(
                      label: Text(item.label(l10n)),
                      selected: pantry.contains(item),
                      onSelected: (on) => onChanged((
                        eats: eats,
                        pantry: on
                            ? {...pantry, item}
                            : ({...pantry}..remove(item)),
                      )),
                    ),
                  ),
              ],
            ),
            if (pantry.isNotEmpty)
              Semantics(
                identifier: 'ideas-pantry-clear',
                child: TextButton(
                  onPressed: () => onChanged((eats: eats, pantry: const {})),
                  child: Text(l10n.ideasPantryClear),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _IdeaCard extends StatelessWidget {
  final int number;
  final MealIdea idea;
  final IntakeTypeEntity meal;
  final Nutrition left;
  final VoidCallback? onReplace;
  final VoidCallback? onAdd;

  const _IdeaCard({
    super.key,
    required this.number,
    required this.idea,
    required this.meal,
    required this.left,
    required this.onReplace,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final theme = Theme.of(context);
    final after = left - idea.nutrition;
    return Padding(
      padding: const EdgeInsets.only(top: Dimens.spacing12),
      child: AppCard(
        padding: const EdgeInsets.all(Dimens.spacing16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Dimens.spacing8,
          children: [
            for (final item in idea.items)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Dimens.spacing12,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.meal.name ?? '',
                          style: theme.textTheme.titleSmall,
                        ),
                        Text(
                          item.amountLabel(l10n),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    EnergyDisplay.formatWithUnit(context, item.nutrition.kcal),
                  ),
                ],
              ),
            const Divider(height: Dimens.spacing8),
            Text(
              nutritionLabel(context, idea.nutrition),
              style: theme.textTheme.labelLarge,
            ),
            Text(
              l10n.ideasAfter(
                leftLabel(
                  l10n,
                  after.kcal,
                  (kcal) => EnergyDisplay.formatWithUnit(context, kcal),
                ),
                leftLabel(
                  l10n,
                  after.protein,
                  (grams) => l10n.ideasGrams('${grams.round()}'),
                ),
              ),
              style: theme.textTheme.bodySmall,
            ),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              overflowAlignment: OverflowBarAlignment.end,
              spacing: Dimens.spacing8,
              children: [
                if (onReplace != null || onAdd == null)
                  Semantics(
                    identifier: 'idea-replace-$number',
                    child: TextButton.icon(
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(l10n.ideasReplace),
                      onPressed: onReplace,
                    ),
                  ),
                Semantics(
                  identifier: 'idea-add-$number',
                  child: FilledButton(
                    onPressed: onAdd,
                    child: Text(l10n.ideasAdd(meal.label(context))),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
