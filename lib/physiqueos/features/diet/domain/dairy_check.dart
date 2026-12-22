// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';

/// Whether a food has dairy, as far as the app knows. Never a guarantee.
enum DairyStatus {
  contains,
  mayContain,
  likelyFree,
  unknown;

  static DairyStatus? byName(Object? name) =>
      values.firstWhereOrNull((status) => status.name == name);
}

/// Where a [DairyStatus] comes from, most trusted first.
enum DairySource { user, catalog, openFoodFacts, name, none }

typedef DairyCheck = ({DairyStatus status, DairySource source});

/// What Open Food Facts' tags for [product] say, or null when they say too
/// little: its lists are filled in by volunteers, so a missing allergen means
/// nothing by itself.
DairyStatus? dairyFromOffProduct(Map<String, dynamic> product) {
  Set<Object?> tags(String key) => {...?(product[key] as List<dynamic>?)};
  final ingredients = tags('ingredients_tags');
  if (tags('allergens_tags').contains('en:milk') ||
      ingredients.contains('en:milk') ||
      ingredients.contains('en:dairy')) {
    return DairyStatus.contains;
  }
  if (tags('traces_tags').contains('en:milk')) return DairyStatus.mayContain;
  if (tags('ingredients_analysis_tags').contains('en:vegan')) {
    return DairyStatus.likelyFree;
  }
  // Every ingredient was recognised, and none of them is dairy.
  if (ingredients.isNotEmpty && product['unknown_ingredients_n'] == 0) {
    return DairyStatus.likelyFree;
  }
  return null;
}
