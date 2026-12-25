// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/profile_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_profiles_usecase.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/home/today_top.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_plan.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout_plan.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/gym_page.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/plan_week_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/week_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

import '../../../helpers/hive_test_setup.dart';
import '../../physique_app.dart';
import '../targets/goal_harness.dart';
import 'workout_activity_linker_test.dart' show linkerFor;

final _l10n = physiqueStringsFor(const Locale('en'));

/// Today is Wednesday 14 October.
final _monday = DateTime(2026, 10, 12);

class NoProfiles extends Fake implements GetProfilesUsecase {
  @override
  ProfileEntity? getActiveProfile() => null;
}

void main() {
  late GoalHarness h;
  late WorkoutRepository workouts;

  setUpAll(registerHiveAdaptersOnce);

  Future<void> show(
    WidgetTester tester,
    Widget home, {
    WorkoutPlan? split = WorkoutPlan.upperLower,
    Size size = const Size(420, 3000),
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      h = await GoalHarness.create(physiqueOS: true);
      h.registerForScreens();
      workouts = WorkoutRepository(h.store);
      locator
        ..registerSingleton<GetProfilesUsecase>(NoProfiles())
        ..registerSingleton<HiveDBProvider>(h.db)
        ..registerSingleton<PhysiqueStore>(h.store)
        ..registerSingleton(workouts)
        ..registerSingleton(linkerFor(h, workouts));
      if (split == null) return;
      for (final day in split.workouts) {
        await workouts.saveRoutine(
          Routine(id: day.routineId, name: day.name, exercises: day.exercises),
        );
      }
      await workouts.savePlan(
        TrainingPlan(
          weekdays: split.weekdays,
          routineIds: [for (final day in split.workouts) day.routineId],
          since: DateTime(2026, 10, 5),
        ),
        monday: _monday,
      );
    });
    addTearDown(() => tester.runAsync(h.dispose));
    await tester.pumpWidget(physiqueApp(home, textScale: textScale));
    await settleStorage(tester);
  }

  Future<List<String>?> change(WidgetTester tester) => tester.runAsync(
    () async => [
      for (final (:day, :routineId)
          in (await workouts.getWeekChange(_monday))?.workouts ??
              const <PlannedWorkout>[])
        '${day.weekday} ${routineId.split('-').last}',
    ],
  );

  testWidgets('a week is planned from the Gym tab, and starts today', (
    tester,
  ) async {
    await show(tester, const Scaffold(body: GymPage()), split: null);
    await tester.tapId('week-plan');
    await tester.tapId('week-split-upper-lower');
    expect(find.text(_l10n.gymPlanDayLowerB), findsOneWidget);
    await tester.tapId('week-day-5');
    await tester.tapId('week-day-3');
    await tester.tapId('week-save');

    final plan = (await tester.runAsync(workouts.getPlan))!;
    expect(plan.weekdays, {1, 2, 3, 4});
    expect(plan.since, DateTime(2026, 10, 14));
    // Monday and Tuesday were before the plan.
    expect(find.text(_l10n.weekMissed), findsNothing);
    await tester.tapId('week-start');
    final [running] = (await tester.runAsync(workouts.getSessions))!;
    expect(running.routineId, PlanDay.upperB.routineId);
  });

  testWidgets('of the routines only that of the chosen day is listed', (
    tester,
  ) async {
    // Lower A on Tuesday, upper B on Thursday; today, Wednesday, is free.
    await show(tester, const Scaffold(body: GymPage()));
    Iterable<String> listed() => [
      for (var i = 1; i <= 4; i++)
        if (find.bySemanticsIdentifier('gym-routine-$i').evaluate().isNotEmpty)
          'gym-routine-$i',
    ];
    final semantics = tester.ensureSemantics();
    await tester.pump();
    expect(listed(), isEmpty);
    expect(find.bySemanticsIdentifier('gym-routine-new'), findsNothing);

    Finder tile(String name) => find.widgetWithText(ListTile, name);
    for (final (day, name) in [
      (2, WorkoutPlan.upperLower.workouts[1].name),
      (4, WorkoutPlan.upperLower.workouts[2].name),
    ]) {
      await tester.tapId('week-day-$day');
      expect(listed(), hasLength(1));
      expect(tile(name), findsOneWidget);
    }

    await tester.tapId('gym-routines-all');
    expect(listed(), hasLength(4));
    expect(find.bySemanticsIdentifier('gym-routine-new'), findsOneWidget);

    // Another day hides the rest again.
    await tester.tapId('week-day-2');
    expect(listed(), hasLength(1));
    semantics.dispose();
  });

  testWidgets('own routines are planned in the order they are tapped', (
    tester,
  ) async {
    await show(tester, const PlanWeekScreen());
    await tester.tapId('week-split-own');
    // By name: lowerA, lowerB, upperA, upperB.
    await tester.tapId('week-routine-3');
    await tester.tapId('week-routine-1');
    await tester.tapId('week-save');
    final plan = (await tester.runAsync(workouts.getPlan))!;
    expect(plan.routineIds, [
      PlanDay.upperA.routineId,
      PlanDay.lowerA.routineId,
    ]);
  });

  testWidgets('a changed plan is not left without a question', (tester) async {
    await show(tester, const PlanWeekScreen());
    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    await back();
    expect(find.byType(AlertDialog), findsNothing);
    await tester.tapId('week-day-3');
    await back();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('CANCEL'));
    await tester.pumpAndSettle();
    // Changed back, there is nothing to lose.
    await tester.tapId('week-day-3');
    await back();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('without a day or a workout there is nothing to save', (
    tester,
  ) async {
    await show(tester, const PlanWeekScreen(), split: null);
    bool canSave() => tester
        .widget<FilledButton>(
          find.descendant(
            of: find.bySemanticsIdentifier('week-save'),
            matching: find.byType(FilledButton),
          ),
        )
        .enabled;
    expect(canSave(), isTrue);
    await tester.tapId('week-split-own');
    expect(find.text(_l10n.weekOwnEmpty), findsOneWidget);
    expect(canSave(), isFalse);
    await tester.tapId('week-split-full-body');
    for (final day in [1, 3, 5]) {
      await tester.tapId('week-day-$day');
    }
    expect(canSave(), isFalse);
  });

  testWidgets('nothing moves before the user says so, and it can go back', (
    tester,
  ) async {
    await show(tester, const WeekScreen());
    expect(find.text('You missed 2 workouts this week.'), findsOneWidget);
    expect(await change(tester), isEmpty);

    await tester.tapId('week-accept');
    final accepted = (await change(tester))!;
    expect(accepted, isNotEmpty);
    expect(accepted.toSet(), hasLength(accepted.length));
    expect(find.bySemanticsIdentifier('week-accept'), findsNothing);
    expect(find.text(_l10n.weekChanged), findsOneWidget);

    await tester.tapId('week-undo');
    expect(await change(tester), isEmpty);
    expect(find.bySemanticsIdentifier('week-accept'), findsOneWidget);
  });

  testWidgets('keeping the week leaves the missed ones out', (tester) async {
    await show(tester, const WeekScreen());
    await tester.tapId('week-keep');
    expect(await change(tester), ['4 upperB', '5 lowerB']);
    expect(find.text(_l10n.weekSkipped), findsNWidgets(2));
    expect(find.bySemanticsIdentifier('week-accept'), findsNothing);
  });

  testWidgets('a full week says there is no room', (tester) async {
    await show(tester, const WeekScreen(), split: WorkoutPlan.pushPullLegs);
    expect(find.text(_l10n.weekNoRoom), findsOneWidget);
    expect(find.bySemanticsIdentifier('week-accept'), findsNothing);
  });

  Future<void> showToday(
    WidgetTester tester, {
    WorkoutPlan? split = WorkoutPlan.pushPullLegs,
    double textScale = 1,
    Size size = const Size(420, 3000),
  }) => show(
    tester,
    const Scaffold(body: SingleChildScrollView(child: TodayTop())),
    split: split,
    textScale: textScale,
    size: size,
  );

  testWidgets('Today shows the workout of the day and what was missed', (
    tester,
  ) async {
    await showToday(tester);
    expect(find.textContaining(_l10n.todayReady), findsOneWidget);
    expect(find.text(PlanDay.legs.name), findsOneWidget);
    await tester.tapId('home-missed');
    await tester.tapId('week-keep');
    await tester.pageBack();
    await settleStorage(tester);
    expect(find.bySemanticsIdentifier('home-missed'), findsNothing);
    expect(find.bySemanticsIdentifier('home-week'), findsOneWidget);
  });

  testWidgets('the round button on Today starts the workout, and then goes '
      'back to it', (tester) async {
    await showToday(tester);
    await tester.tapId('home-workout-start');
    expect(find.byType(WorkoutScreen), findsOneWidget);
    await tester.pageBack();
    await settleStorage(tester);
    expect(find.textContaining(_l10n.todayRunning), findsOneWidget);
    expect(find.bySemanticsIdentifier('home-workout-resume'), findsOneWidget);
    await tester.tapId('home-workout-start');
    expect(find.byType(WorkoutScreen), findsOneWidget);
    expect(await tester.runAsync(workouts.getSessions), hasLength(1));
  });

  testWidgets('a rest day names the next workout, and has nothing to start', (
    tester,
  ) async {
    await showToday(tester, split: WorkoutPlan.upperLower);
    expect(find.textContaining(_l10n.todayRest), findsOneWidget);
    expect(find.text(_l10n.weekRest), findsOneWidget);
    expect(find.bySemanticsIdentifier('home-workout-start'), findsNothing);
  });

  testWidgets('without a plan Today offers to make one', (tester) async {
    await showToday(tester, split: null);
    await tester.tapId('home-week-plan');
    expect(find.byType(PlanWeekScreen), findsOneWidget);
  });

  testWidgets('Today fits a small phone, also at twice the text size', (
    tester,
  ) async {
    for (final scale in [1.0, 2.0]) {
      await showToday(tester, textScale: scale, size: const Size(320, 3000));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(h.dispose);
    }
  });

  testWidgets('planning can stop, and the routines stay', (tester) async {
    await show(tester, const PlanWeekScreen());
    await tester.tapId('week-stop');
    await tester.tap(find.byType(TextButton).last);
    await settleStorage(tester);
    expect(await tester.runAsync(workouts.getPlan), isNull);
    expect(await tester.runAsync(workouts.getRoutines), hasLength(4));
  });

  testWidgets('a backup brings the plan and the changed week back', (
    tester,
  ) async {
    await show(tester, const WeekScreen());
    await tester.tapId('week-keep');
    await tester.runAsync(() async {
      final zip = Archive();
      (await workouts.backup.exportFiles()).forEach(zip.addFile);
      await workouts.deletePlan();
      await workouts.deleteWeekChange(_monday);
      await (await workouts.backup.prepareImport(zip))!();
      expect((await workouts.getPlan())!.weekdays, {1, 2, 4, 5});
      expect((await workouts.getWeekChange(_monday))!.skipped, hasLength(2));
    });
  });

  for (final (name, home) in [
    ('the week', const WeekScreen()),
    ('the plan', const PlanWeekScreen()),
    ('the Gym tab', const Scaffold(body: GymPage())),
  ]) {
    testWidgets('$name fits a narrow phone with twice the text size', (
      tester,
    ) async {
      await show(tester, home, size: const Size(320, 9000), textScale: 2);
      expect(tester.takeException(), isNull);
    });
  }
}
