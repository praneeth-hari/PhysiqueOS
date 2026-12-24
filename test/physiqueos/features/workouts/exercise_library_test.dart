// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/exercise_library.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout_plan.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_history_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_picture.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/gym_page.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

import '../../../helpers/hive_test_setup.dart';
import '../../physique_app.dart';
import '../targets/goal_harness.dart';

final _l10n = physiqueStringsFor(const Locale('en'));
const _folder = ExerciseLibrary.folder;

Map<String, dynamic> _entry(
  String id,
  String name, {
  String muscle = 'chest',
  String? equipment,
}) => {
  'id': id,
  'name': name,
  'muscle': muscle,
  'kind': 'weighted',
  'equipment': ?equipment,
  'description': 'What $name is.',
  'steps': ['First.', 'Then.'],
  'tips': ['Slowly.'],
  'pictures': ['$id-start.webp', '$id-peak.webp'],
};

final _library = ExerciseLibrary.of(
  [
    _entry('squat', 'Barbell Back Squat', muscle: 'legs', equipment: 'Barbell'),
    _entry('arnold-press', 'Arnold Press', muscle: 'shoulders'),
    _entry('ab-wheel', 'Ab Wheel Rollout', muscle: 'core'),
  ],
  {
    for (final id in ['squat', 'arnold-press'])
      for (final position in ['start', 'peak']) '$_folder/$id-$position.webp',
    '$_folder/own-overhead-press-start.webp',
    '$_folder/own-overhead-press-end.webp',
    '$_folder/own-repdb-arnold-press-start.webp',
  },
);

Exercise _builtIn(String id) => builtInExercises.firstWhere((e) => e.id == id);

