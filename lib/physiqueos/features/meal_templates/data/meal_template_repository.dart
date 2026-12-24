// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/store/json_records.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/meal_template.dart';

/// The active profile's meal templates.
class MealTemplateRepository {
  static const backupFileName = 'physiqueos/meal_templates.json';

  final JsonRecords<MealTemplate> _templates;

  /// By day, the meals of the plan the user took out of it.
  final JsonRecords<Set<String>> _leftOut;

  MealTemplateRepository(PhysiqueStore store)
    : _templates = JsonRecords(
        store,
        prefix: 'mealTemplate',
        fromJson: MealTemplate.fromJson,
        toJson: (template) => template.toJson(),
      ),
      _leftOut = JsonRecords(
        store,
        prefix: 'mealsLeftOut',
        fromJson: (_, json) => {...(json['meals'] as List).cast<String>()},
        toJson: (meals) => {'meals': meals.toList()},
      );

  /// With the photos: the meal a template was made from may be gone.
  RecordsBackupContributor get backup => RecordsBackupContributor(
    backupFileName,
    [_templates, _leftOut],
    photos: () async => [
      for (final template in await getAll())
        for (final item in template.items) ?item.meal.localImagePath,
    ],
  );

  /// By name.
  Future<List<MealTemplate>> getAll() async => (await _templates.getAll())
      .values
      .sortedBy((template) => template.name.toLowerCase());

  Future<void> save(MealTemplate template, {ProfileStamp? startedOn}) =>
      _templates.put(template.id, template, startedOn: startedOn).orThrow;

  Future<void> delete(String id, {ProfileStamp? startedOn}) =>
      _templates.delete(id, startedOn: startedOn).orThrow;

  /// The place of [item] in a plan: the same meal can be in it twice.
  static String slotOf(TemplateItem item) =>
      '${item.meal.code ?? item.meal.name}|${item.when ?? ''}';

  /// The [slotOf] each meal the user took out of [day], a day label.
  Future<Set<String>> leftOutOn(
    DateTime day, {
    ProfileStamp? startedOn,
  }) async => await _leftOut.get(_keyOf(day), startedOn: startedOn) ?? const {};

  Future<void> setLeftOut(
    DateTime day,
    Set<String> meals, {
    ProfileStamp? startedOn,
  }) =>
      (meals.isEmpty
              ? _leftOut.delete(_keyOf(day), startedOn: startedOn)
              : _leftOut.put(_keyOf(day), meals, startedOn: startedOn))
          .orThrow;

  static String _keyOf(DateTime day) => DayBoundaryCalc.dayKeyOf(day, null);
}
