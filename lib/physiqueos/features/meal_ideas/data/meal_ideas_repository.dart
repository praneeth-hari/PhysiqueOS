// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/store/json_records.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/domain/idea_foods.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/domain/meal_ideas.dart';

/// [eats] is null until the user answers.
typedef MealIdeaPreferences = ({Eats? eats, Set<Pantry> pantry});

/// The active profile's answers for the meal ideas.
class MealIdeasRepository {
  static const backupFileName = 'physiqueos/meal_ideas.json';
  static const _id = 'preferences';

  final JsonRecords<MealIdeaPreferences> _preferences;

  MealIdeasRepository(PhysiqueStore store)
    : _preferences = JsonRecords(
        store,
        prefix: 'mealIdeas',
        fromJson: (_, json) => (
          eats: Eats.values.asNameMap()[json['eats']],
          pantry: {
            for (final name in json['pantry'] as List<dynamic>? ?? const [])
              ?Pantry.values.firstWhereOrNull((item) => item.name == name),
          },
        ),
        toJson: (record) => {
          'eats': ?record.eats?.name,
          'pantry': [for (final item in record.pantry) item.name],
        },
      );

  RecordsBackupContributor get backup =>
      RecordsBackupContributor(backupFileName, [_preferences]);

  Future<MealIdeaPreferences> get() async =>
      await _preferences.get(_id) ?? (eats: null, pantry: const <Pantry>{});

  Future<void> save(
    MealIdeaPreferences preferences, {
    ProfileStamp? startedOn,
  }) => _preferences.put(_id, preferences, startedOn: startedOn).orThrow;
}
