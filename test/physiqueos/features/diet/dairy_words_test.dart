// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/physiqueos/features/diet/domain/dairy_check.dart';
import 'package:opennutritracker/physiqueos/features/diet/domain/dairy_words.dart';

void main() {
  for (final MapEntry(key: name, value: expected) in <String, bool?>{
    'Palak Paneer': true,
    'Whole milk 3.5%': true,
    'Masala dahi': true,
    'Lactose-free milk': true,
    'Vollmilch': true,
    'Käse': true,
    'Greek yoghurt': true,
    'Milk chocolate with peanut butter': true,
    'Butter chicken': true,
    'New York cheesecake': true,
    'Double cheeseburger': true,
    'Gulab jamun': true,
    'Kalakand': true,
    'Mishti doi': true,
    'Dairy whitener': true,
    'Vegan cheesecake': false,
    // The fruit, not the sweet.
    'Jamun': null,
    'Coconut milk': null,
    'Creamy peanut butter': null,
    'Soy milk': null,
    'Butter beans': null,
    'Butternut squash': null,
    'Tofu paneer': null,
    'Soybean curd': null,
    'Cream of wheat': null,
    'Cream of mushroom soup': true,
    'Buttercup lettuce': null,
    'Chena (elephant foot yam)': null,
    // These often have casein.
    'Non-dairy creamer': null,
    'Vegan butter': false,
    'Dairy-free ice cream': false,
    'Rice': null,
    '': null,
  }.entries) {
    test('"$name" → $expected', () => expect(dairyFromWords(name), expected));
  }

  group('Open Food Facts tags', () {
    test('milk as an allergen or ingredient', () {
      expect(
        dairyFromOffProduct({
          'allergens_tags': ['en:gluten', 'en:milk'],
          'ingredients_analysis_tags': ['en:vegan'],
        }),
        DairyStatus.contains,
      );
      expect(
        dairyFromOffProduct({
          'ingredients_tags': ['en:cheese', 'en:dairy'],
        }),
        DairyStatus.contains,
      );
    });

    test('traces only', () {
      expect(
        dairyFromOffProduct({
          'allergens_tags': <String>[],
          'traces_tags': ['en:milk'],
          'ingredients_analysis_tags': ['en:vegan'],
        }),
        DairyStatus.mayContain,
      );
    });

    test('no milk among ingredients that were all recognised', () {
      expect(
        dairyFromOffProduct({
          'ingredients_tags': ['en:oat', 'en:water'],
          'unknown_ingredients_n': 0,
        }),
        DairyStatus.likelyFree,
      );
      expect(
        dairyFromOffProduct({
          'ingredients_analysis_tags': ['en:vegan'],
        }),
        DairyStatus.likelyFree,
      );
    });

    test('an empty or half-read list says nothing', () {
      expect(dairyFromOffProduct({}), isNull);
      expect(dairyFromOffProduct({'allergens_tags': <String>[]}), isNull);
      expect(
        dairyFromOffProduct({
          'ingredients_tags': ['en:oat', 'xx:molkenpulver'],
          'unknown_ingredients_n': 1,
        }),
        isNull,
      );
      expect(
        dairyFromOffProduct({
          'ingredients_tags': ['en:oat'],
        }),
        isNull,
      );
    });
  });
}
