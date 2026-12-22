// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/widgets.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/domain/idea_foods.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/domain/meal_ideas.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/domain/nutrition.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

extension EatsLabel on Eats {
  String label(PhysiqueStrings l10n) => switch (this) {
    Eats.everything => l10n.ideasEatsEverything,
    Eats.eggs => l10n.ideasEatsEggs,
    Eats.vegetarian => l10n.ideasEatsVegetarian,
  };
}

extension PantryLabel on Pantry {
  String label(PhysiqueStrings l10n) => switch (this) {
    Pantry.roti => l10n.ideasPantryRoti,
    Pantry.rice => l10n.ideasPantryRice,
    Pantry.dal => l10n.ideasPantryDal,
    Pantry.beans => l10n.ideasPantryBeans,
    Pantry.paneer => l10n.ideasPantryPaneer,
    Pantry.curd => l10n.ideasPantryCurd,
    Pantry.milk => l10n.ideasPantryMilk,
    Pantry.eggs => l10n.ideasPantryEggs,
    Pantry.chicken => l10n.ideasPantryChicken,
    Pantry.mutton => l10n.ideasPantryMutton,
    Pantry.fish => l10n.ideasPantryFish,
    Pantry.soya => l10n.ideasPantrySoya,
    Pantry.idliDosa => l10n.ideasPantryIdliDosa,
    Pantry.oats => l10n.ideasPantryOats,
    Pantry.vegetables => l10n.ideasPantryVegetables,
    Pantry.fruit => l10n.ideasPantryFruit,
    Pantry.nuts => l10n.ideasPantryNuts,
    Pantry.whey => l10n.ideasPantryWhey,
  };
}

extension IdeaItemLabel on IdeaItem {
  /// "1½ cups · 270 g"
  String amountLabel(PhysiqueStrings l10n) {
    final weight = l10n.ideasGrams('${grams.round()}');
    final whole = amount.floor();
    final number =
        '${whole == 0 && amount > 0 ? '' : whole}${amount > whole ? '½' : ''}';
    final count = amount.ceil();
    final household = switch (food.unit) {
      IdeaUnit.gram => null,
      IdeaUnit.piece => l10n.ideasPiece(count, number),
      IdeaUnit.cup => l10n.ideasCup(count, number),
      IdeaUnit.teaspoon => l10n.ideasTeaspoon(count, number),
      IdeaUnit.tablespoon => l10n.ideasTablespoon(count, number),
      IdeaUnit.scoop => l10n.ideasScoop(count, number),
    };
    return [?household, weight].join(' · ');
  }
}

/// "540 kcal · 32 g protein · 60 g carbs · 12 g fat"
String nutritionLabel(BuildContext context, Nutrition nutrition) =>
    physiqueStringsOf(context).ideasTotal(
      EnergyDisplay.formatWithUnit(context, nutrition.kcal),
      '${nutrition.protein.round()}',
      '${nutrition.carbs.round()}',
      '${nutrition.fat.round()}',
    );

/// "540 kcal left" or "120 kcal over"
String leftLabel(
  PhysiqueStrings l10n,
  double left,
  String Function(double) format,
) => left.round() < 0
    ? l10n.ideasOver(format(-left))
    : l10n.ideasLeftOf(format(left));
