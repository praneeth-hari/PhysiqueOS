// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart' show listEquals, mapEquals, setEquals;
import 'package:flutter/material.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/calc/unit_calc.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/core/utils/energy_unit_provider.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/physiqueos/core/presentation/dialogs.dart';
import 'package:opennutritracker/physiqueos/core/presentation/inset_group.dart';
import 'package:opennutritracker/physiqueos/features/add_sheet/add_sheet_frame.dart';
import 'package:opennutritracker/physiqueos/features/diary/domain/day_timeline.dart';
import 'package:opennutritracker/physiqueos/features/diary/domain/extra_food.dart';
import 'package:opennutritracker/physiqueos/features/diary/domain/ingredients.dart';
import 'package:opennutritracker/physiqueos/features/diary/presentation/extra_food_picker.dart';
import 'package:opennutritracker/physiqueos/features/indian_food/data/offline_catalog_food_data_source.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/meal_template.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/data/plan_importer.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/domain/plan_draft.dart';
import 'package:opennutritracker/physiqueos/features/diary/presentation/meal_picture_strip.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/meal_photo_repository.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/add_meal_photo.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';
import 'package:provider/provider.dart';

/// What the user chose in an [EditMealSheet].
sealed class MealEdit {
  const MealEdit();
}

/// To log this, in place of what was logged.
class MealEaten extends MealEdit {
  final TemplateItem item;

  const MealEaten(this.item);
}

/// To ask for another amount of a logged food.
class MealAmount extends MealEdit {
  const MealAmount();
}

class MealRemoved extends MealEdit {
  const MealRemoved();
}

/// Changes one food of a day: which ingredients of a plan's meal were eaten,
/// its numbers, or that it was not eaten at all.
class EditMealSheet extends StatefulWidget {
  final TimelineEntry entry;

  /// The day the meal is of, for its pictures.
  final DateTime day;
  final ProfileStamp stamp;

  const EditMealSheet({
    super.key,
    required this.entry,
    required this.day,
    required this.stamp,
  });

  @override
  State<EditMealSheet> createState() => _EditMealSheetState();
}

class _EditMealSheetState extends State<EditMealSheet> {
  /// All of the meal, also when only a part of it was logged.
  late final MealEntity _whole =
      widget.entry.planned?.meal ?? widget.entry.intake!.meal;

  /// Other foods have more nutrients than a plan gives, which would be lost.
  late final bool _isOfPlan = _whole.mealUnit == '%';
  late final _ingredients = MealIngredients.of(
    _isOfPlan ? _whole.name ?? '' : '',
  );
  late final Set<Ingredient> _eaten;

  /// Ingredients eaten in another amount than the plan's.
  final _amounts = <Ingredient, double>{};

  /// What was eaten on top of the plan's meal.
  final _extras = <ExtraFood>[];
  late Nutrition _numbers;
  int _pictureRevision = 0;
  IngredientValues? _values;

  /// What the sheet opened with.
  late final Set<Ingredient> _eatenBefore;
  late final Nutrition _numbersBefore;
  late final Map<Ingredient, double> _amountsBefore;
  List<String> _extrasBefore = const [];

  bool get _hasChanges =>
      _numbers != _numbersBefore ||
      !setEquals(_eaten, _eatenBefore) ||
      !mapEquals(_amounts, _amountsBefore) ||
      !listEquals(_extraTexts, _extrasBefore);

  List<String> get _extraTexts => [for (final extra in _extras) extra.text];

  /// [part] as it was eaten.
  Ingredient _as(Ingredient part) =>
      part.withAmount(_amounts[part] ?? part.amount);

  List<Ingredient> get _leftOut => [
    for (final part in _ingredients.all)
      if (!_eaten.contains(part)) part,
  ];

  Nutrition get _all => (
    kcal: _whole.nutriments.energyKcal100,
    protein: _whole.nutriments.proteins100,
    carbs: _whole.nutriments.carbohydrates100,
    fat: _whole.nutriments.fat100,
  );

  @override
  void initState() {
    super.initState();
    final intake = widget.entry.intake;
    final name = intake?.meal.name ?? _whole.name;
    _eaten = {if (name == _whole.name) ..._ingredients.all};
    if (name != _whole.name) _readLogged(name ?? '');
    double? logged(double? of100) =>
        of100 == null ? null : of100 * intake!.amount / 100;
    _numbers = intake == null
        ? _all
        : (
            kcal: logged(intake.meal.nutriments.energyKcal100),
            protein: logged(intake.meal.nutriments.proteins100),
            carbs: logged(intake.meal.nutriments.carbohydrates100),
            fat: logged(intake.meal.nutriments.fat100),
          );
    _eatenBefore = {..._eaten};
    _numbersBefore = _numbers;
    _amountsBefore = {..._amounts};
    if (_ingredients.all.isNotEmpty) unawaited(_readValues());
  }

