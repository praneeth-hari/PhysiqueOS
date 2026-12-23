// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/utils/energy_unit_provider.dart';
import 'package:opennutritracker/physiqueos/features/home/calories_card.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';
import 'package:provider/provider.dart';

import '../../physique_app.dart';

final _l10n = physiqueStringsFor(const Locale('en'));

void main() {
  Future<void> show(
    WidgetTester tester, {
    double left = 1500,
    double burned = 0,
    double textScale = 1,
    EnergyUnitProvider? unit,
  }) async {
    tester.view
      ..physicalSize = const Size(320, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => unit ?? EnergyUnitProvider(),
        child: physiqueApp(
          textScale: textScale,
          Scaffold(
            body: ListView(
              children: [
                CaloriesCard(
                  kcalGoal: 2000,
                  kcalLeft: left,
                  kcalEaten: 2000 - left,
                  kcalBurned: burned,
                  protein: (eaten: 60, goal: 140),
                  carbs: (eaten: 100, goal: 250),
                  fat: (eaten: 20, goal: 0),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('shows what is left, what was eaten and the macros', (
    tester,
  ) async {
    await show(tester);
    expect(find.text('1,500'), findsOneWidget);
    expect(find.text('kcal left'), findsOneWidget);
    expect(find.text(_l10n.todayEaten('500', '2,000 kcal')), findsOneWidget);
    expect(find.text(_l10n.todayMacro('60', '140')), findsOneWidget);
  });

  testWidgets('says when it was too much, and what was burned', (tester) async {
    await show(tester, left: -250, burned: 300);
    expect(find.text('250'), findsOneWidget);
    expect(find.text('kcal too much'), findsOneWidget);
    expect(find.textContaining(_l10n.todayBurned('300')), findsOneWidget);
  });

  testWidgets('activity before the first meal leaves no more than the goal', (
    tester,
  ) async {
    await show(tester, left: 2300);
    expect(find.text('2,000'), findsOneWidget);
  });

  testWidgets('fits a small phone at twice the text size', (tester) async {
    await show(tester, burned: 300, textScale: 2);
    expect(tester.takeException(), isNull);
  });
}
