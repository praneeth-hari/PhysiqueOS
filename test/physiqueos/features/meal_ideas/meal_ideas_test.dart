// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/physiqueos/features/indian_food/data/offline_catalog_food_data_source.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/domain/idea_foods.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/domain/meal_ideas.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/domain/nutrition.dart';

/// The catalog as it is bundled.
final bundledCatalog = OfflineCatalog.parse(
  File(offlineCatalogAsset).readAsStringSync(),
);

const _breakfast = IntakeTypeEntity.breakfast;
const _lunch = IntakeTypeEntity.lunch;
const _snack = IntakeTypeEntity.snack;
const _dinner = IntakeTypeEntity.dinner;

const _goal = Nutrition(kcal: 2200, protein: 140, carbs: 250, fat: 65);
const _shares = {_breakfast: 30, _lunch: 40, _snack: 10, _dinner: 20};

void main() {
  final foods = {
    for (final food in bundledCatalog.foods)
      food.foodId!: MealEntity.fromSpFood(food),
  };

  List<MealIdea> ideas({
    IntakeTypeEntity meal = _dinner,
    Nutrition left = const Nutrition(
      kcal: 700,
      protein: 60,
      carbs: 80,
      fat: 22,
    ),
    Nutrition? budget,
    Eats eats = Eats.everything,
    Set<Pantry> pantry = const {},
    Map<int, MealEntity>? catalog,
    bool Function(MealEntity)? isAvoided,
  }) => mealIdeas(
    meal: meal,
    budget: budget ?? left,
    left: left,
    goal: _goal,
    catalog: catalog ?? foods,
    eats: eats,
    pantry: pantry,
    isAvoided: isAvoided,
  );

  Set<IdeaFood> foodsOf(List<MealIdea> ideas) => {
    for (final idea in ideas)
      for (final item in idea.items) item.food,
  };

  group('what is left', () {
    test('is the goal without what was eaten, and negative when over', () {
      const day = DayNutrition(
        goal: _goal,
        eaten: Nutrition(kcal: 2300, protein: 100, carbs: 260, fat: 65),
      );
      expect(
        (day.left.kcal, day.left.protein, day.left.carbs, day.left.fat),
        (-100, 40, -10, 0),
      );
    });

    Nutrition budget(
      IntakeTypeEntity meal, {
      Nutrition eaten = Nutrition.zero,
      Set<IntakeTypeEntity> logged = const {},
      Map<IntakeTypeEntity, int> shares = _shares,
      Nutrition goal = _goal,
    }) => budgetFor(
      meal,
      DayNutrition(goal: goal, eaten: eaten),
      shares: shares,
      logged: logged,
    );

    test('is shared with the meals still to come', () {
      expect(budget(_breakfast).kcal, closeTo(660, 1e-9));
      expect(budget(_breakfast).protein, closeTo(42, 1e-9));
      // Snack and dinner keep 30 of the 70 shares.
      const eaten = Nutrition(kcal: 660, protein: 42, carbs: 75, fat: 20);
      expect(
        budget(_lunch, eaten: eaten, logged: {_breakfast}).kcal,
        closeTo(1540 * 40 / 70, 1e-9),
      );
      // Dinner was logged early.
      expect(
        budget(
          _snack,
          eaten: const Nutrition(kcal: 1900, protein: 90, carbs: 200, fat: 50),
          logged: {_breakfast, _lunch, _dinner},
        ).kcal,
        300,
      );
    });

    test('is not all for one meal after a day without food', () {
      expect(budget(_dinner).kcal, closeTo(2200 * 0.45, 1e-9));
      expect(budget(_snack, shares: {_snack: 100}).kcal, closeTo(440, 1e-9));
    });

    test('follows a change of the goal', () {
      final training = budget(_breakfast, goal: _goal * 1.2);
      expect(training.kcal, closeTo(660 * 1.2, 1e-9));
    });

    test('stays usable without shares', () {
      expect(budget(_lunch, shares: const {}).kcal, greaterThan(0));
    });
  });

  group('the catalog', () {
    test('has every food of the ideas, with values and a portion', () {
      for (final food in ideaFoods) {
        final meal = foods[food.id];
        expect(meal, isNotNull, reason: '${food.id}');
        expect(IdeaItem.perGram(meal!), isNotNull, reason: meal.name);
        final portion = meal.servingSize ?? '';
        switch (food.unit) {
          case IdeaUnit.cup:
            expect(portion, startsWith('1 cup'), reason: meal.name);
          case IdeaUnit.tablespoon:
            expect(portion, startsWith('1 tablespoon'), reason: meal.name);
          case IdeaUnit.piece || IdeaUnit.scoop:
            expect(meal.servingQuantity, greaterThan(0), reason: meal.name);
            expect(portion, isNot(startsWith('1 cup')), reason: meal.name);
          case IdeaUnit.gram:
            expect(food.gramsPerUnit, 1, reason: meal.name);
          case IdeaUnit.teaspoon:
            final portions = bundledCatalog.portions[food.id]!;
            expect(
              portions.singleWhere((p) => p.label == '1 tsp').gramWeight,
              food.gramsPerUnit,
            );
        }
      }
    });

    test('has foods of the right kind', () {
      const meat = ['chicken', 'fish', 'mutton', 'carp', 'prawn', 'tuna'];
      for (final food in ideaFoods) {
        final name = foods[food.id]!.name!.toLowerCase();
        expect(
          food.kind == FoodKind.meat,
          meat.any(name.contains),
          reason: name,
        );
        expect(
          food.kind == FoodKind.egg,
          RegExp(r'\b(egg|omelette)\b').hasMatch(name),
          reason: name,
        );
        if (food.pantry case final pantry?) {
          expect(pantry.kind, food.kind, reason: name);
        }
      }
    });

    test('has soya chunks with the values USDA gives', () {
      final soya = foods[910000255]!;
      expect(soya.name, startsWith('Soya chunks'));
      expect(soya.nutriments.energyKcal100, 366);
      expect(soya.nutriments.proteins100, 51.1);
      expect(bundledCatalog.dairy[910000255], isFalse);
    });
  });

  group('ideas', () {
    test('have the values of the catalog and nothing else', () {
      for (final idea in ideas()) {
        var kcal = 0.0;
        for (final item in idea.items) {
          final row = foods[item.food.id]!;
          expect(item.meal, same(row));
          kcal += row.nutriments.energyKcal100! / 100 * item.grams;
        }
        expect(idea.nutrition.kcal, closeTo(kcal, 1e-6));
      }
    });

    test('never have more calories than are left', () {
      for (final kcal in [50.0, 120.0, 300.0, 700.0, 1500.0]) {
        for (final meal in IntakeTypeEntity.values) {
          final left = _goal * (kcal / _goal.kcal);
          for (final idea in ideas(meal: meal, left: left)) {
            expect(idea.nutrition.kcal, lessThanOrEqualTo(kcal));
          }
        }
      }
    });

    test('exist for every meal and diet of an ordinary day', () {
      for (final eats in Eats.values) {
        for (final meal in IntakeTypeEntity.values) {
          expect(
            ideas(meal: meal, eats: eats).length,
            greaterThan(3),
            reason: '$eats $meal',
          );
        }
      }
    });

    test('are none when the calories are used up', () {
      for (final kcal in [-200.0, 0.0, 49.0]) {
        expect(
          ideas(
            left: Nutrition(kcal: kcal, protein: 60, carbs: 20, fat: 5),
            budget: const Nutrition(kcal: 300, protein: 60, carbs: 20, fat: 5),
          ),
          isEmpty,
        );
      }
    });

    test('put protein first when that is what is missing', () {
      final first = ideas(eats: Eats.vegetarian).first;
      expect(first.nutrition.protein, greaterThan(30));
    });

    test('avoid fat when none is left', () {
      final first = ideas(
        left: const Nutrition(kcal: 600, protein: 40, carbs: 100, fat: 3),
      ).first;
      expect(first.nutrition.fat, lessThan(5));
    });

    test('start with different main foods', () {
      final top = ideas(eats: Eats.vegetarian).take(3).toList();
      final mains = {
        for (final idea in top)
          (idea.items.toList()..sort(
                (a, b) => b.nutrition.protein.compareTo(a.nutrition.protein),
              ))
              .first
              .food
              .id,
      };
      expect(mains, hasLength(3));
    });

    test('keep to what the user eats', () {
      final kinds = {
        for (final eats in Eats.values)
          eats: {
            for (final meal in IntakeTypeEntity.values)
              ...foodsOf(ideas(meal: meal, eats: eats)).map((f) => f.kind),
          },
      };
      expect(kinds[Eats.vegetarian], {FoodKind.vegetarian});
      expect(kinds[Eats.eggs], {FoodKind.vegetarian, FoodKind.egg});
      expect(kinds[Eats.everything], FoodKind.values.toSet());
    });

    test('keep to what is at home', () {
      const pantry = {Pantry.roti, Pantry.soya};
      final found = ideas(pantry: pantry);
      expect(found, isNotEmpty);
      for (final food in foodsOf(found)) {
        expect(food.pantry, anyOf(isNull, isIn(pantry)));
      }
      expect(ideas(pantry: {Pantry.fruit}), isEmpty);
    });

    test('leave out what is avoided', () {
      bool dairy(MealEntity meal) =>
          bundledCatalog.dairy[int.parse(meal.code!)]!;
      for (final meal in IntakeTypeEntity.values) {
        final found = ideas(meal: meal, isAvoided: dairy);
        expect(found, isNotEmpty);
        for (final idea in found) {
          expect(idea.items.any((item) => dairy(item.meal)), isFalse);
        }
      }
    });

    test('leave out foods that are missing or have no values', () {
      final soya = foods[910000255]!;
      final without = {...foods}..remove(910000001);
      without[910000255] = MealEntity(
        code: soya.code,
        name: soya.name,
        url: null,
        mealQuantity: null,
        mealUnit: 'g',
        servingQuantity: null,
        servingUnit: 'g',
        servingSize: null,
        nutriments: MealEntity.empty().nutriments,
        source: soya.source,
      );
      final used = {
        for (final food in foodsOf(ideas(catalog: without))) food.id,
      };
      expect(used, isNotEmpty);
      expect(used, isNot(contains(910000001)));
      expect(used, isNot(contains(910000255)));
      expect(ideas(catalog: const {}), isEmpty);
    });
  });
}
