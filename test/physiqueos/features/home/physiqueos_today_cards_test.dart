// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/physiqueos/features/home/physiqueos_today_cards.dart';

void main() {
  testWidgets('without PhysiqueOS, Today shows only upstream\'s cards', (
    tester,
  ) async {
    late List<Widget> cards;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            cards = physiqueOSTodayCards(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(cards, isEmpty);
  });
}
