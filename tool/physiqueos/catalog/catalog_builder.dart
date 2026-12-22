// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'catalog_checks.dart';

class SourcePortion {
  final String label;
  final double grams;

  const SourcePortion(this.label, this.grams);
}

/// One food as a source publishes it, in the catalog's units per 100 g.
class SourceFood {
  final String code;
  final String name;

  /// One of [catalogStates].
  final String state;
  final bool dairy;
  final Map<String, double> nutrients;
  final SourcePortion? portion;

  /// Reasons the source's values cannot be trusted. A food with one is left
  /// out unless its curation says why it may stay.
  final List<String> problems;

  const SourceFood({
    required this.code,
    required this.name,
    required this.state,
    required this.dairy,
    required this.nutrients,
    this.portion,
    this.problems = const [],
  });
}

class CatalogBuild {
  final Map<String, dynamic> catalog;

  /// The full lock file, old lines first and unchanged.
  final String lock;

  /// Source code → why the food was left out.
  final Map<String, String> leftOut;

  const CatalogBuild(this.catalog, this.lock, this.leftOut);
}

/// Builds the catalog and its ID lock.
///
/// [release] is `release.json`. [curation] is keyed by source code:
/// `{"exclude": "why"}`, `{"include": "why"}` (keeps a food despite its
/// problems), and optionally `name`, `aliases`. [searchWords] are groups of
/// spellings and names that mean the same thing.
CatalogBuild buildCatalog({
  required Map<String, dynamic> release,
  required List<SourceFood> foods,
  required Map<String, dynamic> curation,
  required List<List<String>> searchWords,
  required String lock,
}) {
  final source = release['source'] as String;
  final codes = {for (final food in foods) food.code};
  if (codes.length != foods.length) {
    throw const FormatException('the source has a duplicate food code');
  }
  final unknown = curation.keys.where((code) => !codes.contains(code));
  if (unknown.isNotEmpty) {
    // A typo here would silently keep a food that was meant to go.
    throw FormatException(
      'curation names unknown foods: ${unknown.join(', ')}',
    );
  }

  final locked = {
    for (final entry in parseLock(lock)) (entry.source, entry.code): entry.id,
  };
  var nextId = locked.values.fold(
    catalogMinId,
    (max, id) => id > max ? id : max,
  );
  final added = <String>[];
  final leftOut = <String, String>{};
  final rows = <Map<String, dynamic>>[];

  for (final food in [...foods]..sort((a, b) => a.code.compareTo(b.code))) {
    final edit =
        curation[food.code] as Map<String, dynamic>? ??
        const <String, dynamic>{};
    final problems = [
      ...food.problems,
      ...nutrientProblems(food.nutrients),
      if (food.name.trim().isEmpty) 'has no name',
    ];
    if (edit['exclude'] case final String reason) {
      leftOut[food.code] = reason;
      continue;
    }
    if (problems.isNotEmpty && edit['include'] == null) {
      leftOut[food.code] = problems.join('; ');
      continue;
    }

    final name = _tidy(edit['name'] as String? ?? food.name);
    final id = locked[(source, food.code)] ?? ++nextId;
    if (!locked.containsKey((source, food.code))) {
      added.add('$id $source ${food.code}');
    }
    final portion = food.portion;
    rows.add({
      'food_id': id,
      'source': source,
      'source_code': food.code,
      'name': name,
      'state': food.state,
      'dairy': food.dairy,
      for (final MapEntry(:key, :value) in food.nutrients.entries)
        key: _round(value),
      // Upstream's detail screen takes the default serving from these; the
      // meal resolver reads `portions`.
      if (portion != null) ...{
        'serving_size': portion.label,
        'serving_gram_weight': portion.grams,
      },
      'aliases': [
        ...?(edit['aliases'] as List<dynamic>?)?.cast<String>(),
        ...searchAliases(name, searchWords),
      ],
      'portions': [
        if (portion != null)
          {'label': portion.label, 'gram_weight': portion.grams},
      ],
    });
  }

  return CatalogBuild(
    {
      'format': catalogFormat,
      'version': release['version'],
      'source': {
        for (final key in catalogSourceFields) key: release[key],
        'url': release['url'],
      },
      'foods': rows,
    },
    added.isEmpty ? lock : '${lock.trimRight()}\n${added.join('\n')}\n',
    leftOut,
  );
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
