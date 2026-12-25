// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/data/data_source/intake_data_source.dart';
import 'package:opennutritracker/core/data/data_source/recipe_data_source.dart';
import 'package:opennutritracker/core/data/repository/intake_repository.dart';
import 'package:opennutritracker/core/data/repository/recipe_repository.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_intake_usecase.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/data/meal_template_repository.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/log_intakes_usecase.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/presentation/meal_template_screen.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/presentation/meal_templates_screen.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/presentation/plan_import_screen.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/gym_page.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/routine_screen.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

import '../../../helpers/hive_test_setup.dart';
import '../../../helpers/test_l10n.dart';
import '../../physique_app.dart';
import '../meal_templates/log_intakes_usecase_test.dart' show logIntakes;
import '../targets/goal_harness.dart';
import '../workouts/workout_activity_linker_test.dart' show linkerFor;
import 'sample_plan.dart';

final _l10n = physiqueStringsFor(const Locale('en'));

void main() {
  late GoalHarness h;
  late WorkoutRepository workouts;
  late MealTemplateRepository templates;
  final sample = pdfOf(samplePages);

  setUpAll(() {
    registerHiveAdaptersOnce();
    PackageInfo.setMockInitialValues(
      appName: 'PhysiqueOS',
      packageName: 'com.example',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  Future<void> start(
    WidgetTester tester, {
    Size size = const Size(420, 4000),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      h = await GoalHarness.create(physiqueOS: true);
      h.registerForScreens();
      workouts = WorkoutRepository(h.store);
      templates = MealTemplateRepository(h.store);
      locator
        ..registerSingleton<HiveDBProvider>(h.db)
        ..registerSingleton<PhysiqueStore>(h.store)
        ..registerSingleton(workouts)
        ..registerSingleton(templates)
        ..registerSingleton(linkerFor(h, workouts))
        ..registerSingleton<LogIntakesUsecase>(logIntakes(h))
        ..registerSingleton(
          GetIntakeUsecase(
            IntakeRepository(IntakeDataSource(h.db)),
            RecipeRepository(RecipeDataSource(h.db)),
          ),
        );
    });
    addTearDown(() => tester.runAsync(h.dispose));
  }

  /// Opens the import over an empty page, and reads [file].
  Future<void> import(
    WidgetTester tester,
    Uint8List? file, {
    double textScale = 1,
  }) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      physiqueApp(
        textScale: textScale,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => PlanImportScreen(pick: () async => file),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.bySemanticsIdentifier('plan-import-pick'),
      find.byType(ListView),
      const Offset(0, -100),
    );
    await tester.tapId('plan-import-pick');
    // Read outside the test's clock, in an isolate.
    for (
      var i = 0;
      i < 200 && find.text(_l10n.planImportReading).evaluate().isNotEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await settleStorage(tester);
  }

  bool canSave(WidgetTester tester) =>
      tester
          .widget<FilledButton>(
            find.descendant(
              of: find.bySemanticsIdentifier('plan-import-save'),
              matching: find.byType(FilledButton),
            ),
          )
          .onPressed !=
      null;

  /// Leaves out the one exercise nobody knows.
  Future<void> complete(WidgetTester tester) async {
    await tester.tapId('plan-import-lift-4-1');
    await tester.tapId('plan-entry-remove');
  }

  Future<List<Routine>> routines(WidgetTester tester) async =>
      (await tester.runAsync(workouts.getRoutines))!;

  testWidgets('shows what the plan has, and saves nothing by itself', (
    tester,
  ) async {
    await start(tester);
    await import(tester, sample);

    expect(find.text('Monday'), findsOneWidget);
    expect(find.text('Legs + Core'), findsOneWidget);
    expect(find.text('Back squat'), findsOneWidget);
    expect(find.text('4 × 6–8 reps'), findsOneWidget);
    expect(find.text(_l10n.planImportInPlan('Squat')), findsOneWidget);
    expect(
      find.text('410 kcal · 20 g protein · 60 g carbs · 8 g fat'),
      findsOneWidget,
    );
    expect(find.text('Breakfast · 8:00 am'), findsOneWidget);
    // The plan says 9 sets on Thursday, and has 5.
    expect(find.text(_l10n.planImportSets(9, 5)), findsOneWidget);
    expect(find.textContaining('vitamins'), findsNothing);

    expect(find.text(_l10n.planImportFix), findsOneWidget);
    expect(canSave(tester), isFalse);
    expect(await routines(tester), isEmpty);
    expect(await tester.runAsync(templates.getAll), isEmpty);
  });

  testWidgets('a checked plan becomes routines, a week, templates and goals', (
    tester,
  ) async {
    await start(tester);
    await import(tester, sample);
    await complete(tester);
    expect(canSave(tester), isTrue);

    // "Pendulum squat or leg press"
    await tester.tapId('plan-import-lift-1-2');
    await tester.enterId('plan-entry-sets', '0');
    final done = find.descendant(
      of: find.bySemanticsIdentifier('plan-entry-done'),
      matching: find.byType(FilledButton),
    );
    expect(tester.widget<FilledButton>(done).onPressed, isNull);
    await tester.enterId('plan-entry-sets', '2');
    await tester.enterId('plan-entry-to', '15');
    await tester.tapId('plan-entry-done');
    expect(find.text('2 × 10–15 reps'), findsOneWidget);

    await tester.tapId('plan-import-meal-3');
    await tester.tapId('plan-entry-as-snack');
    await tester.enterId('plan-entry-kcal', '4,5');
    await tester.tapId('plan-entry-done');

    await tester.tapId('plan-import-save');
    expect(find.text(_l10n.planImportSaved), findsOneWidget);
    expect(find.byType(PlanImportScreen), findsNothing);

    final [everything, legs] = await routines(tester);
    expect(everything.name, 'Everything');
    expect(legs.name, 'Legs + Core');
    expect(legs.exercises.map((e) => e.exercise.id), [
      'back-squat',
      'leg-press',
    ]);
    expect(legs.exercises[1].goal, (from: 10, to: 15));
    expect(legs.exercises[1].sets.map((set) => set.count), [10, 10]);

    final plan = (await tester.runAsync(workouts.getPlan))!;
    expect(plan.weekdays, {1, 4});
    expect(plan.routineIds, [legs.id, everything.id]);

    final saved = (await tester.runAsync(templates.getAll))!;
    expect(saved.map((t) => t.name), [
      '1:00 pm · 200 g rice',
      '7:30 pm · Black tea',
      '8:00 am · Porridge',
      _l10n.planImportDay,
    ]);
    final day = saved.last;
    expect(day.isDay, isTrue);
    expect(day.kcal, 410 + 1050 + 4.5);
    expect(day.items.map((item) => item.type), [
      IntakeTypeEntity.breakfast,
      IntakeTypeEntity.lunch,
      IntakeTypeEntity.snack,
    ]);
    // Not in the plan, so not known.
    expect(day.items.last.meal.nutriments.proteins100, isNull);

    expect(
      (await tester.runAsync(h.targets.getProfile))!.standard,
      const DayTargets(
        kcal: FixedKcal(1462),
        macros: GramMacros(carbs: 240, fat: 17, protein: 60),
      ),
    );
  });

  testWidgets('the week plan and the goal are left alone when switched off', (
    tester,
  ) async {
    await start(tester);
    await import(tester, sample);
    await complete(tester);
    await tester.tapId('plan-import-week');
    await tester.tapId('plan-import-goal');
    await tester.tapId('plan-import-save');

    expect(await routines(tester), hasLength(2));
    expect(await tester.runAsync(workouts.getPlan), isNull);
    expect(await tester.runAsync(h.targets.getProfile), isNull);
  });

  testWidgets('a second import takes the place of the first', (tester) async {
    await start(tester);
    await import(tester, sample);
    expect(find.text(_l10n.planImportAgain), findsNothing);
    await complete(tester);
    await tester.tapId('plan-import-save');

    await import(
      tester,
      pdfOf([
        [
          (40, 40, 'Monday: Arms'),
          (40, 60, 'Wall curl: 3 x 10'),
          (40, 100, 'Meal'),
          (300, 100, 'Calories'),
          (40, 120, 'Breakfast idli'),
          (300, 120, '300'),
        ],
      ]),
    );
    expect(find.text(_l10n.planImportNew), findsOneWidget);
    expect(find.text(_l10n.planImportAgain), findsOneWidget);
    // It states no total for the day.
    expect(find.text(_l10n.planImportGoal), findsNothing);
    await tester.tapId('plan-import-save');

    expect((await routines(tester)).map((r) => r.name), ['Arms']);
    expect((await tester.runAsync(workouts.getPlan))!.weekdays, {1});
    expect((await tester.runAsync(templates.getAll))!.map((t) => t.kcal), [
      300,
      300,
    ]);
    expect(
      (await tester.runAsync(workouts.getExercises))!.map((e) => e.name),
      contains('Wall curl'),
    );
  });

  testWidgets('a meal without calories waits for them', (tester) async {
    await start(tester);
    await import(
      tester,
      pdfOf([
        [(40, 40, 'Lunch: rice and dal')],
      ]),
    );
    expect(find.text(_l10n.planImportNoKcal), findsOneWidget);
    expect(find.text(_l10n.planImportNoWorkouts), findsOneWidget);
    expect(canSave(tester), isFalse);

    await tester.tapId('plan-import-meal-1');
    await tester.enterId('plan-entry-kcal', '500');
    await tester.tapId('plan-entry-done');
    expect(find.text('500 kcal'), findsOneWidget);
    expect(canSave(tester), isTrue);
  });

  testWidgets('says why nothing was found', (tester) async {
    await start(tester);
    for (final (file, message) in [
      (null, null),
      (Uint8List(8), _l10n.planImportUnreadable),
      (pdfWith(['']), _l10n.planImportNoText),
      (pdfWith([''], trailer: '/Encrypt<</V 1>>'), _l10n.planImportLocked),
      (
        pdfOf([
          [(40, 40, 'A letter to a friend')],
        ]),
        _l10n.planImportNothing,
      ),
    ]) {
      await import(tester, file);
      expect(find.text(_l10n.planImportPick), findsOneWidget);
      if (message != null) expect(find.text(message), findsOneWidget);
    }
  });

  testWidgets('another PDF asks before it takes the place of the plan', (
    tester,
  ) async {
    await start(tester);
    await import(tester, sample);
    final again = find.bySemanticsIdentifier('plan-import-pick');
    await tester.dragUntilVisible(
      again,
      find.byType(ListView),
      const Offset(0, -300),
    );
    await tester.tapId('plan-import-pick');
    expect(find.text(l10nEn.discardChangesTitle), findsOneWidget);
    await tester.tap(find.text(l10nEn.dialogCancelLabel));
    await tester.pumpAndSettle();
    expect(again, findsOneWidget);
    expect(find.text(_l10n.planImportReading), findsNothing);
  });

  testWidgets('going back asks first', (tester) async {
    await start(tester);
    await import(tester, sample);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tapId('plan-import-discard');

    expect(find.byType(PlanImportScreen), findsNothing);
    expect(await routines(tester), isEmpty);
  });

  testWidgets('fits a small screen with large text', (tester) async {
    await start(tester, size: const Size(320, 640));
    await import(tester, sample, textScale: 2);
    await tester.dragUntilVisible(
      find.text('Back squat'),
      find.byType(ListView),
      const Offset(0, -100),
    );
    await tester.ensureVisible(
      find.bySemanticsIdentifier('plan-import-lift-1-1'),
    );
    await tester.pumpAndSettle();
    await tester.tapId('plan-import-lift-1-1');
    await tester.ensureVisible(find.bySemanticsIdentifier('plan-entry-done'));
    await tester.pumpAndSettle();
    await tester.tapId('plan-entry-done');
    expect(tester.takeException(), isNull);
  });

  testWidgets('is opened from the Gym tab and the meal templates', (
    tester,
  ) async {
    await start(tester);
    for (final (page, id) in [
      (const Scaffold(body: GymPage()), 'gym-import-plan'),
      (MealTemplatesScreen(day: GoalHarness.day), 'meal-template-import'),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(physiqueApp(page));
      await settleStorage(tester);
      await tester.tapId(id);
      expect(find.byType(PlanImportScreen), findsOneWidget);
    }
  });

  testWidgets('the goal of an exercise is shown, and stays when edited', (
    tester,
  ) async {
    await start(tester);
    await import(tester, sample);
    await complete(tester);
    await tester.tapId('plan-import-save');
    final legs = (await routines(tester)).last;

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(physiqueApp(RoutineScreen(routine: legs)));
    await settleStorage(tester);
    expect(find.text(_l10n.gymGoal('6–8 reps')), findsOneWidget);
    await tester.tapId('workout-add-set-1');
    await tester.tapId('routine-save');

    final squat = (await routines(tester)).last.exercises.first;
    expect(squat.sets, hasLength(5));
    expect(squat.goal, (from: 6, to: 8));
  });

  testWidgets('a meal is logged as one entry, all or part of it', (
    tester,
  ) async {
    await start(tester);
    await import(tester, sample);
    await complete(tester);
    await tester.tapId('plan-import-save');
    final rice = (await tester.runAsync(templates.getAll))!.first;

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      physiqueApp(MealTemplateScreen(template: rice, day: GoalHarness.day)),
    );
    await settleStorage(tester);
    expect(find.text('1050 kcal · 100 %'), findsOneWidget);
    await tester.tapId('meal-template-log');

    final logged = (await tester.runAsync(
      () => locator<GetIntakeUsecase>().getLunchIntakeByDay(GoalHarness.day),
    ))!.single;
    expect(logged.meal.name, '200 g rice + 100 g lentils');
    expect(logged.totalKcal, 1050);
    expect(logged.totalProteinsGram, 40);
  });
}
