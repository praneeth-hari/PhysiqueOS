// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:opennutritracker/physiqueos/features/indian_food/data/offline_catalog_food_data_source.dart';

/// Energy and macros of something eaten. Null is not known.
typedef Nutrition = ({
  double? kcal,
  double? protein,
  double? carbs,
  double? fat,
});

/// A part of a meal, as the plan writes it: "45 g almonds".
class Ingredient {
  final String text;

  /// The number in front, and what it counts: "g", "tsp", or "" for pieces.
  final double amount;
  final String unit;

  /// The food in plain words, without how it is prepared: "peanut".
  final Set<String> words;
  final bool? isRaw;

  const Ingredient._({
    required this.text,
    required this.amount,
    required this.unit,
    required this.words,
    required this.isRaw,
  });

  static final _number = RegExp(
    r'(?:\d+(?:[.,]\d+)?|[¼½¾⅓⅔])(?:\s*[¼½¾⅓⅔])?'
    r'(?:\s*[–—-]\s*\d+(?:[.,]\d+)?)?',
  );

  /// The same food, [to] much of it, written where the old amount stood.
  Ingredient withAmount(double to) {
    if (to == amount) return this;
    final written = to == to.roundToDouble() ? '${to.round()}' : '$to';
    return Ingredient._(
      text: text.replaceFirst(_number, written),
      amount: to,
      unit: unit,
      words: words,
      isRaw: isRaw,
    );
  }

  /// Whether [other] is this food, in this or another amount.
  bool isSameFood(Ingredient other) =>
      text.replaceFirst(_number, '#') == other.text.replaceFirst(_number, '#');
}

/// A meal of a plan taken apart by its commas and plus signs.
class MealIngredients {
  /// What stands before the first one: "Shake: ".
  final String prefix;

  /// Empty unless there are two or more with an amount.
  final List<Ingredient> all;

  const MealIngredients._(this.prefix, this.all);

  static const _fractions = {
    '¼': 0.25,
    '½': 0.5,
    '¾': 0.75,
    '⅓': 1 / 3,
    '⅔': 2 / 3,
  };
  static const _preparations = {
    'air', 'baked', 'boiled', 'chopped', 'cold', 'cooked', 'dry', 'fresh', //
    'fried', 'grilled', 'hot', 'large', 'medium', 'plain', 'raw', 'ripe',
    'roasted', 'skinless', 'sliced', 'small', 'soaked', 'steamed', 'whole',
  };
  static const _cooked = {
    'baked', 'boiled', 'cooked', 'fried', 'grilled', 'roasted', 'steamed', //
  };

  static final _amount = RegExp(
    r'^((?:[a-z-]+\s+){0,2}?)[~≈]?\s*'
    r'(\d+(?:[.,]\d+)?|[¼½¾⅓⅔])\s*([¼½¾⅓⅔])?'
    r'(?:\s*[–—-]\s*(\d+(?:[.,]\d+)?))?\s*'
    r'(kg|g|ml|l|tsp|teaspoons?|tbsp|tablespoons?|cups?|scoops?)?\b\s*(.*)$',
    caseSensitive: false,
    dotAll: true,
  );

  factory MealIngredients.of(String name) {
    final read = MealIngredients._parse(name);
    return read.all.length < 2 ? const MealIngredients._('', []) : read;
  }

  /// Also a single one, as in the name of a meal most of which was left out.
  factory MealIngredients._parse(String name) {
    final label = RegExp(r'^[^,+;(\d]{1,30}:\s+').matchAsPrefix(name);
    final prefix = label?[0] ?? '';
    final ingredients = <Ingredient>[];
    for (final (part, joint) in _split(name.substring(prefix.length))) {
      final ingredient = _read(part);
      if (ingredient != null) {
        ingredients.add(ingredient);
      } else if (ingredients.isEmpty) {
        // Starts with something that has no amount: not a list we can read.
        return const MealIngredients._('', []);
      } else {
        // More about the one before it: "180 g pumpkin, baked".
        final last = ingredients.removeLast();
        ingredients.add(
          Ingredient._(
            text: '${last.text}$joint$part',
            amount: last.amount,
            unit: last.unit,
            words: last.words,
            isRaw: last.isRaw,
          ),
        );
      }
    }
    return MealIngredients._(prefix, ingredients);
  }

