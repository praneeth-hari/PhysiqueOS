// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'catalog_checks.dart';

class SourcePortion {
  final String label;
  final double grams;

  const SourcePortion(this.label, this.grams);
}

/// One selected food, in the catalog's units per 100 g.
class SourceFood {
  final String source;
  final String code;
  final String name;

  /// One of [catalogStates].
  final String state;
  final bool dairy;
  final Map<String, double> nutrients;

  /// Household portions, the usual one first.
  final List<SourcePortion> portions;
  final List<String> aliases;

  const SourceFood({
    required this.source,
    required this.code,
    required this.name,
    required this.state,
    required this.dairy,
    required this.nutrients,
    this.portions = const [],
    this.aliases = const [],
  });
}

class CatalogBuild {
  final Map<String, dynamic> catalog;

  /// The full lock file, old lines first and unchanged.
  final String lock;

  const CatalogBuild(this.catalog, this.lock);
}

/// Builds the catalog and its ID lock.
///
/// [release] is `release.json`. [searchWords] are groups of spellings and
/// names that mean the same thing. Every food was selected on purpose, so one
/// with values that cannot be right fails the build.
CatalogBuild buildCatalog({
  required Map<String, dynamic> release,
  required List<SourceFood> foods,
  required List<List<String>> searchWords,
  required String lock,
}) {
  if ({for (final f in foods) (f.source, f.code)}.length != foods.length) {
    throw const FormatException('a food is selected twice');
  }
  final wrong = [
    for (final food in foods)
      for (final problem in nutrientProblems(food.nutrients))
        '${food.source} ${food.code} (${food.name}) $problem',
  ];
  if (wrong.isNotEmpty) throw FormatException(wrong.join('\n'));

  final locked = {
    for (final entry in parseLock(lock)) (entry.source, entry.code): entry.id,
  };
  var nextId = locked.values.fold(
    catalogMinId,
    (max, id) => id > max ? id : max,
  );
  final added = <String>[];
  final rows = <Map<String, dynamic>>[];

  for (final food in foods) {
    final name = _tidy(food.name);
    final id = locked[(food.source, food.code)] ?? ++nextId;
    if (!locked.containsKey((food.source, food.code))) {
      added.add('$id ${food.source} ${food.code}');
    }
    final usual = food.portions.firstOrNull;
    rows.add({
      'food_id': id,
      'source': food.source,
      'source_code': food.code,
      'name': name,
      'state': food.state,
      'dairy': food.dairy,
      for (final MapEntry(:key, :value) in food.nutrients.entries)
        key: _round(value),
      // Upstream's detail screen takes the default serving from these; the
      // meal resolver reads `portions`.
      if (usual != null) ...{
        'serving_size': usual.label,
        'serving_gram_weight': usual.grams,
      },
      'aliases': [...food.aliases, ...searchAliases(name, searchWords)],
      'portions': [
        for (final portion in food.portions)
          {'label': portion.label, 'gram_weight': portion.grams},
      ],
    });
  }

  return CatalogBuild({
    'format': catalogFormat,
    'version': release['version'],
    'source': {
      for (final key in catalogSourceFields) key: release[key],
      'url': release['url'],
    },
    'foods': rows,
  }, added.isEmpty ? lock : '${lock.trimRight()}\n${added.join('\n')}\n');
}

/// The other ways to write [name], from the groups in [searchWords].
///
/// One alias per other spelling, so typing it matches from the start of the
/// name; and, when several words have other spellings, one alias holding all
/// of them, so any mix matches (search needs every word in a single alias).
List<String> searchAliases(String name, List<List<String>> searchWords) {
  final text = normalizeWords(name);
  final aliases = <String>{};
  final all = <String>{};
  var groups = 0;
  for (final group in searchWords) {
    final words = [for (final word in group) normalizeWords(word)];
    final present = words.where((w) => ' $text '.contains(' $w ')).toList();
    if (present.isEmpty) continue;
    groups++;
    for (final word in words.where((w) => !present.contains(w))) {
      aliases.add(
        ' $text '.replaceFirst(' ${present.first} ', ' $word ').trim(),
      );
      all.add(word);
    }
  }
  if (groups > 1 && all.isNotEmpty) aliases.add('$text ${all.join(' ')}');
  return aliases.toList();
}

/// The same normalisation the app's search applies to names and queries.
String normalizeWords(String text) =>
    text.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

String _tidy(String name) => name
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAll('( ', '(')
    .replaceAll(' )', ')')
    .trim();

num _round(double value) => double.parse(value.toStringAsFixed(3));
