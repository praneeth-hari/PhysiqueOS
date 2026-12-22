// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_ce/hive.dart';
import 'package:opennutritracker/core/data/data_source/config_data_source.dart';
import 'package:opennutritracker/core/data/data_source/remote_search_cache_data_source.dart';
import 'package:opennutritracker/core/data/data_source/tracked_day_data_source.dart';
import 'package:opennutritracker/core/data/data_source/user_activity_data_source.dart';
import 'package:opennutritracker/core/data/data_source/user_activity_dbo.dart';
import 'package:opennutritracker/core/data/data_source/user_data_source.dart';
import 'package:opennutritracker/core/data/dbo/config_dbo.dart';
import 'package:opennutritracker/core/data/dbo/intake_dbo.dart';
import 'package:opennutritracker/core/data/dbo/tracked_day_dbo.dart';
import 'package:opennutritracker/core/data/dbo/user_dbo.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/data/repository/tracked_day_repository.dart';
import 'package:opennutritracker/core/data/repository/user_activity_repository.dart';
import 'package:opennutritracker/core/data/repository/user_repository.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_activity_entity.dart';
import 'package:opennutritracker/core/domain/usecase/add_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/add_custom_activity_template_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/add_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/add_tracked_day_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/add_user_activity_usercase.dart';
import 'package:opennutritracker/core/domain/usecase/add_user_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/add_water_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_user_activity_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_water_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_custom_activity_templates_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_kcal_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_macro_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_tracked_day_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_user_activity_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_user_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_water_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/log_user_activity_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/set_day_boundary_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/update_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/update_user_activity_usecase.dart';
import 'package:opennutritracker/core/utils/calc/calorie_goal_calc.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/extensions.dart';
import 'package:opennutritracker/core/utils/tracked_day_reconciler.dart';
import 'package:opennutritracker/features/activity_detail/presentation/bloc/activity_detail_bloc.dart';
import 'package:opennutritracker/features/add_meal/data/repository/products_repository.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/calendar_day_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/diary_bloc.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/features/meal_detail/presentation/bloc/meal_detail_bloc.dart';
import 'package:opennutritracker/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:opennutritracker/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:opennutritracker/features/trends/presentation/bloc/trends_bloc.dart';

import '../../../fixture/meal_entity_fixtures.dart';
import '../../../fixture/physical_activity_entity_fixtures.dart';
import '../../../fixture/user_entity_fixtures.dart';
import '../../../helpers/fake_hive_db_provider.dart';
import '../../../helpers/hive_test_setup.dart';

/// Pins how upstream computes and stores goals (M3.0), before PhysiqueOS
/// Targets replace the goal use cases. With targets off, every one of these
/// must keep passing. They run upstream's real use cases and blocs over real
/// boxes, so an upstream sync that changes a rule fails here first.
///
/// Some pin upstream quirks rather than wishes; those say "quirk".

class _FakeHomeBloc extends Fake implements HomeBloc {
  @override
  void add(HomeEvent event) {}
}

/// Upstream's bloc, without the page reload it queues after a delete.
class _NoReloadHomeBloc extends HomeBloc {
  _NoReloadHomeBloc(
    super.getConfigUsecase,
    super.addConfigUsecase,
    super.getIntakeUsecase,
    super.deleteIntakeUsecase,
    super.updateIntakeUsecase,
    super.getUserActivityUsecase,
    super.deleteUserActivityUsecase,
    super.addTrackedDayUsecase,
    super.getKcalGoalUsecase,
    super.getMacroGoalUsecase,
    super.updateUserActivityUsecase,
    super.getUserUsecase,
    super.getWaterIntakeUsecase,
    super.addWaterIntakeUsecase,
    super.deleteWaterIntakeUsecase,
  );

  @override
  void add(HomeEvent event) {}
}

class _FakeDiaryBloc extends Fake implements DiaryBloc {
  @override
  void add(DiaryEvent event) {}
}

class _FakeCalendarDayBloc extends Fake implements CalendarDayBloc {
  @override
  void add(CalendarDayEvent event) {}
}

class _FakeTrendsBloc extends Fake implements TrendsBloc {
  @override
  TrendsState get state => const TrendsInitial();

  @override
  void add(TrendsEvent event) {}
}

class _FakeAddTemplate extends Fake
    implements AddCustomActivityTemplateUsecase {}

class _FakeGetTemplates extends Fake
    implements GetCustomActivityTemplatesUsecase {}

class _FakeSearchCache extends Fake implements RemoteSearchCacheDataSource {
  @override
  Future<void> touch(String code) async {}
}

class _FakeSetDayBoundary extends Fake implements SetDayBoundaryUsecase {}

class _FakeGetIntake extends Fake implements GetIntakeUsecase {}

