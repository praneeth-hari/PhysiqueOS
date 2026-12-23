// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/data/data_source/tracked_day_data_source.dart';
import 'package:opennutritracker/core/data/data_source/user_activity_data_source.dart';
import 'package:opennutritracker/core/data/data_source/water_intake_data_source.dart';
import 'package:opennutritracker/core/data/data_source/weight_log_data_source.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/data/repository/tracked_day_repository.dart';
import 'package:opennutritracker/core/data/repository/user_activity_repository.dart';
import 'package:opennutritracker/core/data/repository/water_intake_repository.dart';
import 'package:opennutritracker/core/data/repository/weight_log_repository.dart';
import 'package:opennutritracker/core/domain/entity/body_weight_unit_entity.dart';
import 'package:opennutritracker/core/domain/entity/weight_log_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/utils/extensions.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/home/physiqueos_today_cards.dart';
import 'package:opennutritracker/physiqueos/features/progress/domain/progress_service.dart';
import 'package:opennutritracker/physiqueos/features/progress/presentation/progress_screen.dart';
import 'package:opennutritracker/physiqueos/features/steps/data/step_repository.dart';
import 'package:opennutritracker/physiqueos/features/steps/domain/daily_steps.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

import '../../../helpers/hive_test_setup.dart';
import '../../physique_app.dart';
import '../targets/goal_harness.dart';
import '../workouts/workout_test.dart' show bench, done, session;

final _l10n = physiqueStringsFor(const Locale('en'));

DayTargets fixed(double kcal) =>
    DayTargets(kcal: FixedKcal(kcal), macros: const PercentMacros());

