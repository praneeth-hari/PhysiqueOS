// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:opennutritracker/physiqueos/features/diet/domain/dairy_words.dart';

import 'catalog_builder.dart';

/// USDA nutrient number → catalog key. USDA's units are already the app's.
/// The survey files name a nutrient by this number, SR Legacy by an id that
/// `nutrient.csv` maps to it.
const _nutrients = <String, String>{
  '208': 'energy_kcal_100',
  '203': 'proteins_100',
  '205': 'carbohydrates_100',
  '204': 'fat_100',
  '269': 'sugars_100',
  '291': 'fiber_100',
  '606': 'saturated_fat_100',
  '645': 'monounsaturated_fat_100',
  '646': 'polyunsaturated_fat_100',
  '605': 'trans_fat_100',
  '601': 'cholesterol_100',
  '307': 'sodium_100',
  '306': 'potassium_100',
  '304': 'magnesium_100',
  '301': 'calcium_100',
  '303': 'iron_100',
  '309': 'zinc_100',
  '305': 'phosphorus_100',
  '320': 'vitamin_a_100',
  '401': 'vitamin_c_100',
  '328': 'vitamin_d_100',
  '415': 'vitamin_b6_100',
  '418': 'vitamin_b12_100',
  '406': 'niacin_100',
};

/// The survey's own default amount. It is a weight, not a measure, so it only
/// says which of the other portions comes first.
const _defaultPortion = 'Quantity not specified';

/// Portions that are not household measures, or are not one serving.
final _notAPortion = RegExp(
  r'^[\d/.]+ (fl )?oz\b|\b(guideline|surface inch|cubic inch|ounces?|lb|pounds?|kg|nfs'
  r'|yields?|package|container|can)\b',
  caseSensitive: false,
);

/// The foods of [selection] (`foods.json`) from USDA FoodData Central's CSV
/// downloads. [archives] maps a source, such as `fdc_survey`, to its zip.
///
/// A selected food names the USDA description it was reviewed under, so a
/// wrong or changed code fails here instead of shipping another food.
List<SourceFood> readUsda(
  Map<String, List<int>> archives,
  List<Map<String, dynamic>> selection,
) => [
  for (final MapEntry(key: source, value: zip) in archives.entries)
    ..._readRelease(source, zip, [
      for (final food in selection)
        if (food['source'] == source) food,
    ]),
  for (final food in selection)
    if (!archives.containsKey(food['source']))
      throw FormatException('no release for ${food['source']}'),
];

List<SourceFood> _readRelease(
  String source,
  List<int> zip,
  List<Map<String, dynamic>> selection,
) {
  final archive = ZipDecoder().decodeBytes(zip);
  Iterable<Map<String, String>> table(String name) {
    // The zips differ in whether they have a folder at the top.
    final file = archive.files
        .where((f) => f.isFile && f.name.split('/').last == name)
        .firstOrNull;
    return file == null ? const [] : readCsv(utf8.decode(file.content));
  }

  final codes = {for (final food in selection) food['code'] as String};
  final described = {
    for (final row in table('food.csv')) row['fdc_id']!: row['description']!,
  };
  final numberOf = {
    for (final row in table('nutrient.csv')) row['id']!: row['nutrient_nbr']!,
  };
  final nutrients = <String, Map<String, double>>{};
  for (final row in table('food_nutrient.csv')) {
    final code = row['fdc_id'];
    if (!codes.contains(code)) continue;
    final id = row['nutrient_id']!;
    final key = _nutrients[numberOf[id] ?? id];
    final amount = double.tryParse(row['amount'] ?? '');
    if (key != null && amount != null) (nutrients[code!] ??= {})[key] = amount;
  }

  final unitOf = {
    for (final row in table('measure_unit.csv')) row['id']!: row['name']!,
  };
  final portions = <String, List<(int, SourcePortion)>>{};
  for (final row in table('food_portion.csv')) {
    final code = row['fdc_id'];
    final grams = double.tryParse(row['gram_weight'] ?? '');
    if (!codes.contains(code) || grams == null || grams <= 0) continue;
    (portions[code!] ??= []).add((
      int.tryParse(row['seq_num'] ?? '') ?? 0,
      SourcePortion(_portionLabel(row, unitOf), grams),
    ));
  }

  // A survey dish lists its ingredients; one that is itself a survey food is
  // named by its food code, so its own ingredients count too.
  final foodCodes = {
    for (final row in table('survey_fndds_food.csv'))
      row['food_code']!: row['fdc_id']!,
  };
  final ingredients = <String, List<Map<String, String>>>{};
  for (final row in table('input_food.csv')) {
    (ingredients[row['fdc_id']!] ??= []).add(row);
  }
  bool hasDairy(String code, String name, [Set<String> seen = const {}]) =>
      (dairyFromWords(name) ?? false) ||
      (ingredients[code] ?? const []).any((row) {
        final text = row['sr_description'] ?? '';
        final inner = foodCodes[row['sr_code']];
        return inner == null || seen.contains(inner)
            ? dairyFromWords(text) ?? false
            : hasDairy(inner, text, {...seen, code});
      });

  return [
    for (final food in selection)
      if (food case {'code': final String code, 'usda': final String usda})
        if (described[code]?.trim() != usda)
          throw FormatException(
            '$source $code is "${described[code]}", not "$usda"',
          )
        else
          SourceFood(
            source: source,
            code: code,
            name: food['name'] as String,
            state: food['state'] as String,
            dairy: hasDairy(code, usda),
            nutrients: {
              // In one order, whatever order the release has them in.
              for (final key in _nutrients.values) key: ?nutrients[code]?[key],
            },
            portions: _portions(
              portions[code] ?? const [],
              '$source $code',
              food['serving'] as String?,
            ),
            aliases: (food['aliases'] as List? ?? const []).cast<String>(),
          ),
  ];
}

