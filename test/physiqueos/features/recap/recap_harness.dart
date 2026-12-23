// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:opennutritracker/core/data/data_source/tracked_day_data_source.dart';
import 'package:opennutritracker/core/data/data_source/user_activity_data_source.dart';
import 'package:opennutritracker/core/data/data_source/water_intake_data_source.dart';
import 'package:opennutritracker/core/data/data_source/weight_log_data_source.dart';
import 'package:opennutritracker/core/data/dbo/tracked_day_dbo.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/data/repository/tracked_day_repository.dart';
import 'package:opennutritracker/core/data/repository/user_activity_repository.dart';
import 'package:opennutritracker/core/data/repository/water_intake_repository.dart';
import 'package:opennutritracker/core/data/repository/weight_log_repository.dart';
import 'package:opennutritracker/core/domain/entity/user_activity_entity.dart';
import 'package:opennutritracker/core/domain/entity/water_intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/weight_log_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/extensions.dart';
import 'package:opennutritracker/physiqueos/features/progress/domain/progress_service.dart';
import 'package:opennutritracker/physiqueos/features/recap/domain/recap_service.dart';
import 'package:opennutritracker/physiqueos/features/steps/data/step_repository.dart';
import 'package:opennutritracker/physiqueos/features/steps/domain/daily_steps.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout_activity_linker.dart';

import '../../../fixture/physical_activity_entity_fixtures.dart';
import '../targets/goal_harness.dart';
import '../workouts/workout_activity_linker_test.dart' show linkerFor;
import '../workouts/workout_test.dart' show bench, done, session;

/// Real storage and services. The week is that of Monday 12 October 2026, and
/// the last one that of 5 October.
class RecapHarness {
  static final monday = DateTime(2026, 10, 12);

  final GoalHarness h;
  late final workouts = WorkoutRepository(h.store);
  late final steps = StepRepository(h.store);
  late final weights = WeightLogRepository(WeightLogDataSource(h.db));
  late final water = WaterIntakeRepository(WaterIntakeDataSource(h.db));
  late final activities = UserActivityRepository(UserActivityDataSource(h.db));
  late final trackedDays = TrackedDayRepository(TrackedDayDataSource(h.db));
  late final WorkoutActivityLinker linker = linkerFor(h, workouts);
  late final progress = ProgressService(
    trackedDays,
    activities,
    weights,
    h.targets,
    workouts,
    steps,
    GetConfigUsecase(ConfigRepository(h.configDataSource)),
    water,
  );
  late final recaps = RecapService(progress, linker);

  RecapHarness._(this.h);

  static Future<RecapHarness> create() async =>
      RecapHarness._(await GoalHarness.create(physiqueOS: true));

  static void setNow(DateTime now) => DayBoundaryCalc.clock = () => now;

  /// A day's row, with goals of 2000 kcal and 150 g protein.
  Future<void> eat(DateTime day, double kcal, {double protein = 0}) =>
      h.db.trackedDayBox.put(
        day.toParsedDay(),
        TrackedDayDBO(
          day: day,
          calorieGoal: 2000,
          caloriesTracked: kcal,
          carbsGoal: 220,
          carbsTracked: kcal / 10,
          fatGoal: 60,
          fatTracked: kcal / 36,
          proteinGoal: 150,
          proteinTracked: protein,
        ),
      );

  Future<void> train(
    String id,
    DateTime start, {
    int minutes = 60,
    ActivityLink link = ActivityLink.none,
  }) async {
    await workouts.saveSession(
      session(
        id,
        {
          bench: [done(60, 8)],
        },
        start: start,
        minutes: minutes,
        effort: 7,
        link: link,
      ),
    );
    await linker.link(id);
  }

  Future<void> logActivity(
    String id,
    DateTime start,
    double kcal, {
    double minutes = 30,
    bool isImported = false,
    double? reportedKcal,
  }) => activities.addUserActivity(
    UserActivityEntity(
      id,
      minutes,
      kcal,
      start,
      PhysicalActivityFixtures.moderateBicycling,
      externalId: isImported ? id : null,
      sourceReportedKcal: reportedKcal,
    ),
  );

  Future<void> drink(DateTime at, int ml) =>
      water.addEntry(WaterIntakeEntity(id: '$at', dateTime: at, amountMl: ml));

  Future<void> weigh(DateTime day, double kg) =>
      weights.addEntry(WeightLogEntity(date: day, weightKg: kg));

  /// A full week from [monday] on.
  Future<void> fillWeek(DateTime monday) async {
    DateTime at(int day, [int hour = 0]) =>
        DateTime(monday.year, monday.month, monday.day + day, hour);
    const kcal = [1980.0, 2050.0, 1690.0, 2010.0, 2105.0, 2350.0, 1930.0];
    for (final (i, kcal) in kcal.indexed) {
      await eat(at(i), kcal, protein: i == 2 ? 110 : 145);
      await steps.set(
        DayBoundaryCalc.dayKeyOf(at(i), null),
        StepSource.manual,
        7000 + i * 470,
      );
      await drink(at(i, 12), 2100);
    }
    for (final (day, minutes) in [
      (0, 62),
      (1, 48),
      (3, 71),
      (4, 55),
      (5, 52),
    ]) {
      await train(
        'session-${at(day)}',
        at(day, 18),
        minutes: minutes,
        link: ActivityLink.pending,
      );
    }
    await weigh(at(0), 80.4);
    await weigh(at(6), 80);
  }
}