  /// The ingredients of [name], however few.
  static List<Ingredient> partsOf(String name) =>
      MealIngredients._parse(name).all;

  /// The meal's name when only [eaten] of it was.
  String nameOf(Iterable<Ingredient> eaten) =>
      '$prefix${eaten.map((ingredient) => ingredient.text).join(', ')}';

  /// The parts between commas and plus signs that are not in brackets, each
  /// with what stands before it.
  static List<(String, String)> _split(String text) {
    final parts = <(String, String)>[];
    var depth = 0, start = 0;
    var joint = '';
    void add(int end) {
      final part = text.substring(start, end).trim();
      if (part.isNotEmpty) parts.add((part, joint));
    }

    for (var i = 0; i < text.length; i++) {
      final sign = text[i];
      if (sign == '(') depth++;
      if (sign == ')' && depth > 0) depth--;
      final isDecimal =
          sign == ',' &&
          i + 1 < text.length &&
          text[i + 1].contains(RegExp(r'\d'));
      if (depth > 0 || isDecimal || !',;+'.contains(sign)) continue;
      add(i);
      joint = sign == '+' ? ' + ' : '$sign ';
      start = i + 1;
    }
    add(text.length);
    return parts;
  }

  static Ingredient? _read(String part) {
    final match = _amount.firstMatch(part);
    if (match == null) return null;
    final before = _wordsIn(match[1]!);
    // "stir 2 cups tea" is what to do, not what to eat.
    if (!before.every(_preparations.contains)) return null;
    double number(String text) =>
        _fractions[text] ?? double.parse(text.replaceFirst(',', '.'));
    final from = number(match[2]!) + (_fractions[match[3]] ?? 0);
    final amount = switch (match[4]) {
      final to? => (from + number(to)) / 2,
      null => from,
    };
    final food = match[6]!
        .replaceAll(RegExp(r'\([^)]*\)?'), ' ')
        .split(RegExp(r'\b(?:in|with|or|and|for)\b', caseSensitive: false))
        .first;
    final all = [...before, ..._wordsIn(food)];
    final words = {
      for (final word in all)
        if (!_preparations.contains(word) && word != 'of') singular(word),
    };
    if (words.isEmpty) return null;
    final brackets = _wordsIn(part);
    return Ingredient._(
      text: part,
      amount: amount,
      unit: _unitOf(match[5]),
      words: words,
      isRaw: all.contains('raw')
          ? true
          : all.any(_cooked.contains)
          ? false
          : brackets.contains('raw')
          ? true
          : null,
    );
  }

  static List<String> _wordsIn(String text) => [
    for (final match in RegExp('[a-z]+').allMatches(text.toLowerCase()))
      match[0]!,
  ];

  static String _unitOf(String? unit) => switch (unit?.toLowerCase()) {
    null => '',
    final u when u.startsWith('teasp') => 'tsp',
    final u when u.startsWith('tablesp') => 'tbsp',
    final u when u.startsWith('cup') => 'cup',
    final u when u.startsWith('scoop') => 'scoop',
    final u => u,
  };

  /// Whether [part] is in [name], a name made by [nameOf] or the whole one.
  bool isIn(String name, Ingredient part) =>
      name.startsWith(prefix) &&
      ', ${name.substring(prefix.length)}, '.contains(', ${part.text}, ');

  static String singular(String word) => word.endsWith('oes')
      ? word.substring(0, word.length - 2)
      : word.length > 3 && word.endsWith('s') && !word.endsWith('ss')
      ? word.substring(0, word.length - 1)
      : word;
}

/// The energy and macros of ingredients, from the app's food database only.
class IngredientValues {
  final OfflineCatalog catalog;

  const IngredientValues(this.catalog);

  /// Other words for a food of the catalog.
  static const _same = {
    'french bean': 'green bean',
    'oil': 'sunflower oil',
    'curd': 'dahi',
    'chapatti': 'chapati',
  };

  /// Dishes, which an ingredient is not unless it says so.
  static const _dishes = {
    'biryani', 'curry', 'porridge', 'pudding', 'omelette', 'juice', //
    'powder', 'flour', 'butter', 'oil', 'bar', 'chip',
  };

