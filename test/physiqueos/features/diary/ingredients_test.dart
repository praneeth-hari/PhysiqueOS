// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/physiqueos/features/diary/domain/ingredients.dart';
import 'package:opennutritracker/physiqueos/features/indian_food/data/offline_catalog_food_data_source.dart';

void main() {
  List<String> parts(String name) => [
    for (final ingredient in MealIngredients.of(name).all) ingredient.text,
  ];

  group('a meal is taken apart', () {
    test('by commas and plus signs, not inside brackets', () {
      expect(
        parts(
          'Bowl: 80 g muesli, cold water, 2 apples + 200 g raw tofu (no salt, '
          'grilled + cooled) + steamed 60 g carrot',
        ),
        [
          // What has no amount belongs to the one before it.
          '80 g muesli, cold water',
          '2 apples',
          '200 g raw tofu (no salt, grilled + cooled)',
          'steamed 60 g carrot',
        ],
      );
    });

    test('and put together again without what was left out', () {
      final meal = MealIngredients.of('Bowl: 80 g muesli, 2 apples + 1 egg');
      expect(meal.nameOf(meal.all), 'Bowl: 80 g muesli, 2 apples, 1 egg');
      expect(
        meal.nameOf([meal.all[0], meal.all[2]]),
        'Bowl: 80 g muesli, 1 egg',
      );
    });

    test('not when it is one food, or says what to do', () {
      for (final name in [
        'Porridge',
        'Black tea, 1 mug, unsweetened',
        'Iced tea: stir 2 cups tea with 3 ice cubes, chill, serve',
        'Rice, dal and curd',
        '',
      ]) {
        expect(parts(name), isEmpty, reason: name);
      }
    });

    test('with the amount and the plain food', () {
      final [a, b, c, d, e] = MealIngredients.of(
        '1½ cups cooked rice, ~100–120 g boiled potatoes, 3 whole eggs, '
        '½ scoop (~15 g) soya powder in 200 ml water, 1.5 tsp oil and pepper',
      ).all;
      expect(
        (a.amount, a.unit, a.words.join(' '), a.isRaw),
        (1.5, 'cup', 'rice', false),
      );
      expect((b.amount, b.unit, b.words.join(' ')), (110, 'g', 'potato'));
      expect(
        (c.amount, c.unit, c.words.join(' '), c.isRaw),
        (3, '', 'egg', null),
      );
      expect(
        (d.amount, d.unit, d.words.join(' ')),
        (0.5, 'scoop', 'soya powder'),
      );
      expect((e.amount, e.unit, e.words.join(' ')), (1.5, 'tsp', 'oil'));
    });
  });

  group('the food database', () {
    final values = IngredientValues(
      OfflineCatalog.parse(File(offlineCatalogAsset).readAsStringSync()),
    );
    ({String food, Nutrition values})? of(String text) =>
        values.of(MealIngredients.of('$text, 1 g salt').all.first);

    for (final (text, food) in [
      ('70 g oats', 'Oats, raw'),
      ('40 g peanuts', 'Peanuts, raw'),
      ('40 g roasted peanuts', 'Peanuts, roasted, unsalted'),
      ('1 banana', 'Banana, raw'),
      ('15 g chia', 'Chia seeds'),
      ('3 boiled eggs', 'Egg, whole, boiled'),
      ('300 g cooked rice', 'Rice, white, cooked'),
      ('90 g rice', 'Rice, white, raw'),
      ('150 g raw chicken', 'Chicken breast, without skin, raw'),
      ('steamed 60 g French beans', 'Green beans, cooked without oil'),
      ('60 g raw cucumber', 'Cucumber, raw'),
      ('170 g potato (scaled raw)', 'Potato (aloo), raw'),
      ('100 g palak', 'Spinach (palak), raw'),
      ('2 chapatis', 'Roti / Chapati'),
      ('3 tsp oil', 'Sunflower oil'),
    ]) {
      test('knows "$text"', () => expect(of(text)?.food, food));
    }

    test('gives the values of the amount', () {
      final oats = values.catalog.foods.firstWhere(
        (food) => food.name == 'Oats, raw',
      );
      expect(
        of('70 g oats')!.values.kcal,
        closeTo(oats.energyKcal100! * .7, .01),
      );
      expect(
        of('3 boiled eggs')!.values.protein,
        closeTo(3 * of('1 boiled egg')!.values.protein!, .01),
      );
    });

    test('says so when it does not have a food or a weight', () {
      for (final text in [
        '30 g pea protein isolate',
        '1 scoop oats',
        '200 ml water',
        '20 g chocolate cake',
        '50 g peanut sauce',
      ]) {
        expect(of(text), isNull, reason: text);
      }
    });
  });

  test('what is taken off never leaves less than nothing', () {
    const meal = (kcal: 100.0, protein: 5.0, carbs: null, fat: 3.0);
    const part = (kcal: 60.0, protein: 7.0, carbs: 4.0, fat: null);
    expect(meal.less([part]), (
      kcal: 40.0,
      protein: 0.0,
      carbs: null,
      fat: 3.0,
    ));
    expect(meal.less(const []), meal);
  });
}