  /// What an earlier edit kept, out of the [name] it gave the meal.
  void _readLogged(String name) {
    for (final logged in MealIngredients.partsOf(name)) {
      final part = _ingredients.all.firstWhereOrNull(
        (part) => !_eaten.contains(part) && part.isSameFood(logged),
      );
      if (part != null) {
        _eaten.add(part);
        if (logged.amount != part.amount) _amounts[part] = logged.amount;
      }
    }
  }

  Future<void> _readValues() async {
    final catalog = await OfflineCatalogFoodDataSource.bundled();
    if (!mounted) return;
    final name = widget.entry.intake?.meal.name;
    setState(() {
      _values = IngredientValues(catalog);
      if (name != null) _extras.addAll(ExtraFood.listIn(name, catalog));
      _extrasBefore = _extraTexts;
    });
  }

  /// The plan's numbers, less what was left of it and with what came on top.
  void _count() {
    final changed = [
      for (final part in _amounts.keys)
        if (_eaten.contains(part) && _values?.of(part) != null) part,
    ];
    _numbers = _all
        .less([
          for (final part in [..._leftOut, ...changed])
            ?_values?.of(part)?.values,
        ])
        .plus([
          for (final part in changed) ?_values?.of(_as(part))?.values,
          for (final extra in _extras) extra.values,
        ]);
  }

  void _toggle(Ingredient part) => setState(() {
    if (!_eaten.remove(part)) _eaten.add(part);
    _count();
  });

  Future<double?> _askAmount(String title, double amount, String unit) async {
    final text = await askForText(
      context,
      title: title,
      initial: amount == amount.roundToDouble()
          ? '${amount.round()}'
          : '$amount',
      suffix: unit,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      isValid: (text) => switch (parseNumber(text)) {
        final number? => number > 0 && number < 10000,
        null => false,
      },
    );
    return text == null || !mounted ? null : parseNumber(text);
  }

  Future<void> _changeAmount(Ingredient part) async {
    final amount = await _askAmount(part.text, _as(part).amount, part.unit);
    if (amount == null) return;
    setState(() {
      amount == part.amount ? _amounts.remove(part) : _amounts[part] = amount;
      _count();
    });
  }

  Future<void> _changeExtra(int index) async {
    final extra = _extras[index];
    final grams = await _askAmount(extra.name, extra.grams, 'g');
    if (grams == null) return;
    setState(() {
      _extras[index] = extra.withGrams(grams);
      _count();
    });
  }

  Future<void> _addExtra(OfflineCatalog catalog) async {
    final extra = await pickExtraFood(context, catalog);
    if (extra == null || !mounted) return;
    final grams = await _askAmount(extra.name, extra.grams, 'g');
    if (grams == null) return;
    setState(() {
      _extras.add(extra.withGrams(grams));
      _count();
    });
  }

  Future<void> _change(
    String title,
    double? value,
    Nutrition Function(double value) change, {
    bool isEnergy = false,
  }) async {
    final isKj = isEnergy && context.read<EnergyUnitProvider>().usesKilojoules;
    final text = await askForText(
      context,
      title: title,
      initial: value == null
          ? ''
          : '${(isKj ? UnitCalc.kcalToKj(value) : value).round()}',
      suffix: isEnergy ? EnergyDisplay.unitLabelStatic(context) : 'g',
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      isValid: (text) => switch (parseNumber(text)) {
        final number? => number >= 0 && number < 100000,
        null => false,
      },
    );
    if (text == null || !mounted) return;
    final number = parseNumber(text)!;
    setState(
      () => _numbers = change(isKj ? UnitCalc.kjToKcal(number) : number),
    );
  }

  void _save() {
    final entry = widget.entry;
    final isWhole = _leftOut.isEmpty && _amounts.isEmpty && _extras.isEmpty;
    final item = isWhole && _numbers == _all && entry.planned != null
        ? entry.planned!
        : PlanImporter.itemOf(
            MealDraft(
              when: entry.planned?.when ?? '',
              type: entry.type,
              food: isWhole
                  ? _whole.name ?? ''
                  : [
                      if (_eaten.isNotEmpty)
                        _ingredients.nameOf([
                          for (final part in _ingredients.all)
                            if (_eaten.contains(part)) _as(part),
                        ]),
                      ..._extraTexts,
                    ].join(', '),
              kcal: _numbers.kcal,
              protein: _numbers.protein,
              carbs: _numbers.carbs,
              fat: _numbers.fat,
            ),
            code: switch (_whole.code) {
              final code? when !code.endsWith(DayTimeline.editedSuffix) =>
                '$code${DayTimeline.editedSuffix}',
              final code => code,
            },
          );
    Navigator.pop(context, MealEaten(item.copyWith(type: entry.type)));
  }

