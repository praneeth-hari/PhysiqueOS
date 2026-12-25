// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/presentation/widgets/meal_value_unit_text.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/core/utils/id_generator.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/core/utils/navigation_predicates.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/change_order.dart';
import 'package:opennutritracker/physiqueos/core/presentation/dialogs.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/core/presentation/undo.dart';
import 'package:opennutritracker/physiqueos/core/refresh_logged_days.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/data/meal_template_repository.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/log_intakes_usecase.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/meal_template.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/presentation/meal_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// One template: change it, or log it on [day].
class MealTemplateScreen extends StatefulWidget {
  final MealTemplate template;
  final DateTime day;

  const MealTemplateScreen({
    super.key,
    required this.template,
    required this.day,
  });

  static Future<void> open(
    BuildContext context,
    MealTemplate template,
    DateTime day,
  ) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => MealTemplateScreen(template: template, day: day),
    ),
  );

  @override
  State<MealTemplateScreen> createState() => _MealTemplateScreenState();
}

class _MealTemplateScreenState extends State<MealTemplateScreen>
    with OffersUndo {
  final _stamp = ProfileStamp.now();

  /// One per visit, so a second tap or a retry cannot log it twice.
  final _operationId = IdGenerator.getUniqueID();
  late MealTemplate _template = widget.template;
  late IntakeTypeEntity _type =
      _template.items.firstOrNull?.type ?? IntakeTypeEntity.snack;
  bool _logging = false;

  Future<bool> _change(MealTemplate changed) async {
    final saved = await saveOrTell(
      context,
      () => locator<MealTemplateRepository>().save(changed, startedOn: _stamp),
    );
    if (saved && mounted) setState(() => _template = changed);
    return saved;
  }

  Future<void> _rename() async {
    final l10n = physiqueStringsOf(context);
    final name = await askForText(
      context,
      title: l10n.templatesName,
      initial: _template.name,
    );
    if (name != null) await _change(_template.copyWith(name: name));
  }

  Future<void> _delete() async {
    final l10n = physiqueStringsOf(context);
    final sure = await confirmDelete(
      context,
      l10n.templatesDeleteAsk(_template.name),
    );
    if (!sure || !mounted) return;
    final deleted = await saveOrTell(
      context,
      () => locator<MealTemplateRepository>().delete(
        _template.id,
        startedOn: _stamp,
      ),
    );
    if (deleted && mounted) Navigator.pop(context);
  }

  Future<void> _editAmount(int index) async {
    final item = _template.items[index];
    final text = await askForText(
      context,
      title: physiqueStringsOf(context).templatesAmount,
      initial: formatNumber(item.amount),
      suffix: item.meal.mealUnit ?? S.of(context).gramMilliliterUnit,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      isValid: (text) => (parseNumber(text) ?? 0) > 0,
    );
    if (text == null) return;
    await _change(
      _template.copyWith(
        items: [..._template.items]
          ..[index] = item.copyWith(amount: parseNumber(text)),
      ),
    );
  }

  Future<void> _remove(int index) async {
    final item = _template.items[index];
    final removed = await _change(
      _template.copyWith(items: [..._template.items]..removeAt(index)),
    );
    if (!removed || !mounted) return;
    offerUndo(physiqueStringsOf(context).removed(item.meal.name ?? '?'), () {
      // Among the foods as they are by then: another may have been changed.
      final items = [..._template.items];
      items.insert(math.min(index, items.length), item);
      unawaited(_change(_template.copyWith(items: items)));
    });
  }

  /// Within a meal of a day: the page lists the foods by meal.
  Future<void> _reorder() async {
    final items = await changeOrder(
      context,
      _template.items,
      labelOf: (item) => item.meal.name ?? '?',
    );
    if (items != null && mounted) {
      await _change(_template.copyWith(items: items));
    }
  }

  Future<void> _logIt() async {
    final messenger = ScaffoldMessenger.of(context);
    final done = S.of(context).infoAddedIntakeLabel;
    final failed = physiqueStringsOf(context).templatesLogError;
    setState(() => _logging = true);
    var logged = false;
    try {
      logged = await locator<LogIntakesUsecase>().logItems(
        [
          for (final item in _template.items)
            _template.isDay ? item : item.copyWith(type: _type),
        ],
        day: widget.day,
        operationId: _operationId,
        startedOn: _stamp,
      );
    } on Object catch (e, stack) {
      Logger('MealTemplateScreen').severe('Could not log it', e, stack);
    }
    messenger.showSnackBar(SnackBar(content: Text(logged ? done : failed)));
    if (logged) refreshLoggedDays();
    if (!mounted) return;
    if (logged) {
      Navigator.of(
        context,
      ).popUntil(namedRouteOrFirst(NavigationOptions.mainRoute));
    } else {
      setState(() => _logging = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(_template.name),
        actions: [
          if (_template.items.length > 1)
            Semantics(
              identifier: 'meal-template-order',
              child: IconButton(
                tooltip: l10n.changeOrder,
                icon: const Icon(Icons.swap_vert_rounded),
                onPressed: _logging ? null : _reorder,
              ),
            ),
          Semantics(
            identifier: 'meal-template-rename',
            child: IconButton(
              tooltip: l10n.templatesRename,
              icon: const Icon(Icons.edit_rounded),
              onPressed: _logging ? null : _rename,
            ),
          ),
          Semantics(
            identifier: 'meal-template-delete',
            child: IconButton(
              tooltip: l10n.templatesDelete,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: _logging ? null : _delete,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                children: [
                  if (!_template.isDay)
                    Padding(
                      padding: const EdgeInsets.all(Dimens.spacing16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.templatesLogAs, style: text.labelLarge),
                          Wrap(
                            spacing: Dimens.spacing8,
                            children: [
                              for (final type in IntakeTypeEntity.values)
                                Semantics(
                                  identifier: 'meal-template-as-${type.name}',
                                  child: ChoiceChip(
                                    label: Text(type.label(context)),
                                    selected: _type == type,
                                    onSelected: (_) =>
                                        setState(() => _type = type),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  for (final type in IntakeTypeEntity.values)
                    ..._foods(context, l10n, type),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(Dimens.spacing16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    EnergyDisplay.formatWithUnit(context, _template.kcal),
                    style: text.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: Dimens.spacing8),
                  Semantics(
                    identifier: 'meal-template-log',
                    child: FilledButton(
                      onPressed: _logging || _template.items.isEmpty
                          ? null
                          : _logIt,
                      child: Text(
                        l10n.templatesLogFor(dayLabel(context, widget.day)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The foods of [type], under its name in a day template.
  List<Widget> _foods(
    BuildContext context,
    PhysiqueStrings l10n,
    IntakeTypeEntity type,
  ) {
    final foods = [
      for (final (index, item) in _template.items.indexed)
        if (item.type == type) (index, item),
    ];
    return [
      if (_template.isDay && foods.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Dimens.spacing16,
            Dimens.spacing16,
            Dimens.spacing16,
            0,
          ),
          child: Text(
            type.label(context),
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
      for (final (index, item) in foods)
        Semantics(
          identifier: 'meal-template-food-${index + 1}',
          child: ListTile(
            title: Text(item.meal.name ?? '?'),
            subtitle: MealValueUnitText(
              value: item.amount,
              meal: item.meal,
              displayUnit:
                  item.meal.mealUnit ?? S.of(context).gramMilliliterUnit,
              usesImperialUnits: false,
              prefix: '${EnergyDisplay.formatWithUnit(context, item.kcal)} · ',
            ),
            onTap: _logging ? null : () => _editAmount(index),
            trailing: IconButton(
              tooltip: l10n.templatesRemoveFood,
              icon: const Icon(Icons.close_rounded),
              onPressed: _logging || _template.items.length == 1
                  ? null
                  : () => unawaited(_remove(index)),
            ),
          ),
        ),
    ];
  }
}
