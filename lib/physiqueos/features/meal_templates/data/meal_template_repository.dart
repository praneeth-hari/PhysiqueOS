// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/store/json_records.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/meal_template.dart';

/// The active profile's meal templates.
class MealTemplateRepository {
  static const backupFileName = 'physiqueos/meal_templates.json';

  final JsonRecords<MealTemplate> _templates;

  MealTemplateRepository(PhysiqueStore store)
    : _templates = JsonRecords(
        store,
        prefix: 'mealTemplate',
        fromJson: MealTemplate.fromJson,
        toJson: (template) => template.toJson(),
      );

  /// With the photos: the meal a template was made from may be gone.
  RecordsBackupContributor get backup => RecordsBackupContributor(
    backupFileName,
    [_templates],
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
}
