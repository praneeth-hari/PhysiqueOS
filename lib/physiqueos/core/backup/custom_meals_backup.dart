// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:archive/archive.dart';
import 'package:opennutritracker/core/data/data_source/custom_meal_data_source.dart';
import 'package:opennutritracker/core/data/dbo/meal_dbo.dart';
import 'package:opennutritracker/core/utils/off_micronutrient_repair.dart';
import 'package:opennutritracker/physiqueos/core/backup/backup_contributor.dart';

/// The foods the user created, which upstream's backup leaves out: it only
/// has the copies in logged meals. Their photos are in upstream's part of the
/// zip already.
///
/// Upserted by upstream's own identity, the barcode or else the name.
class CustomMealsBackupContributor implements BackupContributor {
  static const fileName = 'user_custom_meals.json';

  final CustomMealDataSource _dataSource;

  CustomMealsBackupContributor(this._dataSource);

  @override
  Future<List<ArchiveFile>> exportFiles() async => [
    jsonListFile(fileName, [
      for (final meal in _dataSource.getAllCustomMeals()) meal.toJson(),
    ]),
  ];

  @override
  Future<Future<void> Function()?> prepareImport(Archive archive) async {
    final file = archive.findFile(fileName);
    if (file == null) return null;
    final meals = decodeJsonList(
      file,
      (json) => OffMicronutrientRepair.repairMeal(MealDBO.fromJson(json)),
    );
    return () async {
      for (final meal in meals) {
        await _dataSource.saveCustomMeal(meal);
      }
    };
  }
}
