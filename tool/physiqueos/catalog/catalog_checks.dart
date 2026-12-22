// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.
//
// The rules a catalog and its ID lock must meet. The builder applies them to
// its own output and CI to the committed files. Pure Dart, no Flutter.

import 'dart:convert';

const catalogFormat = 1;

/// The app refuses ids outside this range (`offlineCatalogMinId`/`MaxId`).
const catalogMinId = 910000000;
const catalogMaxId = 919999999;

const catalogStates = {'raw', 'cooked', 'prepared'};

/// What a catalog with foods must state about its source. `permission` is
/// where the licence was confirmed: the page, or who answered and when.
const catalogSourceFields = [
  'name',
  'release',
  'attribution',
  'changes',
  'licence',
  'licence_url',
  'permission',
];

const _macros = [
  'energy_kcal_100',
  'proteins_100',
  'carbohydrates_100',
  'fat_100',
];

/// The source fields still missing before its foods may ship.
List<String> missingSourceFields(Map<String, dynamic> source) => [
  for (final field in catalogSourceFields)
    if ((source[field] is String ? source[field] as String : '').trim().isEmpty)
      field,
];

/// What is implausible about one food's values per 100 g.
List<String> nutrientProblems(Map<String, num> nutrients) {
  final missing = _macros.where((key) => nutrients[key] == null);
  if (missing.isNotEmpty) return ['has no ${missing.join(', ')}'];
  final [energy, protein, carbs, fat] = [
    for (final key in _macros) nutrients[key]!.toDouble(),
  ];
  final negative = nutrients.entries.where((e) => e.value < 0);
  final fromMacros = 4 * protein + 4 * carbs + 9 * fat;
  final tolerance = energy * 0.2 > 25 ? energy * 0.2 : 25;
  return [
    if (negative.isNotEmpty)
      'has negative ${negative.map((e) => e.key).join(', ')}',
    if (protein + carbs + fat > 101) 'has more than 100 g of macros in 100 g',
    if (energy > 902) 'has more energy than pure fat',
    if ((energy - fromMacros).abs() > tolerance)
      'has energy that does not match its macros',
  ];
}

class LockEntry {
  final int id;
  final String source;
  final String code;

  const LockEntry(this.id, this.source, this.code);
}

/// `<food_id> <source> <source_code>` lines; `#` starts a comment line.
List<LockEntry> parseLock(String lock) => [
  for (final line in _lockLines(lock))
    switch (line.split(RegExp(r'\s+'))) {
      [final id, final source, final code] when int.tryParse(id) != null =>
        LockEntry(int.parse(id), source, code),
      _ => throw FormatException('bad ID lock line: $line'),
    },
];

List<String> _lockLines(String lock) => [
  for (final line in const LineSplitter().convert(lock))
    if (line.trim().isNotEmpty && !line.startsWith('#')) line.trim(),
];

/// A logged food is stored with its id, so [lock] may only gain lines at the
/// end compared with [base], the lock already on the main branch.
List<String> checkLockAppendOnly(String base, String lock) {
  final before = _lockLines(base);
  final after = _lockLines(lock);
  for (var i = 0; i < before.length; i++) {
    if (i >= after.length || after[i] != before[i]) {
      return [
        'catalog_ids.txt is append-only, but "${before[i]}" was changed, '
            'moved or removed',
      ];
    }
  }
  return const [];
}

/// Everything wrong with [catalogJson] and [lock].
List<String> checkCatalog(String catalogJson, String lock) {
  final Map<String, dynamic> catalog;
  final List<LockEntry> locked;
  try {
    catalog = jsonDecode(catalogJson) as Map<String, dynamic>;
    locked = parseLock(lock);
  } on Object catch (e) {
    return ['the food catalog or its ID lock is unreadable: $e'];
  }

  final errors = <String>[];
  if (catalog['format'] != catalogFormat) {
    errors.add('the food catalog is not format $catalogFormat');
  }
  final seenCodes = <String>{};
  var previous = catalogMinId;
  for (final entry in locked) {
    if (entry.id <= previous || entry.id > catalogMaxId) {
      errors.add(
        'catalog_ids.txt: ${entry.id} is out of range or not above the id '
        'before it',
      );
    }
    previous = entry.id;
    if (!seenCodes.add('${entry.source} ${entry.code}')) {
      errors.add('catalog_ids.txt: ${entry.source} ${entry.code} has two ids');
    }
  }

  final foods = (catalog['foods'] as List<dynamic>? ?? const [])
      .cast<Map<String, dynamic>>();
  if (foods.isEmpty) return errors;

  final source = catalog['source'];
  final missing = missingSourceFields(
    source is Map<String, dynamic> ? source : const {},
  );
  if (missing.isNotEmpty) {
    errors.add(
      'the food catalog has foods but does not state its source\'s '
      '${missing.join(', ')}',
    );
  }
  final codeOf = {for (final e in locked) e.id: '${e.source} ${e.code}'};
  final ids = <Object?>{};
  final names = <String>{};
  for (final food in foods) {
    final id = food['food_id'];
    final name = food['name'];
    void error(String text) => errors.add('catalog food $id ($name) $text');

    if (!ids.add(id)) error('is listed twice');
    if (codeOf[id] != '${food['source']} ${food['source_code']}') {
      error('does not match catalog_ids.txt');
    }
    if (name is! String || name.trim().isEmpty) {
      error('has no name');
    } else if (!names.add(name.toLowerCase())) {
      error('has the same name as another food');
    }
    if (!catalogStates.contains(food['state'])) {
      error('has no state (${catalogStates.join(', ')})');
    }
    if (food['dairy'] is! bool) error('does not say whether it has dairy');
    for (final portion in (food['portions'] as List<dynamic>? ?? const [])) {
      final grams = (portion as Map<String, dynamic>)['gram_weight'];
      final label = portion['label'];
      if (grams is! num || grams <= 0 || label is! String || label.isEmpty) {
        error('has a portion without a label or weight');
      }
    }
    if (_macros.any((key) => food[key] is! num)) {
      error('has no energy, protein, carbohydrate or fat');
    }
  }
  return errors;
}