void main() {
  late GoalHarness h;
  late WorkoutRepository workouts;
  late StepRepository steps;
  late WeightLogRepository weights;
  late ProgressService progress;

  setUpAll(registerHiveAdaptersOnce);

  // The harness's today is 14 October.
  Future<void> create() async {
    h = await GoalHarness.create(physiqueOS: true);
    await h.targets.recordCutOverDay(noLaterThan: DateTime(2026, 9));
    workouts = WorkoutRepository(h.store);
    steps = StepRepository(h.store);
    weights = WeightLogRepository(WeightLogDataSource(h.db));
    progress = ProgressService(
      TrackedDayRepository(TrackedDayDataSource(h.db)),
      UserActivityRepository(UserActivityDataSource(h.db)),
      weights,
      h.targets,
      workouts,
      steps,
      GetConfigUsecase(ConfigRepository(h.configDataSource)),
      WaterIntakeRepository(WaterIntakeDataSource(h.db)),
    );
  }

  /// Logs [kcal] on [day] through the real use cases, so the day gets the goal
  /// and the snapshot it would get from a meal.
  Future<void> eat(int day, double kcal, {double protein = 0}) async {
    final date = DateTime(2026, 10, day);
    final goals = await h.shownOnHome();
    if (!await h.addTrackedDay.hasTrackedDay(date)) {
      await h.addTrackedDay.addNewTrackedDay(
        date,
        goals.kcal,
        goals.carbs,
        goals.fat,
        goals.protein,
      );
    }
    await h.addTrackedDay.addDayCaloriesTracked(date, kcal);
    await h.addTrackedDay.addDayMacrosTracked(date, proteinTracked: protein);
  }

  group('a report', () {
    setUp(create);
    tearDown(() => h.dispose());

    test('is made of the goals the days had, not today\'s', () async {
      await h.targets.saveProfile(TargetProfile(standard: fixed(2000)));
      await eat(12, 1900, protein: 100);
      await eat(13, 2300, protein: 140);
      await h.targets.saveProfile(TargetProfile(standard: fixed(3000)));

      final food = (await progress.lastDays(7)).report.food!;
      final rows = [
        for (final day in [12, 13])
          h.db.trackedDayBox.get(DateTime(2026, 10, day).toParsedDay())!,
      ];
      expect(food.days, 2);
      expect(
        food.kcal,
        (rows[0].caloriesTracked + rows[1].caloriesTracked) / 2,
      );
      expect(food.kcal, 2100);
      expect(food.kcalGoal, (rows[0].calorieGoal + rows[1].calorieGoal) / 2);
      expect(food.kcalGoal, 2000);
      // 1900 is within 10% of 2000, 2300 is not.
      expect(food.onTarget, 1);
      expect(food.protein!.eaten, 120);
      expect(food.protein!.goal, rows[0].proteinGoal);
    });

    test('leaves out today, and days without food', () async {
      await eat(14, 500);
      await eat(13, 0);
      final report = (await progress.lastDays(7)).report;
      expect(report.food, isNull);
      expect(report.isEmpty, isTrue);
      expect(
        (report.first, report.last),
        (DateTime(2026, 10, 7), DateTime(2026, 10, 13)),
      );
    });

    test('puts each day in its period, once', () async {
      for (final day in [6, 7, 13]) {
        await eat(day, 1000.0 + day);
      }
      final (:report, :before) = await progress.lastDays(7);
      expect((report.food!.days, before.food!.days), (2, 1));
      expect(before.food!.kcal, 1006);
      expect(before.last, DateTime(2026, 10, 6));
    });

    test('groups by the day types in the snapshots, whatever the targets '
        'are now', () async {
      await h.targets.saveProfile(
        TargetProfile(
          standard: fixed(2000),
          training: fixed(2600),
          schedule: const {DateTime.monday: TargetDayType.training},
        ),
      );
      // 12 October is a Monday.
      await eat(12, 2500);
      await eat(13, 2100);
      await h.targets.deleteProfile();

      final byType = (await progress.lastDays(7)).report.foodByType;
      expect(byType.keys, [TargetDayType.standard, TargetDayType.training]);
      final training = byType[TargetDayType.training]!;
      expect((training.kcal, training.kcalGoal), (2500, 2600));
      final snapshot = (await h.targets.getSnapshot('2026-10-12'))!;
      expect(training.kcalGoal, snapshot.kcal);

      // A CSV import replaces the row, and leaves the snapshot.
      h.db.trackedDayBox.get('2026-10-12')!.calorieGoal = 1800;
      expect((await progress.lastDays(7)).report.foodByType, isEmpty);
    });

    test('weight: the first and last entry of the period', () async {
      for (final (day, kg) in [(1, 90.0), (8, 81.5), (10, 82.0), (13, 80.5)]) {
        await weights.addEntry(
          WeightLogEntity(date: DateTime(2026, 10, day, 7), weightKg: kg),
        );
      }
      final weight = (await progress.lastDays(7)).report.weightKg!;
      expect((weight.first, weight.last, weight.count), (81.5, 80.5, 3));
    });

    test('workouts, by the user\'s start of the day; records count against '
        'earlier workouts', () async {
      await h.configDataSource.setConfigDayStartOffsetHours(3);
      await workouts.saveSession(
        session('old', {
          bench: [done(50, 8)],
        }, start: DateTime(2026, 9)),
      );
      await workouts.saveSession(
        session(
          'a',
          {
            bench: [done(60, 8)],
          },
          start: DateTime(2026, 10, 14, 1),
          minutes: 45,
        ),
      );
      await workouts.saveSession(
        session('today', {
          bench: [done(70, 8)],
        }, start: DateTime(2026, 10, 14, 9)),
      );
      await workouts.saveSession(
        session('running', {}, start: DateTime(2026, 10, 12), minutes: null),
      );
      final report = (await progress.lastDays(7)).report;
      expect(report.workouts.map((session) => session.id), ['a']);
      expect((report.workoutMinutes, report.volume), (45, 480));
      expect(report.records, 2);
    });

    test('steps: the best source of each day that has any', () async {
      await steps.set('2026-10-12', StepSource.sensor, 3000);
      await steps.set('2026-10-13', StepSource.sensor, 500);
      await steps.set('2026-10-13', StepSource.manual, 9000);
      final report = (await progress.lastDays(7)).report;
      expect(report.averageSteps, 6000);
      expect((report.steps.length, report.partialStepDays), (2, 1));
    });
  });

  Future<void> show(
    WidgetTester tester, {
    required Widget home,
    Future<void> Function()? arrange,
    Size size = const Size(420, 1600),
    double textScale = 1,
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await create();
      h.registerForScreens();
      locator.registerSingleton(progress);
      await arrange?.call();
    });
    addTearDown(() => tester.runAsync(h.dispose));
    await tester.pumpWidget(
      physiqueApp(home, locale: locale, textScale: textScale),
    );
    await settleStorage(tester);
  }

  Future<void> everything() async {
    await h.addConfig.setConfigBodyWeightUnit(BodyWeightUnit.lb);
    await h.targets.saveProfile(
      TargetProfile(
        standard: fixed(2000),
        training: fixed(2600),
        schedule: const {DateTime.monday: TargetDayType.training},
      ),
    );
    await eat(12, 2500, protein: 150);
    await eat(13, 2200, protein: 130);
    await weights.addEntry(
      WeightLogEntity(date: DateTime(2026, 10, 8), weightKg: 80),
    );
    await weights.addEntry(
      WeightLogEntity(date: DateTime(2026, 10, 13), weightKg: 79),
    );
    await workouts.saveSession(
      session('a', {
        bench: [done(60, 8)],
      }, start: DateTime(2026, 10, 12, 18)),
    );
    await steps.set('2026-10-13', StepSource.manual, 9000);
  }

  final today = Scaffold(
    body: Builder(
      builder: (context) => ListView(children: physiqueOSTodayCards(context)),
    ),
  );

  testWidgets('from Today to the report', (tester) async {
    await show(tester, home: today, arrange: everything);
    expect(
      find.text('Last 7 days: 2 logged · 2350 kcal a day'),
      findsOneWidget,
    );
    await tester.tapId('home-progress');
    for (final text in [
      '2 of 7 days logged',
      '2350 kcal',
      '2300 kcal',
      '2500 kcal of 2600 kcal',
      '2200 kcal of 2000 kcal',
      '−2.2 lbs',
      '60 min',
      '9,000',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    await tester.tapId('progress-days-30');
    expect(find.text('2 of 30 days logged'), findsOneWidget);
  });

  testWidgets('nothing to report: no card, and the page says so', (
    tester,
  ) async {
    await show(tester, home: today);
    expect(find.bySemanticsIdentifier('home-progress'), findsNothing);
    await tester.pumpWidget(physiqueApp(const ProgressScreen()));
    await settleStorage(tester);
    expect(find.text(_l10n.progressNothing), findsOneWidget);
  });

  for (final (name, locale, scale) in [
    ('twice the text size', const Locale('en'), 2.0),
    ('Arabic', const Locale('ar'), 1.0),
  ]) {
    testWidgets('fits a narrow phone with $name', (tester) async {
      await show(
        tester,
        home: const ProgressScreen(),
        arrange: everything,
        locale: locale,
        textScale: scale,
        size: const Size(320, 640),
      );
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView), const Offset(0, -900));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
