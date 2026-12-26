// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/warm_up.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/routine_card.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_picture.dart';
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

  testWidgets('without a picture, a move opens a video search', (tester) async {
    final opened = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [S.delegate],
        home: Scaffold(
          body: RoutineCard(
            sessionId: 'video',
            isWarmUp: true,
            moves: const [RoutineMove.armCircles, RoutineMove.lighterSets],
            assets: const {},
            open: (url) async {
              opened.add(url);
              return true;
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Warm up'));
    await tester.pumpAndSettle();
    // Lighter sets have no video.
    expect(find.byIcon(Icons.smart_display_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.smart_display_rounded));

    final url = Uri.parse(opened.single);
    expect(url.host, 'www.youtube.com');
    expect(url.queryParameters['search_query'], startsWith('how to do Arm'));
  });

  testWidgets('a move with a picture shows how it is done', (tester) async {
    const folder = 'assets/physiqueos/exercises';
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: RoutineCard(
            sessionId: 'picture',
            isWarmUp: true,
            moves: [RoutineMove.birdDog],
            assets: {
              '$folder/bird-dog-start.webp',
              '$folder/bird-dog-peak.webp',
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Warm up'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier('warm-up-help-birdDog'));
    await tester.pump(const Duration(seconds: 1));

    final motion = tester.widget<ExerciseMotion>(find.byType(ExerciseMotion));
    expect(motion.pictures, [
      '$folder/bird-dog-start.webp',
      '$folder/bird-dog-peak.webp',
    ]);
  });

  test('every move but the lighter sets has a picture', () {
    final own = {
      for (final file in Directory('assets/physiqueos/moves').listSync())
        file.uri.pathSegments.last,
    };
    for (final move in [
      RoutineMove.armCircles,
      RoutineMove.wallSlides,
      RoutineMove.ankleCircles,
      RoutineMove.bicepsStretch,
    ]) {
      final name = movePictures[move]!;
      expect(
        own.any((file) => file.startsWith('$name-')),
        isTrue,
        reason: name,
      );
    }
    expect(
      RoutineMove.values.where((move) => !movePictures.containsKey(move)),
      [RoutineMove.lighterSets],
    );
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
