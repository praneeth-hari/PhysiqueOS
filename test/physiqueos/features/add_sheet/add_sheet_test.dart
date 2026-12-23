// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/body_weight_unit_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_gender_entity.dart';
import 'package:opennutritracker/core/presentation/widgets/add_item_bottom_sheet.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/features/add_activity/presentation/add_activity_screen.dart';
import 'package:opennutritracker/features/add_meal/presentation/add_meal_screen.dart';
import 'package:opennutritracker/features/add_meal/presentation/add_meal_type.dart';
import 'package:opennutritracker/features/add_meal/presentation/widgets/meal_search_bar.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/features/scanner/scanner_screen.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/add_sheet/add_sheet.dart';
import 'package:opennutritracker/physiqueos/features/add_sheet/add_water.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/data/meal_template_repository.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/presentation/meal_templates_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_plan.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_screen.dart';

import '../../../helpers/hive_test_setup.dart';
import '../../physique_app.dart';
import '../targets/goal_harness.dart';
import '../workouts/workout_activity_linker_test.dart' show linkerFor;
import '../workouts/workout_test.dart' show bench;

class _Home extends Fake implements HomeBloc {
  final _states = StreamController<HomeState>.broadcast(sync: true);
  final drunk = <int>[1000];

  @override
  DateTime currentDay = GoalHarness.day;

  @override
  HomeState get state => HomeLoadedState(
    showDisclaimerDialog: false,
    totalKcalDaily: 2000,
    totalKcalLeft: 2000,
    totalKcalSupplied: 0,
    totalKcalBurned: 0,
    totalCarbsIntake: 0,
    totalFatsIntake: 0,
    totalProteinsIntake: 0,
    totalCarbsGoal: 0,
    totalFatsGoal: 0,
    totalProteinsGoal: 0,
    userActivityList: const [],
    breakfastIntakeList: const [],
    lunchIntakeList: const [],
    dinnerIntakeList: const [],
    snackIntakeList: const [],
    usesImperialUnits: false,
    bodyWeightUnit: BodyWeightUnit.kg,
    userWeightKg: 70,
    breakfastKcalTarget: 0,
    lunchKcalTarget: 0,
    dinnerKcalTarget: 0,
    snackKcalTarget: 0,
    breakfastSharePct: 30,
    lunchSharePct: 30,
    dinnerSharePct: 30,
    snackSharePct: 10,
    userGender: UserGenderEntity.male,
    userCaloriesProfile: null,
    waterMlToday: drunk.fold(0, (sum, ml) => sum + ml),
    waterGoalMl: 3000,
    waterIntakes: const [],
  );

  @override
  Stream<HomeState> get stream => _states.stream;

  @override
  void add(HomeEvent event) {}

  @override
  Future<void> addWaterIntake(int amountMl) async {
    drunk.add(amountMl);
    _states.add(state);
  }

  @override
  Future<bool> undoLastWaterIntake() async {
    drunk.removeLast();
    _states
      ..add(HomeLoadingState())
      ..add(state);
    return true;
  }
}

