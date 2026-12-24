// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/presentation/slide_action.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/music_player.dart';
import 'package:opennutritracker/physiqueos/features/music/presentation/music_bar.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/barbell.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/live_workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/week_card.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

import '../../memory_store.dart';
import '../../physique_app.dart';
import '../music/music_test.dart' show FakePhoneMusic;
import 'workout_test.dart' show bench, done, pullUp;

final _l10n = physiqueStringsFor(const Locale('en'));
final _plank = builtInExercises.firstWhere((e) => e.id == 'plank');

void main() {
  group('the plates on each side', () {
    test('are the heaviest that make the weight', () {
      expect(Barbell.kg.eachSide(20), isEmpty);
      expect(Barbell.kg.eachSide(57.5), [15, 2.5, 1.25]);
      expect(Barbell.kg.eachSide(100), [20, 20]);
      expect(Barbell.lb.eachSide(135), [45]);
    });

    test('are unknown below the bar and between the plates', () {
      expect(Barbell.kg.eachSide(15), isNull);
      expect(Barbell.kg.eachSide(61), isNull);
    });
  });

  test('a muscle counts the sets it is a main one of, without warm-ups', () {
    final sets = setsPerMuscle([
      const SessionExercise(Exercise('bench-press', '', MuscleGroup.chest), [
        WorkoutSet(isWarmUp: true),
        WorkoutSet(),
        WorkoutSet(),
      ]),
      const SessionExercise(Exercise('dip', '', MuscleGroup.chest), [
        WorkoutSet(),
      ]),
      const SessionExercise(Exercise('own', '', MuscleGroup.legs), [
        WorkoutSet(),
      ]),
    ], (exercise) => builtInMuscles[exercise.id]);
    expect(sets, {Muscle.chest: 3, Muscle.triceps: 1});
  });

  late List<SessionExercise> stored;
  late int finishes;

  Future<void> show(
    WidgetTester tester,
    List<SessionExercise> exercises, {
    Map<String, List<WorkoutSet>> last = const {},
    LiftUnit unit = LiftUnit.kg,
    Size size = const Size(420, 1800),
    double textScale = 1,
  }) async {
    stored = exercises;
    finishes = 0;
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      physiqueApp(
        textScale: textScale,
        Scaffold(
          body: LiveWorkout(
            initial: exercises,
            unit: unit,
            last: last,
            onChanged: (exercises) => stored = exercises,
            onFinish: () => finishes++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String id, int steps) async {
    final wheel = find.descendant(
      of: find.bySemanticsIdentifier(id),
      matching: find.byType(CupertinoPicker),
    );
    final controller = tester.widget<CupertinoPicker>(wheel).scrollController!;
    controller.jumpToItem(controller.selectedItem + steps);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'shows the music unless the user turned it off',
    (tester) async {
      final player = MusicPlayer(FakePhoneMusic(), MemoryHive().store);
      locator.registerSingleton(player);
      addTearDown(locator.reset);
      const exercises = [
        SessionExercise(bench, [WorkoutSet()]),
      ];
      await show(tester, exercises);
      expect(find.byType(MusicBar), findsOneWidget);

      await player.setShowsInWorkout(false);
      await tester.pumpWidget(const SizedBox());
      await show(tester, exercises);
      expect(find.byType(MusicBar), findsNothing);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets('set after set, from the last workout\'s values to the finish', (
    tester,
  ) async {
    await show(
      tester,
      [
        const SessionExercise(bench, [WorkoutSet(), WorkoutSet()]),
        const SessionExercise(pullUp, [WorkoutSet()]),
      ],
      last: {
        bench.id: [done(60, 8), done(60, 7)],
      },
    );
    expect(find.text(_l10n.liveLast('60 kg × 8')), findsOneWidget);
    expect(find.text(_l10n.livePlates('20 kg', '20 kg')), findsOneWidget);

    await choose(tester, 'live-weight', 1);
    await tester.tapId('live-done');
    expect(stored.first.sets.first.toJson(), {
      'weightKg': 62.5,
      'count': 8,
      'isDone': true,
    });
    expect(find.text(_l10n.liveRest), findsOneWidget);

    // The next set goes on from the weight just lifted.
    await choose(tester, 'live-count', -1);
    await tester.tapId('live-done');
    expect(stored.first.sets.last.toJson(), {
      'weightKg': 62.5,
      'count': 6,
      'isDone': true,
    });

    // On to the next exercise: no bar, and no weight unless one is added.
    expect(find.textContaining('20 kg bar'), findsNothing);
    await tester.tapId('live-done');
    expect(stored.last.sets.single.toJson(), {'count': 8, 'isDone': true});

    expect(find.bySemanticsIdentifier('live-done'), findsNothing);
    await tester.tapId('live-finish');
    expect(finishes, 1);
  });

  testWidgets('a rest can be started by hand, set to a length and skipped', (
    tester,
  ) async {
    await show(tester, [
      const SessionExercise(bench, [WorkoutSet(), WorkoutSet()]),
    ]);
    expect(find.text(_l10n.liveRest), findsNothing);
    await tester.tapId('live-rest-start');
    expect(find.text(_l10n.liveRest), findsOneWidget);
    await tester.tapId('live-rest-60');
    expect(find.text('1:00'), findsOneWidget);
    await tester.tapId('live-rest-stop');
    expect(find.text(_l10n.liveRest), findsNothing);
    expect(stored.single.sets.where((set) => set.isDone), isEmpty);
    // The length is the one for the next rest too.
    await tester.tapId('live-rest-start');
    expect(find.text('1:00'), findsOneWidget);
    await tester.tapId('live-rest-90');
    await tester.tapId('live-rest-stop');
  });

  testWidgets('the knob does it only at the other end', (tester) async {
    await show(tester, [
      const SessionExercise(bench, [WorkoutSet(count: 5), WorkoutSet()]),
    ]);
    final knob =
        tester.getTopLeft(find.byType(SlideAction)) + const Offset(30, 32);
    await tester.dragFrom(knob, const Offset(120, 0));
    await tester.pumpAndSettle();
    expect(stored.single.sets.first.isDone, isFalse);
    await tester.dragFrom(knob, const Offset(340, 0));
    await tester.pumpAndSettle();
    // An empty bar to start from.
    expect(stored.single.sets.first.toJson(), {
      'weightKg': 20.0,
      'count': 5,
      'isDone': true,
    });
  });

  testWidgets('the list below and the wheels agree', (tester) async {
    await show(tester, [
      const SessionExercise(bench, [WorkoutSet(), WorkoutSet()]),
    ]);
    await tester.enterId('workout-weight-1-1', '61.3');
    await tester.enterId('workout-count-1-1', '9');
    await tester.tapId('live-done');
    expect(stored.single.sets.first.weightKg, closeTo(61.3, 1e-9));
    expect(stored.single.sets.first.count, 9);
    expect(tester.widget<Checkbox>(find.byType(Checkbox).first).value, isTrue);

    // Ticked below, the wheels go on.
    await tester.tap(find.byType(Checkbox).last);
    await tester.pumpAndSettle();
    expect(find.bySemanticsIdentifier('live-finish'), findsOneWidget);
  });

  testWidgets('a done set can be corrected, and another exercise done first', (
    tester,
  ) async {
    await show(tester, [
      SessionExercise(bench, [done(60, 8), const WorkoutSet()]),
      SessionExercise(_plank, const [WorkoutSet()]),
    ]);
    await tester.tapId('live-set-1');
    expect(find.text(_l10n.liveSlideSave), findsOneWidget);
    await choose(tester, 'live-count', 2);
    await tester.tapId('live-done');
    expect(stored.first.sets.first.count, 10);
    expect(find.text(_l10n.liveRest), findsNothing);

    await tester.tapId('live-next');
    expect(find.bySemanticsIdentifier('live-weight'), findsNothing);
    await tester.tapId('live-done');
    expect(stored.last.sets.single.toJson(), {'count': 30, 'isDone': true});
    expect(find.text(_l10n.liveExercise(1, 2)), findsOneWidget);
  });

  testWidgets('pounds stay what they were', (tester) async {
    await show(
      tester,
      [
        const SessionExercise(bench, [WorkoutSet()]),
      ],
      unit: LiftUnit.lb,
      last: {
        bench.id: [done(LiftUnit.lb.toKg(135), 5)],
      },
    );
    await tester.tapId('live-done');
    expect(LiftUnit.lb.number(stored.single.sets.single.weightKg!), '135');
  });

  testWidgets('fits a small phone at twice the text size', (tester) async {
    await show(
      tester,
      [
        const SessionExercise(bench, [WorkoutSet(), WorkoutSet()]),
      ],
      size: const Size(320, 640),
      textScale: 2,
    );
    await tester.tapId('live-done');
    expect(tester.takeException(), isNull);
  });
}
