// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:math' as math;

import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/domain/idea_foods.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/domain/nutrition.dart';

/// What the user eats; each allows what the ones after it allow.
enum Eats { everything, eggs, vegetarian }

/// One food of an idea. The values are the catalog's, times [grams].
class IdeaItem {
  final IdeaFood food;
  final MealEntity meal;

  /// In [IdeaFood.unit].
  final double amount;
  final double grams;

  const IdeaItem(this.food, this.meal, this.amount, this.grams);

  Nutrition get nutrition => perGram(meal)! * grams;

  /// Null when the catalog does not have all four values.
  static Nutrition? perGram(MealEntity meal) {
    final values = meal.nutriments;
    return switch ((
      values.energyPerUnit,
      values.proteinsPerUnit,
      values.carbohydratesPerUnit,
      values.fatPerUnit,
    )) {
      (final kcal?, final protein?, final carbs?, final fat?) => Nutrition(
        kcal: kcal,
        protein: protein,
        carbs: carbs,
        fat: fat,
      ),
      _ => null,
    };
  }
}

class MealIdea {
  final List<IdeaItem> items;

  const MealIdea(this.items);

  Nutrition get nutrition =>
      items.fold(Nutrition.zero, (sum, item) => sum + item.nutrition);

  /// The food most of the protein is from.
  int get _main => items
      .reduce((a, b) => b.nutrition.protein > a.nutrition.protein ? b : a)
      .food
      .id;
}

/// The part of what is left that [meal] should take, by the shares the user
/// gives each meal ([shares], as upstream's meal goals). Meals still to come
/// that have nothing logged keep theirs, so breakfast does not use up the day.
Nutrition budgetFor(
  IntakeTypeEntity meal,
  DayNutrition day, {
  required Map<IntakeTypeEntity, int> shares,
  required Set<IntakeTypeEntity> logged,
}) {
  const order = [
    IntakeTypeEntity.breakfast,
    IntakeTypeEntity.lunch,
    IntakeTypeEntity.snack,
    IntakeTypeEntity.dinner,
  ];
  int share(IntakeTypeEntity type) => math.max(0, shares[type] ?? 0);
  final own = share(meal) == 0 ? 10 : share(meal);
  final later = order
      .skip(order.indexOf(meal) + 1)
      .where((type) => !logged.contains(type))
      .fold(0, (sum, type) => sum + share(type));
  final left = day.left;
  final part = left * (own / (own + later));
  // One meal does not make up for a whole day without food.
  final most = day.goal.kcal * (meal == IntakeTypeEntity.snack ? 0.2 : 0.45);
  return part.kcal > most && part.kcal > 0 ? part * (most / part.kcal) : part;
}

/// Less than this left is no room for a meal.
const leastKcalForIdea = 50.0;

/// Ideas for [meal] that fit [budget] and what is [left] of [goal], the best
/// first. Foods missing from [catalog], or without values there, are never
/// suggested.
List<MealIdea> mealIdeas({
  required IntakeTypeEntity meal,
  required Nutrition budget,
  required Nutrition left,
  required Nutrition goal,
  required Map<int, MealEntity> catalog,
  required Eats eats,

  /// What the user has at home; empty for anything.
  Set<Pantry> pantry = const {},
  bool Function(MealEntity meal)? isAvoided,
}) {
  if (left.kcal < leastKcalForIdea || budget.kcal <= 0) return const [];
  bool allows(IdeaFood food) =>
      food.kind.index >= eats.index &&
      (pantry.isEmpty || food.pantry == null || pantry.contains(food.pantry)) &&
      switch (catalog[food.id]) {
        final entry? =>
          IdeaItem.perGram(entry) != null && !(isAvoided?.call(entry) ?? false),
        null => false,
      };

  final mostKcal = math.min(left.kcal, math.max(budget.kcal * 1.15, 100));
  final found = <({MealIdea idea, double score})>[];
  for (final recipe in ideaRecipes) {
    // A small rest of the day is a snack, whatever the meal.
    if (!recipe.meals.contains(meal) &&
        !(budget.kcal < 250 && recipe.meals.contains(IntakeTypeEntity.snack))) {
      continue;
    }
    ({MealIdea idea, double score})? best;
    for (final items in _amounts(recipe.parts, allows, catalog)) {
      if (items.isEmpty) continue;
      final idea = MealIdea(items);
      final nutrition = idea.nutrition;
      if (nutrition.kcal > mostKcal) continue;
      final score = _score(nutrition, budget, left, goal);
      if (best == null || score < best.score - 1e-9) {
        best = (idea: idea, score: score);
      }
    }
    if (best != null) found.add(best);
  }
  found.sort((a, b) => a.score.compareTo(b.score));

  // The best idea of each main food first, so the first few differ.
  final mains = <int>{};
  final firsts = <MealIdea>[], repeats = <MealIdea>[];
  for (final (:idea, score: _) in found) {
    (mains.add(idea._main) ? firsts : repeats).add(idea);
  }
  return [...firsts, ...repeats];
}

/// Every choice of amounts; none when a food the idea needs is not allowed.
Iterable<List<IdeaItem>> _amounts(
  List<IdeaPart> parts,
  bool Function(IdeaFood) allows,
  Map<int, MealEntity> catalog,
) sync* {
  if (parts.isEmpty) {
    yield const [];
    return;
  }
  final part = parts.first;
  final isAllowed = allows(part.food);
  for (final amount in part.amounts) {
    if (amount > 0 && !isAllowed) continue;
    final meal = catalog[part.food.id];
    final gramsPerUnit = part.food.gramsPerUnit ?? meal?.servingQuantity;
    if (amount > 0 && (meal == null || gramsPerUnit == null)) continue;
    for (final rest in _amounts(parts.sublist(1), allows, catalog)) {
      yield [
        if (amount > 0)
          IdeaItem(part.food, meal!, amount, amount * gramsPerUnit!),
        ...rest,
      ];
    }
  }
}

/// Lower is better: near the calories of the budget, with its protein, and
/// without more carbs or fat than are left.
double _score(
  Nutrition idea,
  Nutrition budget,
  Nutrition left,
  Nutrition goal,
) {
  double over(double value, double limit, double of) =>
      math.max(0, value - math.max(0, limit)) / math.max(1, of);
  return (idea.kcal - budget.kcal).abs() / budget.kcal +
      1.2 * over(math.max(0, budget.protein), idea.protein, budget.protein) +
      0.5 * over(idea.carbs, budget.carbs, budget.carbs) +
      0.5 * over(idea.fat, budget.fat, budget.fat) +
      3 * over(idea.carbs, left.carbs, goal.carbs) +
      3 * over(idea.fat, left.fat, goal.fat) +
      over(idea.protein, left.protein, goal.protein);
}
