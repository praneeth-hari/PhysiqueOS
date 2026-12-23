// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/personal_records.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_progress.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/record_widgets.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

import '../../physique_app.dart';
import 'workout_test.dart' show bench, done, plank, pullUp, session;

const _dumbbell = Exercise(
  'dumbbell-bench-press',
  'Dumbbell bench press',
  MuscleGroup.chest,
);

WorkoutSession _on(
  int day,
  Map<Exercise, List<WorkoutSet>> exercises, {
  double? minutes = 45,
}) => session(
  '$day',
  exercises,
  start: DateTime(2026, 9, day, 18),
  minutes: minutes?.round(),
);

void main() {
  final l10n = physiqueStringsFor(const Locale('en'));

  List<(String, RecordKind, double, double, double?)> brief(
    Iterable<NewRecord> records,
  ) => [
    for (final r in records)
      (r.exercise.id, r.kind, r.value, r.previous, r.weightKg),
  ];

  group('repetitions with a weight', () {
    test('are a record when there are too many for the estimate', () {
      final first = _on(1, {
        bench: [done(30, 13), done(50, 5)],
      });
      final second = _on(2, {
        bench: [done(30, 16)],
      });
      expect(brief(newRecords(second, [first, second])), [
        ('bench-press', RecordKind.repetitions, 16.0, 13.0, 30.0),
      ]);
    });

    test('are none with a new weight, or when more was lifted as often', () {
      final first = _on(1, {
        bench: [done(30, 13), done(40, 16)],
      });
      for (final set in [done(35, 20), done(30, 15)]) {
        final second = _on(2, {
          bench: [set],
        });
        expect(newRecords(second, [first, second]), isEmpty);
      }
    });
  });

  test('another kind of bench press beats nothing', () {
    final barbell = _on(1, {
      bench: [done(60, 8)],
    });
    final dumbbell = _on(2, {
      _dumbbell: [done(80, 8)],
    });
    expect(newRecords(dumbbell, [barbell, dumbbell]), isEmpty);
    expect(recordTimeline([barbell, dumbbell]), isEmpty);
  });

  group('the timeline', () {
    final all = [
      _on(1, {
        bench: [done(60, 8)],
        plank: [done(null, 60)],
      }),
      // Only a warm-up, and nothing entered.
      _on(2, {
        bench: [done(90, 5, isWarmUp: true)],
        pullUp: [const WorkoutSet(isDone: true)],
      }),
      _on(3, {
        bench: [done(65, 8)],
        pullUp: [done(null, 6)],
      }),
      _on(5, {
        bench: [done(62.5, 8)],
        plank: [done(null, 75)],
      }),
      _on(7, {
        bench: [done(65, 10)],
        pullUp: [done(null, 8)],
      }),
      _on(9, {
        bench: [done(200, 8)],
      }, minutes: null),
    ];

    test('has each session with the records its own page has', () {
      final timeline = recordTimeline(all.reversed);
      expect(timeline.map((e) => (e.session.id, e.record.kind)), [
        ('7', RecordKind.repetitions),
        ('7', RecordKind.oneRepMax),
        ('5', RecordKind.time),
        ('3', RecordKind.oneRepMax),
        ('3', RecordKind.weight),
      ]);
      for (final session in all.where((s) => s.isFinished)) {
        expect(
          brief([
            for (final event in timeline.reversed)
              if (event.session.id == session.id) event.record,
          ]),
          brief(newRecords(session, all)),
          reason: session.id,
        );
      }
    });

    test('follows a corrected or deleted workout', () {
      final without = [...all]..removeAt(2);
      expect(
        recordTimeline(without)
            .where((e) => e.record.kind == RecordKind.weight)
            .map((e) => (e.session.id, e.record.value, e.record.previous)),
        [('7', 65.0, 62.5), ('5', 62.5, 60.0)],
      );
    });

    test('is empty without workouts', () {
      expect(recordTimeline(const []), isEmpty);
      expect(recordTimeline([_on(1, const {})]), isEmpty);
    });

    test('two sessions at the same time do not beat each other', () {
      final a = session('a', {
        bench: [done(60, 8)],
      });
      final b = session('b', {
        bench: [done(70, 8)],
      });
      expect(recordTimeline([a, b]), isEmpty);
      expect(newRecords(b, [a, b]), isEmpty);
    });

    test('the progression has every session once, oldest first', () {
      expect(
        progressionOf(
          'bench-press',
          RecordKind.weight,
          all.reversed,
        ).map((p) => (p.time.day, p.value, p.isRecord)),
        [(1, 60.0, false), (3, 65.0, true), (5, 62.5, false), (7, 65.0, false)],
      );
      expect(progressionOf('nothing', RecordKind.weight, all), isEmpty);
    });
  });

  testWidgets('pounds show in the labels, and compare like kg', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      physiqueApp(
        Builder(
          builder: (it) {
            context = it;
            return const SizedBox();
          },
        ),
      ),
    );
    final kg = LiftUnit.lb.toKg(66.0);
    final first = _on(1, {
      bench: [done(kg, 13), done(60, 1)],
    });
    // The same weight, after a round trip through the text field.
    final again = LiftUnit.lb.toKg(double.parse(LiftUnit.lb.number(kg)));
    final second = _on(2, {
      bench: [done(again, 14)],
    });
    final [record] = newRecords(second, [first, second]);
    expect(record.label(context, LiftUnit.lb), l10n.recordsRepsWith('66 lbs'));
  });

  group('the progress of an exercise', () {
    Future<void> show(
      WidgetTester tester,
      List<WorkoutSession> sessions, {
      LiftUnit unit = LiftUnit.kg,
      double scale = 1,
      Exercise exercise = bench,
    }) async {
      tester.view.physicalSize = const Size(320, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        physiqueApp(
          Scaffold(
            body: SingleChildScrollView(
              child: ExerciseProgress(
                exercise: exercise,
                sessions: sessions,
                unit: unit,
              ),
            ),
          ),
          textScale: scale,
        ),
      );
      await tester.pumpAndSettle();
    }

    final sessions = [
      _on(8, {
        bench: [done(65, 8)],
      }),
      _on(1, {
        bench: [done(60, 8)],
      }),
    ];
    const chart =
        'Heaviest set: from 60 kg on Sep 1, 2026 to 65 kg on '
        'Sep 8, 2026';

    testWidgets('has a chart read out as a sentence, and the records', (
      tester,
    ) async {
      await show(tester, sessions);
      expect(find.bySemanticsLabel(chart), findsOneWidget);
      expect(find.byType(RecordTile), findsNWidgets(2));
      expect(find.text(l10n.recordsEstimateHint), findsNothing);
      await tester.tapId('exercise-progress-oneRepMax');
      expect(find.bySemanticsLabel(chart), findsNothing);
      expect(find.text(l10n.recordsEstimateHint), findsOneWidget);
    });

    testWidgets('uses pounds, and fits twice the text size', (tester) async {
      await show(tester, sessions, unit: LiftUnit.lb, scale: 2);
      expect(tester.takeException(), isNull);
      expect(
        find.bySemanticsLabel(RegExp(r'from 132\.\d+ lb')),
        findsOneWidget,
      );
    });

    testWidgets('needs two workouts for a chart, and one for anything', (
      tester,
    ) async {
      await show(tester, [sessions.last]);
      expect(find.text(l10n.recordsChartHint), findsOneWidget);
      await show(tester, sessions, exercise: plank);
      expect(find.text(l10n.recordsProgress), findsNothing);
    });
  });
}
