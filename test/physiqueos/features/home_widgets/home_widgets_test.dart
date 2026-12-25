// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/core/data/data_source/intake_data_source.dart';
import 'package:opennutritracker/core/data/data_source/recipe_data_source.dart';
import 'package:opennutritracker/core/data/data_source/water_intake_data_source.dart';
import 'package:opennutritracker/core/data/repository/intake_repository.dart';
import 'package:opennutritracker/core/data/repository/recipe_repository.dart';
import 'package:opennutritracker/core/data/repository/water_intake_repository.dart';
import 'package:opennutritracker/core/domain/usecase/add_water_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_kcal_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_macro_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_profiles_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_water_intake_usecase.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/widget/calorie_widget_labels.dart';
import 'package:opennutritracker/core/utils/widget/calorie_widget_snapshot.dart';
import 'package:opennutritracker/core/utils/widget/calorie_widget_writer.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/home_widgets/data/physique_calorie_widget_store.dart';
import 'package:opennutritracker/physiqueos/features/home_widgets/data/widget_reader.dart';
import 'package:opennutritracker/physiqueos/features/home_widgets/data/widget_store.dart';
import 'package:opennutritracker/physiqueos/features/home_widgets/domain/home_widgets.dart';
import 'package:opennutritracker/physiqueos/features/home_widgets/presentation/widget_taps.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_plan.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout_plan.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

import '../../../helpers/hive_test_setup.dart';
import '../../physique_app.dart';
import '../targets/goal_harness.dart';
import '../workouts/week_screens_test.dart' show NoProfiles;
import '../workouts/workout_activity_linker_test.dart' show linkerFor;

/// What the phone keeps for the widgets, in memory.
class FakeWidgetStore implements WidgetStore {
  final values = <String, String>{};
  final _taps = StreamController<Uri>.broadcast();
  Uri? launchedBy;
  int redraws = 0;
  bool isBroken = false;

  Map<String, dynamic> get numbers =>
      jsonDecode(values[HomeWidgets.numbersName]!) as Map<String, dynamic>;

  void tap(String page, int drawn) => _taps.add(uriOf(page, drawn));

  static Uri uriOf(String page, int drawn) =>
      Uri.parse('physiqueos://widget/$page?drawn=$drawn');

  @override
  Future<String?> read(String name) async =>
      isBroken ? throw StateError('no phone') : values[name];

  @override
  Future<void> write(String name, String? value) async =>
      value == null ? values.remove(name) : values[name] = value;

  @override
  Future<void> redraw() async => redraws++;

  @override
  Future<Uri?> launchTap() async => launchedBy;

  @override
  Stream<Uri> get taps => _taps.stream;
}

class _Snapshot extends Fake implements CalorieWidgetSnapshot {}

class _Labels extends Fake implements CalorieWidgetLabels {}

class _UpstreamStore extends Fake implements CalorieWidgetStore {
  final calls = <String>[];
  bool isBroken = false;

  Future<void> _call(String name) async {
    calls.add(name);
    if (isBroken) throw StateError('no phone');
  }

  @override
  Future<void> write(
    CalorieWidgetSnapshot snapshot,
    CalorieWidgetLabels labels, {
    int? generation,
  }) => _call('write');

  @override
  Future<void> clear() => _call('clear');

  @override
  Future<void> relabel(S s) => _call('relabel');
}

final _l10n = physiqueStringsFor(const Locale('en'));

