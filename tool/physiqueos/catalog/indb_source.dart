// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'catalog_builder.dart';

/// INDB column → catalog key and the factor to the app's unit. Only columns
/// that mean the same thing are taken: INDB has free sugars, not total
/// sugars, and no vitamin B12 or trans fat, so those stay unknown.
const _nutrients = <String, (String, double)>{
  'energy_kcal': ('energy_kcal_100', 1),
  'protein_g': ('proteins_100', 1),
  'carb_g': ('carbohydrates_100', 1),
  'fat_g': ('fat_100', 1),
  'fibre_g': ('fiber_100', 1),
  'sfa_mg': ('saturated_fat_100', 0.001),
  'mufa_mg': ('monounsaturated_fat_100', 0.001),
  'pufa_mg': ('polyunsaturated_fat_100', 0.001),
  'cholesterol_mg': ('cholesterol_100', 1),
  'sodium_mg': ('sodium_100', 1),
  'potassium_mg': ('potassium_100', 1),
  'magnesium_mg': ('magnesium_100', 1),
  'calcium_mg': ('calcium_100', 1),
  'iron_mg': ('iron_100', 1),
  'zinc_mg': ('zinc_100', 1),
  'phosphorus_mg': ('phosphorus_100', 1),
  'vita_ug': ('vitamin_a_100', 1),
  'vitc_mg': ('vitamin_c_100', 1),
  'vitb6_mg': ('vitamin_b6_100', 1),
  'vitb3_mg': ('niacin_100', 1),
};

/// Grams of oil in one unit, as INDB's recipes measure it.
const _oilGrams = <String, double>{
  'g': 1,
  'ml': 1,
  'tsp': 4,
  'tbsp': 13.5,
  'c': 240,
  'cup': 240,
};

/// Oil and fat ingredient codes start with this letter.
const _oilCodePrefix = 'T';

/// One oil entry this large is nearly always frying oil, which INDB counts
/// as fully eaten.
const _fryingOilGrams = 100.0;

/// A portion heavier than this is a whole dish, not a serving.
const _maxPortionGrams = 450.0;

/// A "piece" heavier than this is a full serving that INDB calls a piece.
const _maxPieceGrams = 150.0;

/// Containers and whole dishes, which say nothing about one serving, and
/// units that are not household measures.
final _notAPortion = RegExp(r'\b(jar|dish|pie|mould|meringue|ml|gm)\b');

final _notDairy = RegExp(
  r'(coconut|soya?|almond|groundnut|peanut) (milk|curd|butter|cream)'
  r'|butter (bean|fruit)|cream of tartar',
);
final _dairy = RegExp(
  r'\b(milk|curd|dahi|yogh?urt|paneer|cheese|ghee|butter|buttermilk|cream'
  r'|khoa|khoya|mawa|whey|lassi|chh?en?a)\b',
);

/// INDB's recipes: [foods] is `INDB.xlsx`, [ingredients] is `recipes.xlsx`.
/// Every INDB row is a dish as eaten, so every state is `prepared`.
List<SourceFood> readIndb(
  List<Map<String, String>> foods,
  List<Map<String, String>> ingredients,
) {
  final fryingOil = <String>{};
  final dairy = <String>{};
  final known = <String>{};
  for (final row in ingredients) {
    final recipe = row['recipe_code'];
    if (recipe == null) continue;
    known.add(recipe);
    // Both the recipe's own words and the matched food are read, because
    // either can be the vague one ("Refined flour" / "Ghee").
    for (final column in ['ingredient_name_org', 'food_name']) {
      final name = (row[column] ?? '').toLowerCase();
      if (_dairy.hasMatch(name.replaceAll(_notDairy, ' '))) dairy.add(recipe);
    }
    final amount = double.tryParse(row['amount'] ?? '');
    final grams = _oilGrams[row['unit']?.toLowerCase()];
    if ((row['food_code'] ?? '').startsWith(_oilCodePrefix) &&
        amount != null &&
        grams != null &&
        amount * grams >= _fryingOilGrams) {
      fryingOil.add(recipe);
    }
  }

  return [
    for (final row in foods)
      if (row['food_code'] case final code?)
        SourceFood(
          code: code,
          name: row['food_name'] ?? '',
          state: 'prepared',
          dairy: dairy.contains(code),
          nutrients: {
            for (final MapEntry(key: column, value: (key, factor))
                in _nutrients.entries)
              if (double.tryParse(row[column] ?? '') case final value?)
                key: value * factor,
          },
          portion: _portion(row),
          problems: [
            if (!known.contains(code)) 'has no ingredient list',
            if (fryingOil.contains(code)) 'counts frying oil as eaten',
          ],
        ),
  ];
}

/// INDB gives a serving's energy but not its weight; the weight follows from
/// the energy per 100 g.
SourcePortion? _portion(Map<String, String> row) {
  final unit = row['servings_unit'];
  final perServing = double.tryParse(row['unit_serving_energy_kcal'] ?? '');
  final per100 = double.tryParse(row['energy_kcal'] ?? '');
  if (unit == null || perServing == null || per100 == null || per100 <= 0) {
    return null;
  }
  final grams = (perServing / per100 * 100).roundToDouble();
  final max = unit.contains('piece') ? _maxPieceGrams : _maxPortionGrams;
  if (grams < 1 || grams > max || _notAPortion.hasMatch(unit)) return null;
  return SourcePortion('1 $unit', grams);
}
