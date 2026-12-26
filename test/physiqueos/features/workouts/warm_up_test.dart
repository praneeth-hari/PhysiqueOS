// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/warm_up.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/routine_card.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

void main() {
  test('the warm-up fits the muscles, between cardio and lighter sets', () {
    final moves = warmUpFor([Muscle.quads, Muscle.calves]);
    expect(moves.first, RoutineMove.cardio);
    expect(moves.last, RoutineMove.lighterSets);
    expect(moves, contains(RoutineMove.legSwings));
    expect(moves, contains(RoutineMove.ankleCircles));
    expect(moves, isNot(contains(RoutineMove.armCircles)));
    expect(moves.length, lessThanOrEqualTo(6));
    expect(warmUpFor([]), [RoutineMove.cardio, RoutineMove.lighterSets]);
  });

  test('one stretch for each muscle, none twice', () {
    expect(stretchesFor([Muscle.chest, Muscle.sideDelts, Muscle.rearDelts]), [
      RoutineMove.chestStretch,
      RoutineMove.shoulderStretch,
    ]);
    expect(stretchesFor(Muscle.values).length, 5);
    expect(stretchesFor([]), isEmpty);
  });

  testWidgets('every move has a name, and ticking it counts', (tester) async {
    tester.view.physicalSize = const Size(412, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: RoutineCard(
              sessionId: 'test',
              isWarmUp: true,
              moves: RoutineMove.values,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Warm up'));
    await tester.pumpAndSettle();
    final l10n = physiqueStringsOf(tester.element(find.byType(RoutineCard)));
    for (final move in RoutineMove.values) {
      expect(l10n.routineMove(move.name), isNot(move.name));
    }
    await tester.tap(find.text('5 minutes of light cardio'));
    await tester.pumpAndSettle();
    expect(find.text('1 of ${RoutineMove.values.length} done'), findsOneWidget);
  });
}