class _FakeDeleteIntake extends Fake implements DeleteIntakeUsecase {}

class _FakeUpdateIntake extends Fake implements UpdateIntakeUsecase {}

class _FakeGetWater extends Fake implements GetWaterIntakeUsecase {}

class _FakeAddWater extends Fake implements AddWaterIntakeUsecase {}

class _FakeDeleteWater extends Fake implements DeleteWaterIntakeUsecase {}

class _FakeProducts extends Fake implements ProductsRepository {}

class _FakeContext extends Fake implements BuildContext {}

class _NoopAddIntake extends Fake implements AddIntakeUsecase {
  @override
  Future<void> addIntake(IntakeEntity intakeEntity) async {}
}

typedef _Goals = ({double kcal, double carbs, double fat, double protein});

/// What 100 burned kcal add to a day: 60/25/15 percent at 4/9/4 kcal per
/// gram. Written out, not computed with `MacroCalc`, so a change there fails.
const _bonusOf100Kcal = (kcal: 100.0, carbs: 15.0, fat: 25 / 9, protein: 3.75);

final _user = UserEntityFixtures.youngSedentaryMaleWantingToMaintainWeight;

void main() {
  final day = DateTime(2026, 10, 14);
  final yesterday = DateTime(2026, 10, 13);
  var boxTag = 0;

  late FakeHiveDBProvider db;
  late ConfigDataSource configDataSource;
  late AddTrackedDayUsecase addTrackedDay;
  late GetKcalGoalUsecase getKcalGoal;
  late GetMacroGoalUsecase getMacroGoal;
  late GetTrackedDayUsecase getTrackedDay;
  late GetUserUsecase getUser;
  late GetConfigUsecase getConfig;
  late AddConfigUsecase addConfig;
  late AddUserActivityUsecase addActivity;
  late HomeBloc homeBloc;
  late ActivityDetailBloc activityDetailBloc;
  late SettingsBloc settingsBloc;
  late ProfileBloc profileBloc;
  late MealDetailBloc mealDetailBloc;

  setUpAll(registerHiveAdaptersOnce);

  setUp(() async {
    DayBoundaryCalc.clock = () => DateTime(2026, 10, 14, 13);
    GetIt.instance
      ..registerSingleton<HomeBloc>(_FakeHomeBloc())
      ..registerSingleton<DiaryBloc>(_FakeDiaryBloc())
      ..registerSingleton<CalendarDayBloc>(_FakeCalendarDayBloc())
      ..registerSingleton<TrendsBloc>(_FakeTrendsBloc());

    final tag = boxTag++;
    Future<Box<T>> open<T>(String name) =>
        Hive.openBox<T>('goal_baseline_${name}_$tag', bytes: Uint8List(0));
    db = FakeHiveDBProvider(
      configBox: await open<ConfigDBO>('config'),
      intakeBox: await open<IntakeDBO>('intake'),
      trackedDayBox: await open<TrackedDayDBO>('day'),
      userActivityBox: await open<UserActivityDBO>('activity'),
      userBox: await open<UserDBO>('user'),
    );
    configDataSource = ConfigDataSource(db);
    await configDataSource.initializeConfig();
    final configRepository = ConfigRepository(configDataSource);
    final userRepository = UserRepository(UserDataSource(db));
    await userRepository.updateUserData(_user);
    final activityRepository = UserActivityRepository(
      UserActivityDataSource(db),
    );
    final trackedDayRepository = TrackedDayRepository(TrackedDayDataSource(db));

    addTrackedDay = AddTrackedDayUsecase(trackedDayRepository);
    getTrackedDay = GetTrackedDayUsecase(trackedDayRepository);
    getKcalGoal = GetKcalGoalUsecase(
      userRepository,
      configRepository,
      activityRepository,
    );
    getMacroGoal = GetMacroGoalUsecase(configRepository);
    getUser = GetUserUsecase(userRepository);
    getConfig = GetConfigUsecase(configRepository);
    addConfig = AddConfigUsecase(configRepository);
    addActivity = AddUserActivityUsecase(activityRepository);

    homeBloc = _NoReloadHomeBloc(
      getConfig,
      addConfig,
      _FakeGetIntake(),
      _FakeDeleteIntake(),
      _FakeUpdateIntake(),
      GetUserActivityUsecase(activityRepository),
      DeleteUserActivityUsecase(activityRepository, configRepository),
      addTrackedDay,
      getKcalGoal,
      getMacroGoal,
      UpdateUserActivityUsecase(activityRepository, getUser),
      getUser,
      _FakeGetWater(),
      _FakeAddWater(),
      _FakeDeleteWater(),
    );
    activityDetailBloc = ActivityDetailBloc(
      getUser,
      addActivity,
      addTrackedDay,
      getKcalGoal,
      getMacroGoal,
      _FakeAddTemplate(),
      _FakeGetTemplates(),
    );
    settingsBloc = SettingsBloc(
      getConfig,
      addConfig,
      addTrackedDay,
      getKcalGoal,
      getMacroGoal,
      _FakeSearchCache(),
      getTrackedDay,
      _FakeSetDayBoundary(),
    );
    profileBloc = ProfileBloc(
      getUser,
      AddUserUsecase(userRepository),
      addTrackedDay,
      getConfig,
      getKcalGoal,
    );
    mealDetailBloc = MealDetailBloc(
      _NoopAddIntake(),
      addTrackedDay,
      getKcalGoal,
      getMacroGoal,
      getTrackedDay,
      _FakeProducts(),
      _FakeSearchCache(),
    );
  });

  tearDown(() async {
    DayBoundaryCalc.clock = DateTime.now;
    await homeBloc.close();
    await activityDetailBloc.close();
    await settingsBloc.close();
    await profileBloc.close();
    await mealDetailBloc.close();
    await GetIt.instance.reset();
  });

  /// 40% carbs, 30% protein, 30% fat, so a goal split by the user's
  /// percentages differs from one split by upstream's default 60/25/15.
  Future<void> useCustomSplit() =>
      addConfig.setConfigMacroGoalPct(0.4, 0.3, 0.3);

  Future<void> logActivity(double kcal, {String? externalId}) =>
      LogUserActivityUsecase(
        addActivity,
        addTrackedDay,
        getKcalGoal,
        getMacroGoal,
      ).logActivity(
        UserActivityEntity(
          externalId ?? 'manual',
          60,
          kcal,
          DateTime(2026, 10, 14, 9),
          PhysicalActivityFixtures.moderateBicycling,
          externalId: externalId,
        ),
        day: day,
      );

  _Goals stored(DateTime day) {
    final row = db.trackedDayBox.get(day.toParsedDay())!;
    return (
      kcal: row.calorieGoal,
      carbs: row.carbsGoal!,
      fat: row.fatGoal!,
      protein: row.proteinGoal!,
    );
  }

  /// The goals Home shows: computed now, not read from the row.
  Future<_Goals> shownOnHome() async {
    final kcal = await getKcalGoal.getKcalGoal();
    return (
      kcal: kcal,
      carbs: await getMacroGoal.getCarbsGoal(kcal),
      fat: await getMacroGoal.getFatsGoal(kcal),
      protein: await getMacroGoal.getProteinsGoal(kcal),
    );
  }

  _Goals split(double kcal, double carbs, double fat, double protein) => (
    kcal: kcal,
    carbs: kcal * carbs / 4,
    fat: kcal * fat / 9,
    protein: kcal * protein / 4,
  );

  _Goals plus(_Goals base, _Goals bonus, [double times = 1]) => (
    kcal: base.kcal + bonus.kcal * times,
    carbs: base.carbs + bonus.carbs * times,
    fat: base.fat + bonus.fat * times,
    protein: base.protein + bonus.protein * times,
  );

  void expectGoals(_Goals actual, _Goals expected) {
    expect(actual.kcal, closeTo(expected.kcal, 1e-6), reason: 'kcal');
    expect(actual.carbs, closeTo(expected.carbs, 1e-6), reason: 'carbs');
    expect(actual.fat, closeTo(expected.fat, 1e-6), reason: 'fat');
    expect(actual.protein, closeTo(expected.protein, 1e-6), reason: 'protein');
  }

  double baseKcal() => CalorieGoalCalc.getTotalKcalGoal(_user, 0);
  _Goals defaultBase() => split(baseKcal(), 0.6, 0.25, 0.15);
  _Goals customBase() => split(baseKcal(), 0.4, 0.3, 0.3);

  group('base goals', () {
    test('use the default 60/25/15 split when none is set', () async {
      expectGoals(await shownOnHome(), defaultBase());
    });

    test("use the user's split and kcal adjustment when set", () async {
      await useCustomSplit();
      await addConfig.setConfigKcalAdjustment(150);

      expectGoals(await shownOnHome(), split(baseKcal() + 150, 0.4, 0.3, 0.3));
    });
  });

  group('activity bonus (R2)', () {
    // Upstream stores the activity before it creates the day, so a day
    // created from "today's goal" would count the activity twice.
    for (final (name, log) in <(String, Future<void> Function())>[
      ('LogUserActivityUsecase', () => logActivity(100)),
      ('an imported workout', () => logActivity(100, externalId: 'hc-1')),
      (
        'the activity screen',
        () => activityDetailBloc.persistActivity(
          '60',
          100,
          PhysicalActivityFixtures.moderateBicycling,
          day,
        ),
      ),
    ]) {
      test('$name creates the day from the base and counts once', () async {
        await log();

        expect(db.userActivityBox.length, 1);
        expectGoals(stored(day), plus(defaultBase(), _bonusOf100Kcal));
      });

      test("$name splits the bonus 60/25/15 whatever the user's "
          'split', () async {
        await useCustomSplit();

        await log();

        expectGoals(stored(day), plus(customBase(), _bonusOf100Kcal));
      });
    }

    test('adds to a day that exists already', () async {
      await settingsBloc.updateTrackedDay(day);

      await logActivity(100);

      expectGoals(stored(day), plus(defaultBase(), _bonusOf100Kcal));
    });

    test('follows an edit and is given back on delete', () async {
      await useCustomSplit();
      await logActivity(100, externalId: 'hc-1');
      UserActivityEntity activity() => UserActivityEntity.fromUserActivityDBO(
        db.userActivityBox.values.single,
      );

      // An imported workout scales with its duration: 60 → 90 → 30 minutes.
      await homeBloc.updateUserActivityItem(activity(), 90);
      expectGoals(stored(day), plus(customBase(), _bonusOf100Kcal, 1.5));

      await homeBloc.updateUserActivityItem(activity(), 30);
      expectGoals(stored(day), plus(customBase(), _bonusOf100Kcal, 0.5));

      await homeBloc.deleteUserActivityItem(activity());
      expect(db.userActivityBox, isEmpty);
      expectGoals(stored(day), customBase());
    });

    test('moves with the day boundary, past the goal use cases', () async {
      await useCustomSplit();
      await logActivity(100);

      // The 09:00 activity is on the day before under a 10:00 boundary.
      await moveDayBoundary(db, configDataSource, 10, 0);

      expectGoals(stored(day), customBase());
      expectGoals(stored(yesterday), plus(customBase(), _bonusOf100Kcal));
    });
  });

  group('Home and the stored day', () {
    test('agree with the default split', () async {
      await logActivity(100);

      expectGoals(await shownOnHome(), stored(day));
    });

    test('quirk: disagree on macros, not kcal, with a custom split and an '
        'activity', () async {
      await useCustomSplit();
      await logActivity(100);

      final home = await shownOnHome();
      expectGoals(home, split(baseKcal() + 100, 0.4, 0.3, 0.3));
      expect(home.kcal, closeTo(stored(day).kcal, 1e-6));
      // 100 kcal of carbs: 10 g by the user's split, 15 g in the row.
      expect(stored(day).carbs - home.carbs, closeTo(5, 1e-6));
    });

    test("quirk: saving settings re-splits the bonus by the user's split, so "
        'deleting the activity leaves the base macros off', () async {
      await useCustomSplit();
      await logActivity(100);

      await settingsBloc.updateTrackedDay(day);
      expectGoals(stored(day), split(baseKcal() + 100, 0.4, 0.3, 0.3));

      await homeBloc.deleteUserActivityItem(
        UserActivityEntity.fromUserActivityDBO(
          db.userActivityBox.values.single,
        ),
      );
      expect(stored(day).kcal, closeTo(baseKcal(), 1e-6));
      expect(stored(day).carbs, closeTo(customBase().carbs - 5, 1e-6));
    });
  });

  group('other days', () {
    test('keep their goals when settings change', () async {
      await settingsBloc.updateTrackedDay(yesterday);

      await useCustomSplit();
      await settingsBloc.updateTrackedDay(day);

      expectGoals(stored(yesterday), defaultBase());
      expectGoals(stored(day), customBase());
    });

    test("quirk: a past day created by a meal takes today's activity "
        'energy', () async {
      await logActivity(100);

      await mealDetailBloc.addIntake(
        _FakeContext(),
        'g',
        '100',
        IntakeTypeEntity.lunch,
        MealEntityFixtures.mealOne,
        yesterday,
      );

      expect(stored(yesterday).kcal, closeTo(baseKcal() + 100, 1e-6));
    });
  });

  test("quirk: a weight change updates today's kcal but not its "
      'macros', () async {
    // ProfileBloc reads the real clock, so this test does too.
    DayBoundaryCalc.clock = DateTime.now;
    final today = DateTime.now();
    await settingsBloc.updateTrackedDay(today);
    final before = db.trackedDayBox.values.single;
    final (kcal, carbs) = (before.calorieGoal, before.carbsGoal);

    final heavier = await getUser.getUserData()
      ..weightKG = 90;
    await profileBloc.updateUser(heavier);

    final after = db.trackedDayBox.values.single;
    expect(
      after.calorieGoal,
      closeTo(CalorieGoalCalc.getTotalKcalGoal(heavier, 0), 1e-6),
    );
    expect(after.calorieGoal, greaterThan(kcal + 1));
    expect(after.carbsGoal, carbs);
  });
}