/// The survey writes a whole label; SR Legacy an amount, a unit and a note.
String _portionLabel(Map<String, String> row, Map<String, String> unitOf) {
  final description = row['portion_description'] ?? '';
  if (description.isNotEmpty) {
    return description.replaceAll(', NS as to form', '');
  }
  final amount = row['amount'] ?? '1';
  final unit = unitOf[row['measure_unit_id']];
  return [
    const {'0.25': '1/4', '0.33': '1/3', '0.5': '1/2'}[amount] ??
        amount.replaceFirst(RegExp(r'\.0+$'), ''),
    if (unit != null && unit != 'undetermined') unit,
    row['modifier'] ?? '',
  ].join(' ').replaceAll(RegExp(' +'), ' ').trim();
}

/// The household portions in [all], with [serving] first, or else USDA's usual
/// one. [food] names the food in an error.
List<SourcePortion> _portions(
  List<(int, SourcePortion)> all,
  String food,
  String? serving,
) {
  final ordered = [...all]..sort((a, b) => a.$1.compareTo(b.$1));
  final usual = ordered
      .where((p) => p.$2.label == _defaultPortion)
      .firstOrNull
      ?.$2
      .grams;
  final labels = <String>{};
  final kept = [
    for (final (_, portion) in ordered)
      if (portion.label != _defaultPortion &&
          !_notAPortion.hasMatch(portion.label) &&
          // Only a number: nothing says what it counts.
          portion.label.contains(RegExp('[A-Za-z]')) &&
          labels.add(portion.label))
        portion,
  ];
  final first = kept.indexWhere(
    (p) => serving == null ? p.grams == usual : p.label == serving,
  );
  if (serving != null && first < 0) {
    throw FormatException('$food has no portion "$serving"');
  }
  if (first > 0) kept.insert(0, kept.removeAt(first));
  return kept;
}

/// The rows of [text], a CSV with a header row, keyed by column.
Iterable<Map<String, String>> readCsv(String text) sync* {
  List<String>? header;
  for (final row in _csvRows(text)) {
    if (header == null) {
      header = row;
    } else {
      yield {
        for (final (i, column) in header.indexed)
          if (i < row.length) column: row[i],
      };
    }
  }
}

Iterable<List<String>> _csvRows(String text) sync* {
  final field = StringBuffer();
  var row = <String>[];
  var quoted = false;
  for (var i = 0; i < text.length; i++) {
    final char = text[i];
    if (quoted) {
      if (char != '"') {
        field.write(char);
      } else if (i + 1 < text.length && text[i + 1] == '"') {
        field.write('"');
        i++;
      } else {
        quoted = false;
      }
    } else if (char == '"') {
      quoted = true;
    } else if (char == ',' || char == '\n') {
      row.add('$field');
      field.clear();
      if (char == '\n') {
        yield row;
        row = [];
      }
    } else if (char != '\r') {
      field.write(char);
    }
  }
  if (field.isNotEmpty || row.isNotEmpty) yield row..add('$field');
}
