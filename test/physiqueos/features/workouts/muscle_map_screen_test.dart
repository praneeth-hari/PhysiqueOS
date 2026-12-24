// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle_recovery.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/body_figure.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_history_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/muscle_map.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/muscle_map_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

import '../../../helpers/hive_test_setup.dart';
import '../../physique_app.dart';
import '../targets/goal_harness.dart';
import 'workout_test.dart' show bench, done, session;

const _own = Exercise('own-press', 'My press', MuscleGroup.chest);
final _now = DateTime(2026, 10, 14, 13);
final _l10n = physiqueStringsFor(const Locale('en'));

void main() {
  setUpAll(registerHiveAdaptersOnce);

  late GoalHarness h;
  late WorkoutRepository workouts;

  Future<void> show(
    WidgetTester tester, {
    List<WorkoutSession> sessions = const [],
    Widget? page,
    Size size = const Size(400, 6000),
    double textScale = 1,
  }) async {
    await tester.runAsync(() async {
      h = await GoalHarness.create(physiqueOS: true);
      h.registerForScreens();
      workouts = WorkoutRepository(h.store);
      locator.registerSingleton(workouts);
      for (final session in sessions) {
        await workouts.saveSession(session);
      }
    });
    addTearDown(() => tester.runAsync(h.dispose));
    addTearDown(tester.view.reset);
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    await tester.pumpWidget(
      physiqueApp(
        page ?? MuscleMapScreen(now: () => _now),
        textScale: textScale,
      ),
    );
    await settleStorage(tester);
  }

  MuscleStatus statusOf(WidgetTester tester, Muscle muscle) =>
      tester.widget<MuscleMap>(find.byType(MuscleMap)).statuses[muscle]!;

  Finder within(String id, String text) => find.descendant(
    of: find.bySemanticsIdentifier(id),
    matching: find.text(text),
  );

  final benchDay = session('a', {
    bench: [done(60, 10), done(60, 10)],
  });

  testWidgets('says there is no data before the first workout', (tester) async {
    await show(tester);
    for (final muscle in Muscle.values) {
      expect(statusOf(tester, muscle), MuscleStatus.insufficientData);
    }
    expect(within('muscle-chest', _l10n.muscleNoData), findsOne);
    expect(find.text(_l10n.musclesNote), findsOne);
    await tester.tapId('muscle-chest');
    expect(find.text(_l10n.muscleNever), findsOne);
  });

  testWidgets('colors a workout, and a tapped muscle opens its history', (
    tester,
  ) async {
    await show(tester, sessions: [benchDay]);
    expect(statusOf(tester, Muscle.chest), MuscleStatus.recentlyTrained);
    expect(statusOf(tester, Muscle.triceps), MuscleStatus.recentlyTrained);
    expect(statusOf(tester, Muscle.lats), MuscleStatus.insufficientData);
    expect(within('muscle-chest', '3 hours ago'), findsOne);
    expect(within('muscle-shoulders', _l10n.muscleRecent), findsOne);

    final front = tester.getRect(
      find.descendant(
        of: find.bySemanticsIdentifier('muscles-front'),
        matching: find.byType(CustomPaint),
      ),
    );
    await tester.tapAt(
      front.topLeft +
          const Offset(445, 410) * (front.width / BodyFigure.size.width),
    );
    await settleStorage(tester);
    expect(find.widgetWithText(AppBar, _l10n.gymMuscleChest), findsOne);
    expect(find.text('2 sets · 1200 kg volume\nBench press'), findsOne);
    expect(find.textContaining('Potentially recovered from'), findsOne);
  });

  testWidgets('asks for the muscles of an own exercise, then counts it', (
    tester,
  ) async {
    await show(
      tester,
      sessions: [
        session('a', {
          _own: [done(60, 10)],
        }),
      ],
    );
    expect(statusOf(tester, Muscle.chest), MuscleStatus.insufficientData);
    await tester.tapId('muscles-unknown-1');
    await tester.tapId('choose-muscle-save');
    expect(find.text(_l10n.musclesChoose), findsOne, reason: 'none chosen');
    await tester.tapId('choose-muscle-chest');
    await tester.tapId('choose-muscle-save');
    expect(statusOf(tester, Muscle.chest), MuscleStatus.recentlyTrained);
    expect(find.text(_l10n.musclesUnknown), findsNothing);
  });

  testWidgets('an own exercise shows its muscles, and they can change', (
    tester,
  ) async {
    await show(tester, page: const ExerciseHistoryScreen(exercise: _own));
    expect(find.text(_l10n.musclesNotChosen), findsOne);
    await tester.tapId('exercise-muscles');
    await tester.tapId('choose-muscle-front-delts');
    await tester.tapId('choose-muscle-save');
    expect(within('exercise-muscles', _l10n.muscleFrontDelts), findsOne);
  });

  testWidgets('a built-in exercise has its muscles already', (tester) async {
    await show(tester, page: const ExerciseHistoryScreen(exercise: bench));
    expect(find.text('Chest, Front shoulders, Triceps'), findsOne);
    expect(find.bySemanticsIdentifier('exercise-muscles'), findsNothing);
  });

  testWidgets('a backup brings the chosen muscles back', (tester) async {
    await show(tester);
    await tester.runAsync(() async {
      const chosen = TrainedMuscles({Muscle.chest}, {Muscle.triceps});
      await workouts.saveMuscles(_own.id, chosen);
      final zip = Archive();
      (await workouts.backup.exportFiles()).forEach(zip.addFile);
      await workouts.saveMuscles(_own.id, const TrainedMuscles({Muscle.abs}));
      await (await workouts.backup.prepareImport(zip))!();
      final back = (await workouts.getMuscles())[_own.id]!;
      expect(back.main, chosen.main);
      expect(back.helping, chosen.helping);
    });
  });

  testWidgets('fits a narrow phone with twice the text size', (tester) async {
    await show(
      tester,
      size: const Size(320, 12000),
      textScale: 2,
      sessions: [
        benchDay,
        session('b', {
          _own: [done(60, 10)],
        }),
      ],
    );
    expect(tester.takeException(), isNull);
    await tester.tapId('muscle-calves');
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await settleStorage(tester);
    await tester.tapId('muscle-chest');
    expect(tester.takeException(), isNull);
  });
}
