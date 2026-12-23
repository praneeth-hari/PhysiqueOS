// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/features/meal_detail/presentation/widgets/meal_detail_macro_nutrients.dart';

import '../../physique_app.dart';

/// Seam S7.
void main() {
  testWidgets('three macros fit a narrow phone with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      physiqueApp(
        Scaffold(
          body: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (final name in ['carbs', 'fat', 'protein'])
                MealDetailMacroNutrients(typeString: name, value: 180.5),
            ],
          ),
        ),
        textScale: 2,
      ),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.text('protein')).right, lessThanOrEqualTo(320));
  });
}
