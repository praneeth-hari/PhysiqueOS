// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/data/data_source/tracked_day_data_source.dart';
import 'package:opennutritracker/core/data/data_source/user_data_source.dart';
import 'package:opennutritracker/core/data/data_source/water_intake_data_source.dart';
import 'package:opennutritracker/core/data/data_source/weight_log_data_source.dart';
import 'package:opennutritracker/core/data/repository/tracked_day_repository.dart';
import 'package:opennutritracker/core/data/repository/user_repository.dart';
import 'package:opennutritracker/core/data/repository/water_intake_repository.dart';
import 'package:opennutritracker/core/data/repository/weight_log_repository.dart';
import 'package:opennutritracker/core/domain/entity/weight_log_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_tracked_day_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_water_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_weight_log_usecase.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/trends/presentation/bloc/trends_bloc.dart';
import 'package:opennutritracker/features/trends/presentation/trends_page.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/records_screen.dart';

import '../../../helpers/hive_test_setup.dart';
import '../../physique_app.dart';
import '../targets/goal_harness.dart';

final _squat = builtInExercises.firstWhere(
  (exercise) => exercise.kind == ExerciseKind.weighted,
);

WorkoutSession _session(int daysAgo) {
  final start = DateTime(2026, 10, 14 - daysAgo, 9);
  return WorkoutSession(
    id: 'ago-$daysAgo',
    name: 'Legs',
    start: start,
    end: start.add(const Duration(hours: 1)),
    exercises: [
      SessionExercise(_squat, const [
        WorkoutSet(weightKg: 60, count: 10, isDone: true),
      ]),
    ],
  );
}

void main() {
  setUpAll(registerHiveAdaptersOnce);

  late GoalHarness h;
  late WorkoutRepository workouts;
  late WeightLogRepository weights;
  late TrendsBloc bloc;

  Future<void> show(
    WidgetTester tester, {
    double textScale = 1,
    double? goalKg,
    Future<void> Function()? prepare,
  }) async {
    await tester.runAsync(() async {
      h = await GoalHarness.create(physiqueOS: true);
      h.registerForScreens();
      workouts = WorkoutRepository(h.store);
      weights = WeightLogRepository(WeightLogDataSource(h.db));
      bloc = TrendsBloc(
        GetTrackedDayUsecase(TrackedDayRepository(TrackedDayDataSource(h.db))),
        GetWeightLogUsecase(weights),
        h.getUser,
        locator<GetConfigUsecase>(),
        GetWaterIntakeUsecase(
          WaterIntakeRepository(WaterIntakeDataSource(h.db)),
        ),
      );
      locator.unregister<TrendsBloc>();
      locator
        ..registerSingleton<HiveDBProvider>(h.db)
        ..registerSingleton<PhysiqueStore>(h.store)
        ..registerSingleton(workouts)
        ..registerSingleton<TrendsBloc>(bloc);
      final user = await h.getUser.getUserData();
      user.targetWeightKg = goalKg;
      await UserRepository(UserDataSource(h.db)).updateUserData(user);
      await prepare?.call();
    });
    addTearDown(
      () => tester.runAsync(() async {
        await bloc.close();
        await h.dispose();
      }),
    );
    tester.view
      ..physicalSize = const Size(824, 1800)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      physiqueApp(const Scaffold(body: TrendsPage()), textScale: textScale),
    );
    await settleStorage(tester);
  }

  Finder inTile(String id, String text) => find.descendant(
    of: find.bySemanticsIdentifier(id),
    matching: find.text(text),
  );

  testWidgets('shows the training of the chosen time above the food', (
    tester,
  ) async {
    await show(
      tester,
      goalKg: 75,
      prepare: () async {
        for (final ago in [1, 6, 13, 60, 200]) {
          await workouts.saveSession(_session(ago));
        }
        for (final (month, kg) in [(9, 68.0), (10, 70.0)]) {
          await weights.addEntry(
            WeightLogEntity(date: DateTime(2026, month), weightKg: kg),
          );
        }
      },
    );

    expect(inTile('trends-weeks', '3'), findsOneWidget);
    expect(inTile('trends-workouts', '4'), findsOneWidget);
    await tester.tapId('trends-year');
    expect(inTile('trends-workouts', '5'), findsOneWidget);
    await tester.tapId('trends-month');
    expect(inTile('trends-workouts', '3'), findsOneWidget);

    expect(find.text('Goal: 75 kg'), findsOneWidget);
    expect(find.text('2 kg gained, 5 kg to go'), findsOneWidget);
    expect(inTile('trends-best-1', '60 kg for 10'), findsOneWidget);
    await tester.tapId('trends-records');
    expect(find.byType(RecordsScreen), findsOneWidget);
  });

  testWidgets('a new workout shows after coming back to the page', (
    tester,
  ) async {
    await show(tester);
    expect(inTile('trends-workouts', '0'), findsOneWidget);
    expect(find.textContaining('No workouts in this time'), findsOneWidget);
    expect(find.text('Log your weight to see it here.'), findsOneWidget);
    expect(find.bySemanticsIdentifier('trends-records'), findsNothing);

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
    await tester.pumpAndSettle();
    await tester.runAsync(() => workouts.saveSession(_session(0)));
    navigator.pop();
    await settleStorage(tester);

    expect(inTile('trends-workouts', '1'), findsOneWidget);
    expect(inTile('trends-weeks', '1'), findsOneWidget);
  });

  testWidgets('keeps every card of upstream, and its place on a change', (
    tester,
  ) async {
    await show(tester);
    final list = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.bySemanticsIdentifier('trends-food-30'),
      200,
      scrollable: list,
    );
    final place = tester.state<ScrollableState>(list).position.pixels;
    expect(place, greaterThan(0));
    await tester.tapId('trends-food-30');
    expect((bloc.state as TrendsLoaded).rangeDays, 30);
    expect(
      tester.state<ScrollableState>(list).position.pixels,
      greaterThanOrEqualTo(place),
    );
    expect(find.byType(LineChart), findsWidgets);
    await tester.scrollUntilVisible(
      find.bySemanticsIdentifier('trends-log-weight'),
      200,
      scrollable: list,
    );
  });

  testWidgets('fits large text', (tester) async {
    await show(
      tester,
      textScale: 2,
      prepare: () => workouts.saveSession(_session(1)),
    );
    await tester.scrollUntilVisible(
      find.bySemanticsIdentifier('trends-best-1'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
  });
}