void main() {
  group('the library', () {
    test('adds to the built-in exercises and lists none twice', () {
      expect(_library.exercises.map((e) => e.id), [
        'repdb-ab-wheel',
        'repdb-arnold-press',
      ]);
      expect(_library.guideOf(_builtIn('back-squat'))!.equipment, 'Barbell');
      expect(_library.guideOf(_builtIn('bench-press')), isNull);
    });

    test('has only pictures that are bundled, our own first', () {
      expect(_library.picturesOf(_builtIn('back-squat')), [
        '$_folder/squat-start.webp',
        '$_folder/squat-peak.webp',
      ]);
      expect(_library.picturesOf(_builtIn('overhead-press')), [
        '$_folder/own-overhead-press-start.webp',
        '$_folder/own-overhead-press-end.webp',
      ]);
      final [wheel, arnold] = _library.exercises;
      expect(_library.picturesOf(wheel), isEmpty);
      expect(_library.picturesOf(arnold), [
        '$_folder/own-repdb-arnold-press-start.webp',
      ]);
    });

    test('is searched by every word, in both names and the equipment', () {
      final squat = _builtIn('back-squat');
      expect(_library.matches(squat, ' SQUAT  barbell '), isTrue);
      expect(_library.matches(squat, 'squat dumbbell'), isFalse);
      expect(_library.matches(squat, ''), isTrue);
    });

    test('is empty when the files are missing or damaged', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      expect((await ExerciseLibrary.load(_NoAssets())).exercises, isEmpty);
    });
  });

  test('the ids that sessions and pictures refer to are sound', () {
    final ids = builtInExercises.map((e) => e.id).toList();
    expect(ids.toSet(), hasLength(ids.length));
    expect(ids, containsAll(builtInLibraryIds.keys));
    expect(
      builtInLibraryIds.values.toSet(),
      hasLength(builtInLibraryIds.length),
    );
    for (final day in PlanDay.values) {
      expect(day.exercises, isNotEmpty); // Throws on an unknown id.
    }
    expect(PlanDay.values.map((d) => d.plan).toSet(), WorkoutPlan.values);
  });

  group('on screen', () {
    late GoalHarness h;
    late WorkoutRepository workouts;

    setUpAll(registerHiveAdaptersOnce);

    Future<void> show(
      WidgetTester tester, {
      ExerciseLibrary? library,
      Size size = const Size(420, 1600),
      double textScale = 1,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(() async {
        h = await GoalHarness.create(physiqueOS: true);
        h.registerForScreens();
        workouts = WorkoutRepository(h.store);
        locator
          ..registerSingleton<HiveDBProvider>(h.db)
          ..registerSingleton<PhysiqueStore>(h.store)
          ..registerSingleton(workouts)
          ..registerSingleton(
            ExerciseLibraryLoader(() async => library ?? _library),
          );
      });
      addTearDown(() => tester.runAsync(h.dispose));
      await tester.pumpWidget(
        physiqueApp(const Scaffold(body: GymPage()), textScale: textScale),
      );
      await settleStorage(tester);
    }

    testWidgets('an exercise can be looked up', (tester) async {
      await show(tester);
      await tester.tapId('gym-exercises');
      expect(find.bySemanticsIdentifier('exercise-new'), findsNothing);
      await tester.enterText(find.byType(TextField), 'arnold');
      await tester.pumpAndSettle();
      await tester.tapId('exercise-repdb-arnold-press');

      expect(find.byType(ExerciseHistoryScreen), findsOneWidget);
      expect(find.text('What Arnold Press is.'), findsOneWidget);
      expect(find.text('Then.'), findsOneWidget);
      expect(
        find.text(_l10n.gymExerciseCredit(ExerciseLibrary.creditName)),
        findsOneWidget,
      );
    });

    testWidgets('one from the library is picked, and stays in the workout', (
      tester,
    ) async {
      await show(tester);
      await tester.tapId('gym-start-empty');
      await tester.tapId('workout-add-exercise');
      await tester.enterText(find.byType(TextField), 'arnold');
      await tester.pumpAndSettle();

      // Looking is not picking.
      await tester.tapId('exercise-show-repdb-arnold-press');
      expect(find.byType(ExerciseHistoryScreen), findsOneWidget);
      await tester.pageBack();
      await settleStorage(tester);

      await tester.tapId('exercise-repdb-arnold-press');
      final [session] = (await tester.runAsync(workouts.getSessions))!;
      final stored = WorkoutSession.fromJson(
        session.id,
        session.toJson(),
      ).exercises.single.exercise;
      expect(stored.id, 'repdb-arnold-press');
      expect(stored.name, 'Arnold Press');
      expect(stored.muscle, MuscleGroup.shoulders);

      await tester.tapId('workout-exercise-1');
      expect(find.byType(ExerciseHistoryScreen), findsOneWidget);
    });

    Future<void> addPlan(WidgetTester tester, String plan) async {
      await tester.scrollUntilVisible(
        find.bySemanticsIdentifier('plan-add-$plan'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tapId('plan-add-$plan');
    }

    testWidgets('a plan becomes routines, once', (tester) async {
      Future<List<Routine>> routines() async =>
          (await tester.runAsync(workouts.getRoutines))!;
      await show(tester);
      await tester.tapId('gym-split-pushPullLegs');
      await addPlan(tester, 'pushPullLegs');
      expect((await routines()).map((r) => r.name), [
        for (final day in ['Legs', 'Pull', 'Push']) ...['$day A', '$day B'],
      ]);
      expect(find.text(_l10n.gymPlanAdded), findsOneWidget);
      final push = (await routines()).firstWhere((r) => r.name == 'Push A');
      expect(push.exercises.first.exercise.id, 'bench-press');
      expect(push.exercises.first.sets.map((s) => s.count), [6, 6, 6, 6]);
      expect(push.exercises.first.sets.any((s) => s.isDone), isFalse);

      // Changed by the user, and another one deleted.
      await tester.runAsync(() async {
        await workouts.saveRoutine(
          Routine(id: push.id, name: 'Mine', exercises: push.exercises),
        );
        await workouts.deleteRoutine(PlanDay.legs.routineId);
      });
      await tester.pageBack();
      await settleStorage(tester);
      // With a plan the splits wait behind a link.
      expect(
        find.bySemanticsIdentifier('gym-split-pushPullLegs'),
        findsNothing,
      );
      await tester.tapId('gym-change-plan');
      await tester.tapId('gym-split-pushPullLegs');
      await addPlan(tester, 'pushPullLegs');
      expect(
        (await routines()).map((r) => r.name),
        unorderedEquals([
          'Legs A',
          'Legs B',
          'Mine',
          'Pull A',
          'Pull B',
          'Push B',
        ]),
      );
    });

    testWidgets('the Gym tab offers a split for each level', (tester) async {
      await show(tester);
      for (final (plan, level, about) in [
        ('fullBody', 'Beginner', ['Full body', '3 days a week']),
        (
          'upperLower',
          'Intermediate',
          ['Upper and lower body', '4 days a week'],
        ),
        ('pushPullLegs', 'Advanced', ['Push, pull, legs', '6 days a week']),
      ]) {
        final split = find.bySemanticsIdentifier('gym-split-$plan');
        for (final text in [level, ...about]) {
          expect(
            find.descendant(of: split, matching: find.text(text)),
            findsOneWidget,
          );
        }
      }
    });

    testWidgets('a workout of a plan starts with one tap', (tester) async {
      await show(tester);
      await tester.tapId('gym-split-fullBody');
      expect(find.text(_l10n.gymPlanRunning), findsNothing);
      await tester.tapId('plan-start-fullBodyA');
      await settleStorage(tester);
      expect(find.byType(WorkoutScreen), findsOneWidget);
      final [session] = (await tester.runAsync(workouts.getSessions))!;
      expect(session.name, 'Full body A');
      expect(session.isFinished, isFalse);
      expect(session.exercises.first.exercise.id, 'back-squat');
      expect(session.exercises.first.sets.map((s) => s.count), [8, 8, 8]);
      // It did not become a routine.
      expect(await tester.runAsync(workouts.getRoutines), isEmpty);

      // Only one workout runs at a time.
      await tester.pageBack();
      await settleStorage(tester);
      expect(find.text(_l10n.gymPlanRunning), findsOneWidget);
      expect(find.bySemanticsIdentifier('plan-start-fullBodyB'), findsNothing);
    });

    testWidgets('without the library the built-in exercises work', (
      tester,
    ) async {
      await show(tester, library: ExerciseLibrary.empty);
      await tester.tapId('gym-exercises');
      expect(find.text(_l10n.gymExerciseMore), findsNothing);
      await tester.tapId('exercise-back-extension');
      expect(find.byType(ExerciseMotion), findsNothing);
      expect(find.text(_l10n.gymExerciseSteps), findsNothing);
      expect(find.text(_l10n.gymNoBest), findsOneWidget);
    });

    testWidgets('fits a narrow phone with twice the text size', (tester) async {
      Future<void> scrollTo(String id) async {
        await tester.scrollUntilVisible(
          find.bySemanticsIdentifier(id),
          100,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axis == Axis.vertical,
              )
              .last,
        );
        await tester.ensureVisible(find.bySemanticsIdentifier(id));
        await tester.pumpAndSettle();
        await tester.tapId(id);
      }

      await show(tester, size: const Size(320, 640), textScale: 2);
      await scrollTo('gym-split-fullBody');
      await scrollTo('plan-fullBody-fullBodyA');
      await tester.pageBack();
      await settleStorage(tester);
      await scrollTo('gym-exercises');
      await tester.enterText(find.byType(TextField), 'back squat');
      await tester.pumpAndSettle();
      await scrollTo('exercise-back-squat');
      expect(find.byType(ExerciseMotion), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('the moving picture', () {
    List<double> opacities(WidgetTester tester) => [
      for (final widget in tester.widgetList<AnimatedOpacity>(
        find.byType(AnimatedOpacity),
      ))
        widget.opacity,
    ];
    const motion = ExerciseMotion(name: 'Squat', pictures: ['a', 'b']);

    testWidgets('shows start and end in turn until tapped', (tester) async {
      await tester.pumpWidget(physiqueApp(const Scaffold(body: motion)));
      await tester.pump();
      expect(opacities(tester), [1, 0]);
      await tester.pump(const Duration(milliseconds: 1250));
      expect(opacities(tester), [1, 1]);

      await tester.tap(find.byType(ExerciseMotion));
      await tester.pump(const Duration(seconds: 3));
      expect(opacities(tester), [1, 1]);
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);

      await tester.tap(find.byType(ExerciseMotion));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1250));
      expect(opacities(tester), [1, 0]);
    });

    testWidgets('stands still for someone who turned animations off', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(physiqueApp(const Scaffold(body: motion)));
      await tester.pump(const Duration(seconds: 3));
      expect(find.byType(Image), findsNWidgets(2));
      expect(find.byType(AnimatedOpacity), findsNothing);
    });
  });
}

class _NoAssets extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => throw FlutterError('no $key');
}
