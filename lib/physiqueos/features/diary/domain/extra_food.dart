// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:opennutritracker/physiqueos/features/diary/domain/ingredients.dart';
import 'package:opennutritracker/physiqueos/features/indian_food/data/offline_catalog_food_data_source.dart';

/// A food of the app's database eaten on top of a plan's meal, by weight.
class ExtraFood {
  final String name;
  final double grams;
  final Nutrition per100;

  const ExtraFood(this.name, this.grams, this.per100);

  /// [name] without the signs that part the foods of a meal's name.
  static String plainName(String name) =>
      name.replaceAll(RegExp(r'\s*[,;+]\s*'), ' · ');

  /// The catalog's foods that can be counted, by their [name] here.
  static Map<String, ExtraFood> allOf(OfflineCatalog catalog) => {
    for (final food in catalog.foods)
      if ((food.name, food.energyKcal100) case (final name?, final kcal?))
        plainName(name): ExtraFood(plainName(name), 100, (
          kcal: kcal,
          protein: food.proteins100,
          carbs: food.carbohydrates100,
          fat: food.fat100,
        )),
  };

  ExtraFood withGrams(double grams) => ExtraFood(name, grams, per100);

  /// As it stands in the meal's name: "150 g Banana".
  String get text =>
      '${grams == grams.roundToDouble() ? grams.round() : grams} g $name';

  Nutrition get values {
    double? part(double? of100) => of100 == null ? null : of100 * grams / 100;
    return (
      kcal: part(per100.kcal),
      protein: part(per100.protein),
      carbs: part(per100.carbs),
      fat: part(per100.fat),
    );
  }

  static final _written = RegExp(r'^(\d+(?:\.\d+)?) g (.+)$');

  /// The extras a meal's [mealName] holds. A plan writes its own foods in its
  /// own words, not as the database names them.
  static List<ExtraFood> listIn(String mealName, OfflineCatalog catalog) {
    final all = allOf(catalog);
    return mealName
        .split(', ')
        .map((part) {
          final match = _written.firstMatch(part);
          if (match == null) return null;
          return all[match[2]]?.withGrams(double.parse(match[1]!));
        })
        .nonNulls
        .toList();
  }
}