/// Today is Wednesday 14 October 2026.
void main() {
  late GoalHarness h;
  late FakeWidgetStore phone;
  late HomeWidgets widgets;
  late WorkoutRepository workouts;
  late GetWaterIntakeUsecase water;
  late int reloads;

  setUpAll(registerHiveAdaptersOnce);

  /// With a plan, Monday, Wednesday, Friday and Saturday are for training.
  Future<void> setUpApp({bool withPlan = true}) async {
    h = await GoalHarness.create(physiqueOS: true);
    h.registerForScreens();
    workouts = WorkoutRepository(h.store);
    final waters = WaterIntakeRepository(WaterIntakeDataSource(h.db));
    water = GetWaterIntakeUsecase(waters);
    reloads = 0;
    phone = FakeWidgetStore();
    widgets = HomeWidgets(
      phone,
      read: WidgetReader(locator).read,
      hasUserData: h.getUser.hasUserData,
      addWater: AddWaterIntakeUsecase(waters).addEntry,
      onWater: () => reloads++,
    );
    locator
      ..registerSingleton<GetProfilesUsecase>(NoProfiles())
      ..registerSingleton<HiveDBProvider>(h.db)
      ..registerSingleton<PhysiqueStore>(h.store)
      ..registerSingleton(workouts)
      ..registerSingleton(linkerFor(h, workouts))
      ..registerSingleton(water)
      ..registerSingleton(
        GetIntakeUsecase(
          IntakeRepository(IntakeDataSource(h.db)),
          RecipeRepository(RecipeDataSource(h.db)),
        ),
      )
      ..registerSingleton<GetKcalGoalUsecase>(h.getKcalGoal)
      ..registerSingleton<GetMacroGoalUsecase>(h.getMacroGoal)
      ..registerSingleton(widgets);
    if (!withPlan) return;
    final days = WorkoutPlan.upperLower.workouts;
    for (final day in days) {
      await workouts.saveRoutine(
        Routine(id: day.routineId, name: day.name, exercises: day.exercises),
      );
    }
    await workouts.savePlan(
      TrainingPlan(
        weekdays: const {1, 3, 5, 6},
        routineIds: [for (final day in days) day.routineId],
        since: DateTime(2026, 10, 5),
      ),
      monday: DateTime(2026, 10, 12),
    );
  }

  Map<String, dynamic> dayAt(int index) =>
      (phone.numbers['days'] as List<dynamic>)[index] as Map<String, dynamic>;

  Map<String, dynamic> workoutAt(int index) =>
      dayAt(index)['workout'] as Map<String, dynamic>;

  String drinks(List<int> amounts) => jsonEncode([
    for (final (index, ml) in amounts.indexed)
      {
        'id': 'widget-$index',
        'at': DateTime(2026, 10, 14, 9 + index).millisecondsSinceEpoch,
        'ml': ml,
      },
  ]);

  Future<List<int>> drunk() async => [
    for (final entry in await water.getEntriesForDay(
      GoalHarness.day,
      dayStartOffsetTotalMinutes: 0,
    ))
      entry.amountMl,
  ];

  group('the numbers', () {
    tearDown(() => h.dispose());

    test('are those of Today, and of the six days after it', () async {
      await setUpApp();
      await widgets.publish();
      expect(phone.redraws, 1);
      expect(phone.numbers['openApp'], isNotEmpty);
      expect(phone.numbers['addFood'], _l10n.widgetAddFood);
      expect((phone.numbers['water'] as Map)['drinks'], [
        {'ml': 250, 'label': '250 ml'},
        {'ml': 500, 'label': '500 ml'},
      ]);
      final days = (phone.numbers['days'] as List).cast<Map<String, dynamic>>();
      expect(days.map((day) => day['day']), [
        for (var day = 14; day <= 20; day++) '2026-10-$day',
      ]);
      final goal = await h.getKcalGoal.getKcalGoal();
      for (final day in days) {
        final food = day['food'] as Map<String, dynamic>;
        expect(
          food['left'],
          NumberFormat.decimalPattern('en').format(goal.round()),
        );
        expect(food['share'], 0);
        expect(food['isOver'], isFalse);
        expect(food['macros'], hasLength(3));
      }
    });

    test('a workout counts for the goal of today only', () async {
      await setUpApp();
      await h.logActivity(300);
      await widgets.publish();
      final today = (dayAt(0)['food'] as Map)['left'] as String;
      final tomorrow = (dayAt(1)['food'] as Map)['left'] as String;
      int kcal(String text) => int.parse(text.replaceAll(',', ''));
      expect(kcal(today), greaterThan(kcal(tomorrow)));
    });

    test("have today's workout, and the next one on a day off", () async {
      await setUpApp();
      await widgets.publish();
      final due = workoutAt(0);
      expect(due['title'], PlanDay.lowerA.name);
      expect(due['label'], _l10n.weekToday);
      expect(due['button'], _l10n.todayStart);
      expect(due['canStart'], isTrue);
      expect(
        [for (final day in due['week'] as List) (day as Map)['state']],
        ['missed', 'rest', 'planned', 'rest', 'planned', 'planned', 'rest'],
      );
      final free = workoutAt(1);
      expect(free['title'], _l10n.weekRest);
      expect(free['detail'], _l10n.todayNext('Fri', PlanDay.upperB.name));
      expect(free['button'], isNull);
      // Sunday's next workout is in the week after.
      expect(
        workoutAt(4)['detail'],
        _l10n.todayNext('Mon', PlanDay.upperA.name),
      );
    });

    test('offer to go on with a running workout', () async {
      await setUpApp();
      final exercises = PlanDay.lowerA.exercises;
      await workouts.saveSession(
        WorkoutSession(
          id: 'now',
          name: 'Legs',
          start: DateTime(2026, 10, 14, 12, 30),
          exercises: exercises,
        ),
      );
      await widgets.publish();
      expect(workoutAt(0)['title'], 'Legs');
      expect(workoutAt(0)['button'], _l10n.todayResume);
      expect(workoutAt(0)['canStart'], isTrue);
    });

    test('without a plan lead to making one', () async {
      await setUpApp(withPlan: false);
      await widgets.publish();
      expect(workoutAt(0)['title'], _l10n.weekPlan);
      expect(workoutAt(0)['button'], _l10n.todayPlan);
      expect(workoutAt(0)['canStart'], isNull);
    });

    test('a widget that fails is no trouble for the app', () async {
      await setUpApp();
      phone.isBroken = true;
      await widgets.publish();
      expect(phone.values, isEmpty);
      phone.isBroken = false;
      await widgets.publish();
      expect(phone.redraws, 1);
    });
  });

  test("follow every change that upstream's widget is told", () async {
    await setUpApp();
    addTearDown(h.dispose);
    final upstream = _UpstreamStore();
    final store = PhysiqueCalorieWidgetStore(upstream, widgets);
    await store.write(_Snapshot(), _Labels());
    expect(phone.numbers, contains('days'));
    await store.clear();
    expect(phone.numbers, isNot(contains('days')));
    await store.relabel(CalorieWidgetLabels.appStrings());
    expect(phone.numbers, contains('days'));
    // Also when upstream's own widget fails.
    upstream.isBroken = true;
    await expectLater(store.clear(), throwsStateError);
    expect(phone.numbers, isNot(contains('days')));
    expect(upstream.calls, ['write', 'clear', 'relabel', 'clear']);
  });

  group('water logged on a widget', () {
    tearDown(() => h.dispose());

    test('is taken over once, at the time of the tap', () async {
      await setUpApp();
      phone.values[HomeWidgets.drinksName] = drinks([250, 500]);
      await widgets.publish();
      expect(await drunk(), unorderedEquals([250, 500]));
      expect(reloads, 1);
      expect(phone.values, isNot(contains(HomeWidgets.drinksName)));
      expect(dayAt(0)['waterMl'], 750);

      // As after a crash before it was removed: the same drinks, not more.
      phone.values[HomeWidgets.drinksName] = drinks([250, 500]);
      await widgets.publish();
      expect(dayAt(0)['waterMl'], 750);
    });

    test('that nobody can read is dropped', () async {
      await setUpApp();
      phone.values[HomeWidgets.drinksName] = '[{"id": 1}, 2';
      await widgets.publish();
      expect(await drunk(), isEmpty);
      expect(phone.values, isNot(contains(HomeWidgets.drinksName)));
      expect(phone.redraws, 1);
    });
  });

  test('a deleted profile leaves nothing on the home screen', () async {
    await setUpApp();
    addTearDown(h.dispose);
    phone.values[HomeWidgets.drinksName] = drinks([250]);
    // Also not when an update was on its way.
    final update = widgets.publish();
    await widgets.clear();
    await update;
    expect(phone.numbers, isNot(contains('days')));
    expect(phone.numbers, isNot(contains('water')));
    expect(phone.numbers['openApp'], isNotEmpty);
    expect(phone.values, isNot(contains(HomeWidgets.drinksName)));
  });

  group('a tap', () {
    late List<String> opened;
    late int added;

    Future<void> show(WidgetTester tester, {String? launchedBy}) async {
      opened = [];
      added = 0;
      await tester.runAsync(setUpApp);
      addTearDown(() => tester.runAsync(h.dispose));
      if (launchedBy != null) {
        phone.launchedBy = FakeWidgetStore.uriOf(launchedBy, 10);
      }
      await tester.pumpWidget(
        physiqueApp(
          WidgetTaps(
            onOpen: opened.add,
            onAdd: () => added++,
            child: const Scaffold(body: Text('main')),
          ),
        ),
      );
      await settleStorage(tester);
    }

    testWidgets('that started the app is followed', (tester) async {
      await show(tester, launchedBy: 'gym');
      expect(opened, ['nav-gym']);
      phone.tap('today', 11);
      await settleStorage(tester);
      expect(opened, ['nav-gym', 'nav-home']);
    });

    testWidgets("on Start starts today's workout, and only once", (
      tester,
    ) async {
      await show(tester);
      phone.tap('start', 10);
      await settleStorage(tester);
      expect(find.byType(WorkoutScreen), findsOneWidget);
      phone.tap('start', 10);
      await settleStorage(tester);
      final [running] = (await tester.runAsync(workouts.getSessions))!;
      expect(running.routineId, PlanDay.lowerA.routineId);

      // Another one goes on with it.
      phone.tap('start', 11);
      await settleStorage(tester);
      expect(await tester.runAsync(workouts.getSessions), hasLength(1));
      expect(find.byType(WorkoutScreen), findsOneWidget);

      // What is open stays open, but for adding food.
      phone.tap('today', 12);
      await settleStorage(tester);
      expect(find.byType(WorkoutScreen), findsOneWidget);
      phone.tap('add', 13);
      await settleStorage(tester);
      expect(find.byType(WorkoutScreen), findsNothing);
      expect(added, 1);
    });

    testWidgets('on something unknown does nothing', (tester) async {
      await show(tester);
      phone.tap('elsewhere', 10);
      await settleStorage(tester);
      expect(opened, isEmpty);
    });
  });

  test('Android has what the app counts on', () {
    const main = 'android/app/src/main';
    const kotlin =
        '$main/kotlin/com/opennutritracker/ont/opennutritracker/'
        'PhysiqueWidgetData.kt';
    final data = File(kotlin).readAsStringSync();
    expect(data, contains('"${HomeWidgets.numbersName}"'));
    expect(data, contains('"${HomeWidgets.drinksName}"'));

    final manifest = File('$main/AndroidManifest.xml').readAsStringSync();
    final receiver = HomeWidgetStore.receiver.split('.').last;
    expect(manifest, contains('android:name=".$receiver"'));
    for (final kind in ['calories', 'water', 'workout', 'today']) {
      expect(manifest, contains('@xml/physique_widget_${kind}_info'));
      final info = File('$main/res/xml/physique_widget_${kind}_info.xml');
      expect(info.readAsStringSync(), contains('previewImage'));
      final preview = File(
        '$main/res/drawable-nodpi/physique_widget_preview_$kind.png',
      );
      expect(preview.existsSync(), isTrue);
    }
  });
}