  /// The food [ingredient] most likely is, with the values of its amount.
  /// Null when the database has no such food, or no weight for the amount.
  ({String food, Nutrition values})? of(Ingredient ingredient) {
    final spelled = ingredient.words.join(' ');
    final words = (_same[spelled] ?? spelled).split(' ').toSet();
    final found = [
      for (final food in catalog.foods)
        if (_distance(food.name ?? '', words, ingredient.isRaw) case final d?)
          (food: food, distance: d),
    ];
    // The first of the best: the catalog lists the usual ones first.
    final best = minBy(found, (match) => match.distance)?.food;
    if (best == null || best.energyKcal100 == null) return null;
    final grams = _gramsOf(ingredient, best.foodId!, words);
    if (grams == null) return null;
    double? part(double? per100) =>
        per100 == null ? null : per100 * grams / 100;
    return (
      food: best.name!,
      values: (
        kcal: part(best.energyKcal100),
        protein: part(best.proteins100),
        carbs: part(best.carbohydrates100),
        fat: part(best.fat100),
      ),
    );
  }

  /// How far the food called [name] is from [words], or null when it is
  /// another food.
  static int? _distance(String name, Set<String> words, bool? isRaw) {
    final all = _wordsOf(name);
    final head = name.split(',').first;
    final names = [
      // "Roti / Chapati" and "Spinach (palak)" have two names each.
      for (final part in head.split(RegExp('[/()]')))
        if (part.trim().isNotEmpty) _wordsOf(part),
    ];
    int? least;
    for (final own in names) {
      if (!own.containsAll(words)) continue;
      final more = own.difference(words);
      if (more.length > 1 || more.any(_dishes.contains)) continue;
      if (least == null || more.length < least) least = more.length;
    }
    if (least == null) return null;
    final nameIsRaw = all.contains('raw')
        ? true
        : all.any(MealIngredients._cooked.contains)
        ? false
        : null;
    // Weighed as they come, unless the plan says cooked.
    final wrongState = nameIsRaw != null && nameIsRaw != (isRaw ?? true);
    final hasOil = name.contains('with oil');
    return least * 4 + (wrongState ? 2 : 0) + (hasOil ? 1 : 0);
  }

  static Set<String> _wordsOf(String text) => {
    for (final word in MealIngredients._wordsIn(text))
      MealIngredients.singular(word),
  };

  double? _gramsOf(Ingredient ingredient, int id, Set<String> words) {
    double? portion(bool Function(String label) isIt) => catalog.portions[id]
        ?.firstWhereOrNull((portion) => isIt(portion.label.toLowerCase()))
        ?.gramWeight;
    final one = switch (ingredient.unit) {
      'g' => 1.0,
      'kg' => 1000.0,
      'tsp' => portion((label) => label.startsWith('1 tsp')),
      'tbsp' => portion(
        (label) => label.startsWith('1 tbsp') || label.startsWith('1 tablesp'),
      ),
      'cup' => portion((label) => label.startsWith('1 cup')),
      '' =>
        portion((label) => _wordsOf(label).containsAll(words)) ??
            portion(
              (label) => RegExp(
                r'^1 (?:medium|regular|whole|piece)\b(?!/)',
              ).hasMatch(label),
            ),
      _ => null,
    };
    return one == null ? null : one * ingredient.amount;
  }
}

extension NutritionLess on Nutrition {
  /// With [parts] on top.
  Nutrition plus(Iterable<Nutrition> parts) {
    double? sum(double? all, double? Function(Nutrition) of) =>
        all == null ? null : all + parts.map((part) => of(part) ?? 0).sum;
    return (
      kcal: sum(kcal, (part) => part.kcal),
      protein: sum(protein, (part) => part.protein),
      carbs: sum(carbs, (part) => part.carbs),
      fat: sum(fat, (part) => part.fat),
    );
  }

  /// Never below zero: the plan's numbers and the database's are not the same
  /// ones.
  Nutrition less(Iterable<Nutrition> parts) {
    double? rest(double? all, double? Function(Nutrition) of) => all == null
        ? null
        : (all - parts.map((part) => of(part) ?? 0).sum).clamp(0, all);
    return (
      kcal: rest(kcal, (part) => part.kcal),
      protein: rest(protein, (part) => part.protein),
      carbs: rest(carbs, (part) => part.carbs),
      fat: rest(fat, (part) => part.fat),
    );
  }
}