void main() {
  setUpAll(registerHiveAdaptersOnce);

  late GoalHarness h;
  late WorkoutRepository workouts;
  late _Home home;
  late List<RouteSettings> opened;

  /// Opens upstream's sheet, which is where ours takes over.
  Future<void> show(
    WidgetTester tester, {
    DateTime? day,
    bool imperial = false,
    bool activities = true,
    double textScale = 1,
    Future<void> Function()? arrange,
  }) async {
    opened = [];
    home = _Home();
    await tester.runAsync(() async {
      h = await GoalHarness.create(physiqueOS: true);
      h.registerForScreens();
      workouts = WorkoutRepository(h.store);
      locator
        ..registerSingleton<HiveDBProvider>(h.db)
        ..registerSingleton<PhysiqueStore>(h.store)
        ..registerSingleton(workouts)
        ..registerSingleton(linkerFor(h, workouts))
        ..registerSingleton(MealTemplateRepository(h.store))
        ..allowReassignment = true
        ..registerSingleton<HomeBloc>(home);
      await arrange?.call();
    });
    addTearDown(() => tester.runAsync(h.dispose));
    await tester.pumpWidget(
      physiqueApp(
        textScale: textScale,
        Navigator(
          onGenerateRoute: (settings) {
            if (settings.name != '/') opened.add(settings);
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    builder: (_) => AddItemBottomSheet(
                      day: day ?? GoalHarness.day,
                      usesImperialUnits: imperial,
                      showActivityTracking: activities,
                      suggestedType: IntakeTypeEntity.lunch,
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await settleStorage(tester);
  }

  Finder id(String id) => find.bySemanticsIdentifier(id);

  Future<void> turn(WidgetTester tester, int steps) async {
    final controller = tester
        .widget<CupertinoPicker>(find.byType(CupertinoPicker))
        .scrollController!;
    controller.jumpToItem(controller.selectedItem + steps);
    await tester.pumpAndSettle();
  }

  testWidgets('water is added with a wheel, and the last taken back', (
    tester,
  ) async {
    await show(tester);
    expect(find.text('1 L of 3 L'), findsOneWidget);
    await turn(tester, 1);
    expect(find.text('Add 300 ml'), findsOneWidget);
    await tester.tapId('log-water-undo');
    expect(find.text('0 ml of 3 L'), findsOneWidget);
    expect(id('log-water-undo'), findsNothing);
    await tester.tapId('log-water-save');
    expect(home.drunk, [300]);
    expect(find.byType(AddSheet), findsNothing);
  });

  testWidgets('water is in fluid ounces for who uses them', (tester) async {
    await show(tester, imperial: true);
    await tester.tapId('log-water-save');
    expect(home.drunk.last, closeTo(237, 1));
  });

  testWidgets('the search and the scanner take the suggested meal', (
    tester,
  ) async {
    await show(tester);
    await tester.tapId('add-search');
    expect(opened.single.name, NavigationOptions.addMealRoute);
    final search = opened.single.arguments! as AddMealScreenArguments;
    expect(search.mealType, AddMealType.lunchType);
    expect(search.startsSearch, isTrue);
    expect(find.byType(AddSheet), findsNothing);
  });

  testWidgets('scans for the suggested meal', (tester) async {
    await show(tester);
    await tester.tapId('add-scan');
    expect(opened.single.name, NavigationOptions.scannerRoute);
    final scan = opened.single.arguments! as ScannerScreenArguments;
    expect(scan.day, GoalHarness.day);
    expect(scan.intakeTypeEntity, IntakeTypeEntity.lunch);
  });

  testWidgets('has every entry of upstream\'s sheet', (tester) async {
    await show(tester);
    await tester.tapId('add-meal');
    for (final meal in ['breakfast', 'lunch', 'dinner', 'snack']) {
      expect(id('add-item-$meal'), findsOneWidget);
    }
    expect(id('add-item-recipes'), findsOneWidget);
    expect(id('add-item-templates'), findsOneWidget);
    expect(find.text('Suggested'), findsOneWidget);
    await tester.tapId('add-item-dinner');
    final args = opened.single.arguments! as AddMealScreenArguments;
    expect(args.mealType, AddMealType.dinnerType);
    expect(args.startsSearch, isFalse);
  });

  testWidgets('leads to the meal templates', (tester) async {
    await show(tester);
    await tester.tapId('add-meal');
    await tester.tapId('add-item-templates');
    expect(find.byType(MealTemplatesScreen), findsOneWidget);
    expect(find.byType(AddSheet), findsNothing);
  });

  testWidgets('starts today\'s workout', (tester) async {
    await show(
      tester,
      arrange: () async {
        await workouts.saveRoutine(
          const Routine(
            id: 'push',
            name: 'Push',
            exercises: [
              SessionExercise(bench, [WorkoutSet()]),
            ],
          ),
        );
        await workouts.savePlan(
          TrainingPlan(
            weekdays: {GoalHarness.day.weekday},
            routineIds: const ['push'],
            since: GoalHarness.day,
          ),
          monday: DateTime(2026, 10, 12),
        );
      },
    );
    await tester.tapId('add-workout');
    await settleStorage(tester);
    await tester.tapId('add-workout-today');
    expect(find.byType(WorkoutScreen), findsOneWidget);
    final [session] = (await tester.runAsync(workouts.getSessions))!;
    expect(session.routineId, 'push');
  });

  testWidgets('goes back to a running workout, and starts no second', (
    tester,
  ) async {
    await show(
      tester,
      arrange: () => workouts.saveSession(
        WorkoutSession(
          id: 'now',
          name: 'Legs',
          start: DateTime(2026, 10, 14, 12),
          exercises: const [],
        ),
      ),
    );
    await tester.tapId('add-workout');
    await settleStorage(tester);
    expect(id('add-workout-empty'), findsNothing);
    await tester.tapId('add-workout-resume');
    expect(find.byType(WorkoutScreen), findsOneWidget);
    expect(await tester.runAsync(workouts.getSessions), hasLength(1));
  });

  testWidgets('another day has no water and starts no workout', (tester) async {
    final day = DateTime(2026, 10, 10);
    await show(tester, day: day);
    expect(id('add-water'), findsNothing);
    expect(id('add-item-lunch'), findsOneWidget);
    await tester.tapId('add-workout');
    await settleStorage(tester);
    expect(id('add-workout-empty'), findsNothing);
    await tester.tapId('add-item-activity');
    final args = opened.single.arguments! as AddActivityScreenArguments;
    expect(args.day, day);
  });

  testWidgets('hides activities for who does not track them (#277)', (
    tester,
  ) async {
    await show(tester, activities: false);
    await tester.tapId('add-workout');
    await settleStorage(tester);
    expect(id('add-workout-empty'), findsOneWidget);
    expect(id('add-item-activity'), findsNothing);
  });

  testWidgets('a search bar can start with the keyboard up', (tester) async {
    final text = ValueNotifier('');
    addTearDown(text.dispose);
    await tester.pumpWidget(
      physiqueApp(
        Scaffold(
          body: MealSearchBar(
            searchStringListener: text,
            onSearchSubmit: (_) {},
            onBarcodePressed: null,
            autofocus: true,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('fits a narrow phone with large text', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await show(tester, textScale: 2);
    expect(find.byType(AddWater), findsOneWidget);
    for (final part in ['add-meal', 'add-workout']) {
      await tester.tapId(part);
      await settleStorage(tester);
      expect(tester.takeException(), isNull, reason: part);
    }
  });
}