  /// Pictures are kept at once; what else was changed here waits for Save.
  Future<void> _addPicture() async {
    final added = await addMealPhoto(
      context,
      day: widget.day,
      meal: widget.entry.mealKey,
      name: widget.entry.name,
      startedOn: widget.stamp,
    );
    if (added && mounted) setState(() => _pictureRevision++);
  }

  @override
  Widget build(BuildContext context) => AskBeforeLeaving(
    hasChanges: _hasChanges,
    // A sheet that is swiped away does not ask by itself.
    child: GestureDetector(
      onVerticalDragEnd: !_hasChanges
          ? null
          : (drag) {
              if ((drag.primaryVelocity ?? 0) > 0) Navigator.maybePop(context);
            },
      child: _sheet(context),
    ),
  );

  Widget _sheet(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final theme = Theme.of(context);
    final isLogged = widget.entry.isLogged;
    final hasParts = _ingredients.all.isNotEmpty;
    return AddSheetFrame(
      title: l10n.diaryEditTitle,
      footer: !_isOfPlan
          ? null
          : Padding(
              padding: const EdgeInsets.fromLTRB(
                Dimens.spacing16,
                Dimens.spacing12,
                Dimens.spacing16,
                0,
              ),
              child: Semantics(
                identifier: 'diary-edit-save',
                child: FilledButton(
                  onPressed: hasParts && _eaten.isEmpty && _extras.isEmpty
                      ? null
                      : _save,
                  child: Text(
                    isLogged ? l10n.diaryEditSave : l10n.diaryEditLog,
                  ),
                ),
              ),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing20),
            child: Text(
              hasParts ? l10n.diaryEditHelp : _whole.name ?? '?',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          if (hasParts)
            InsetGroup(
              children: [
                for (final (index, part) in _ingredients.all.indexed)
                  _partTile(context, l10n, index, part),
                for (final (index, extra) in _extras.indexed)
                  _extraTile(context, l10n, index, extra),
                Semantics(
                  identifier: 'diary-edit-add',
                  child: ListTile(
                    leading: const Icon(Icons.add_rounded),
                    title: Text(l10n.diaryEditAddFood),
                    onTap: switch (_values) {
                      final values? => () => _addExtra(values.catalog),
                      null => null,
                    },
                  ),
                ),
              ],
            ),
          if (_isOfPlan) _numbersOf(context, l10n),
          if (locator.isRegistered<MealPhotoRepository>())
            MealPictureStrip(
              day: widget.day,
              meal: widget.entry.mealKey,
              stamp: widget.stamp,
              revision: _pictureRevision,
            ),
          InsetGroup(
            children: [
              if (isLogged && !_isOfPlan)
                InsetTile(
                  id: 'diary-edit-amount',
                  icon: Icons.scale_rounded,
                  color: theme.colorScheme.primary,
                  title: l10n.diaryEditAmount,
                  onTap: () => Navigator.pop(context, const MealAmount()),
                ),
              if (locator.isRegistered<MealPhotoRepository>())
                InsetTile(
                  id: 'diary-edit-picture',
                  icon: Icons.add_a_photo_rounded,
                  color: theme.colorScheme.primary,
                  title: l10n.mealPhotoAdd,
                  onTap: () => unawaited(_addPicture()),
                ),
              InsetTile(
                id: 'diary-edit-remove',
                icon: Icons.delete_outline_rounded,
                color: theme.colorScheme.error,
                title: l10n.diaryEditRemove,
                trailing: const SizedBox.shrink(),
                onTap: () => Navigator.pop(context, const MealRemoved()),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _partTile(
    BuildContext context,
    PhysiqueStrings l10n,
    int index,
    Ingredient part,
  ) {
    final theme = Theme.of(context);
    final isEaten = _eaten.contains(part);
    final values = _values;
    return Semantics(
      identifier: 'diary-edit-part-${index + 1}',
      child: CheckboxListTile(
        controlAffinity: ListTileControlAffinity.leading,
        value: isEaten,
        // Not before the values are read, or nothing would be taken off.
        onChanged: values == null ? null : (_) => _toggle(part),
        secondary: Semantics(
          identifier: 'diary-edit-amount-${index + 1}',
          child: IconButton(
            tooltip: l10n.diaryEditAmount,
            icon: const Icon(Icons.edit_rounded),
            onPressed: values == null || !isEaten
                ? null
                : () => _changeAmount(part),
          ),
        ),
        title: Text(
          _as(part).text,
          style: isEaten
              ? null
              : TextStyle(
                  color: theme.colorScheme.onSurfaceVariant,
                  decoration: TextDecoration.lineThrough,
                ),
        ),
        subtitle: values == null
            ? null
            : Text(switch (values.of(_as(part))?.values.kcal) {
                final kcal? => l10n.diaryEditAbout(
                  EnergyDisplay.formatWithUnit(context, kcal),
                ),
                null => l10n.diaryEditUnknown,
              }),
      ),
    );
  }

  Widget _extraTile(
    BuildContext context,
    PhysiqueStrings l10n,
    int index,
    ExtraFood extra,
  ) => Semantics(
    identifier: 'diary-edit-extra-${index + 1}',
    child: CheckboxListTile(
      controlAffinity: ListTileControlAffinity.leading,
      value: true,
      // Unticked, it was not eaten after all.
      onChanged: (_) => setState(() {
        _extras.removeAt(index);
        _count();
      }),
      secondary: Semantics(
        identifier: 'diary-edit-extra-amount-${index + 1}',
        child: IconButton(
          tooltip: l10n.diaryEditAmount,
          icon: const Icon(Icons.edit_rounded),
          onPressed: () => _changeExtra(index),
        ),
      ),
      title: Text(extra.text),
      subtitle: switch (extra.values.kcal) {
        final kcal? => Text(
          l10n.diaryEditAbout(EnergyDisplay.formatWithUnit(context, kcal)),
        ),
        null => null,
      },
    ),
  );

  Widget _numbersOf(BuildContext context, PhysiqueStrings l10n) {
    final theme = Theme.of(context);
    final unknown = [
      for (final part in {..._leftOut, ..._amounts.keys})
        if (_values != null && _values!.of(part) == null) part.text,
    ];
    final energy = _numbers.kcal;
    final n = _numbers;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InsetGroup(
          title: l10n.diaryEditEaten,
          children: [
            LayoutBuilder(
              builder: (context, box) {
                final isLarge = MediaQuery.textScalerOf(context).scale(10) > 13;
                final width = box.maxWidth / (isLarge ? 2 : 4);
                return Wrap(
                  children: [
                    for (final (id, label, value, onTap) in [
                      (
                        'calories',
                        l10n.diaryEditCalories,
                        energy == null
                            ? null
                            : EnergyDisplay.formatWithUnit(context, energy),
                        () => _change(
                          l10n.diaryEditCalories,
                          n.kcal,
                          isEnergy: true,
                          (v) => (
                            kcal: v,
                            protein: n.protein,
                            carbs: n.carbs,
                            fat: n.fat,
                          ),
                        ),
                      ),
                      (
                        'protein',
                        l10n.diaryEditProtein,
                        _grams(n.protein),
                        () => _change(
                          l10n.diaryEditProtein,
                          n.protein,
                          (v) => (
                            kcal: n.kcal,
                            protein: v,
                            carbs: n.carbs,
                            fat: n.fat,
                          ),
                        ),
                      ),
                      (
                        'carbs',
                        l10n.diaryEditCarbs,
                        _grams(n.carbs),
                        () => _change(
                          l10n.diaryEditCarbs,
                          n.carbs,
                          (v) => (
                            kcal: n.kcal,
                            protein: n.protein,
                            carbs: v,
                            fat: n.fat,
                          ),
                        ),
                      ),
                      (
                        'fat',
                        l10n.diaryEditFat,
                        _grams(n.fat),
                        () => _change(
                          l10n.diaryEditFat,
                          n.fat,
                          (v) => (
                            kcal: n.kcal,
                            protein: n.protein,
                            carbs: n.carbs,
                            fat: v,
                          ),
                        ),
                      ),
                    ])
                      SizedBox(
                        width: width,
                        child: Semantics(
                          identifier: 'diary-edit-$id',
                          button: true,
                          child: InkWell(
                            onTap: onTap,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: Dimens.spacing4,
                                vertical: Dimens.spacing12,
                              ),
                              child: Column(
                                spacing: 2,
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      value ?? '–',
                                      style: theme.textTheme.titleMedium,
                                    ),
                                  ),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      label,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Dimens.spacing20,
            Dimens.spacing8,
            Dimens.spacing20,
            0,
          ),
          child: Text(
            unknown.isNotEmpty
                ? l10n.diaryEditStillCounted(unknown.join(', '))
                : _leftOut.isNotEmpty ||
                      _amounts.isNotEmpty ||
                      _extras.isNotEmpty
                ? l10n.diaryEditTakenOff
                : l10n.diaryEditNumbers,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  static String? _grams(double? value) =>
      value == null ? null : '${value.round()} g';
}
