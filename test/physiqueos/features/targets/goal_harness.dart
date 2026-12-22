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
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/extensions.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/features/activity_detail/presentation/bloc/activity_detail_bloc.dart';
import 'package:opennutritracker/features/add_meal/data/repository/products_repository.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/calendar_day_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/diary_bloc.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/features/meal_detail/presentation/bloc/meal_detail_bloc.dart';
import 'package:opennutritracker/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:opennutritracker/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:opennutritracker/features/trends/presentation/bloc/trends_bloc.dart';

import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/targets/data/target_repository.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_service.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/usecase/physique_add_tracked_day_usecase.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/usecase/physique_get_kcal_goal_usecase.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/usecase/physique_get_macro_goal_usecase.dart';

import '../../../fixture/meal_entity_fixtures.dart';
import '../../../fixture/physical_activity_entity_fixtures.dart';
import '../../../fixture/user_entity_fixtures.dart';
import '../../../helpers/fake_hive_db_provider.dart';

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

/// Adds PhysiqueOS's own boxes, in memory.
class GoalHarnessHive extends FakeHiveDBProvider {
  final int tag;
  bool broken = false;

  GoalHarnessHive(
    this.tag, {
    super.configBox,
    super.intakeBox,
    super.trackedDayBox,
    super.userActivityBox,
    super.userBox,
  });

  @override
  Future<Box<E>> openScopedBox<E>(String baseName, String boxSuffix) async =>
      broken
      ? throw StateError('disk full')
      : Hive.openBox<E>(
          'goal_${HiveDBProvider.boxNameFor(baseName, boxSuffix)}_$tag',
          bytes: Uint8List(0),
        );
}

typedef Goals = ({double kcal, double carbs, double fat, double protein});

/// What 100 burned kcal add to a day: 60/25/15 percent at 4/9/4 kcal per
/// gram. Written out, not computed with `MacroCalc`, so a change there fails.
const bonusOf100Kcal = (kcal: 100.0, carbs: 15.0, fat: 25 / 9, protein: 3.75);

Goals plus(Goals base, Goals bonus, [double times = 1]) => (
  kcal: base.kcal + bonus.kcal * times,
  carbs: base.carbs + bonus.carbs * times,
  fat: base.fat + bonus.fat * times,
  protein: base.protein + bonus.protein * times,
);

/// [kcal] split by the given fractions.
Goals split(double kcal, double carbs, double fat, double protein) => (
  kcal: kcal,
  carbs: kcal * carbs / 4,
  fat: kcal * fat / 9,
  protein: kcal * protein / 4,
);

void expectGoals(Goals actual, Goals expected) {
  expect(actual.kcal, closeTo(expected.kcal, 1e-6), reason: 'kcal');
  expect(actual.carbs, closeTo(expected.carbs, 1e-6), reason: 'carbs');
  expect(actual.fat, closeTo(expected.fat, 1e-6), reason: 'fat');
  expect(actual.protein, closeTo(expected.protein, 1e-6), reason: 'protein');
}

/// Upstream's real blocs and use cases over in-memory boxes, at 13:00 on
/// 14 October 2026. The user is 25 years, 180 cm, 80 kg, male, maintaining.
class GoalHarness {
  static final day = DateTime(2026, 10, 14);
  static final yesterday = DateTime(2026, 10, 13);
  static final user =
      UserEntityFixtures.youngSedentaryMaleWantingToMaintainWeight;
  static var _tag = 0;

  late final GoalHarnessHive db;
  late final ConfigDataSource configDataSource;
  late final TargetRepository targets;
  late final AddConfigUsecase addConfig;
  late final AddTrackedDayUsecase addTrackedDay;
  late final GetKcalGoalUsecase getKcalGoal;
  late final GetMacroGoalUsecase getMacroGoal;
  late final GetUserUsecase getUser;
  late final AddUserActivityUsecase _addActivity;
  late final HomeBloc homeBloc;
  late final ActivityDetailBloc activityDetailBloc;
  late final SettingsBloc settingsBloc;
  late final ProfileBloc profileBloc;
  late final MealDetailBloc mealDetailBloc;

  GoalHarness._();

  /// With [physiqueOS], the three goal use cases are PhysiqueOS's
  /// replacements, as `registerPhysiqueOS` installs them.
  static Future<GoalHarness> create({required bool physiqueOS}) async {
    final harness = GoalHarness._();
    await harness._init(physiqueOS);
    return harness;
  }

  set storageBroken(bool broken) => db.broken = broken;

  Future<void> _init(bool physiqueOS) async {
    DayBoundaryCalc.clock = () => DateTime(2026, 10, 14, 13);
    GetIt.instance
      ..registerSingleton<HomeBloc>(_FakeHomeBloc())
      ..registerSingleton<DiaryBloc>(_FakeDiaryBloc())
      ..registerSingleton<CalendarDayBloc>(_FakeCalendarDayBloc())
      ..registerSingleton<TrendsBloc>(_FakeTrendsBloc());

    final tag = _tag++;
    Future<Box<T>> open<T>(String name) =>
        Hive.openBox<T>('goal_baseline_${name}_$tag', bytes: Uint8List(0));
    db = GoalHarnessHive(
      tag,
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
    await userRepository.updateUserData(user);
    final activityRepository = UserActivityRepository(
      UserActivityDataSource(db),
    );
    final trackedDayRepository = TrackedDayRepository(TrackedDayDataSource(db));

    targets = TargetRepository(PhysiqueStore(db, activeBoxSuffix: () => ''));
    final service = TargetService(
      targets,
      userRepository,
      configRepository,
      activityRepository,
      trackedDayRepository,
    );
    addTrackedDay = physiqueOS
        ? PhysiqueAddTrackedDayUsecase(trackedDayRepository, service)
        : AddTrackedDayUsecase(trackedDayRepository);
    final getTrackedDay = GetTrackedDayUsecase(trackedDayRepository);
    getKcalGoal = physiqueOS
        ? PhysiqueGetKcalGoalUsecase(
            userRepository,
            configRepository,
            activityRepository,
            service,
          )
        : GetKcalGoalUsecase(
            userRepository,
            configRepository,
            activityRepository,
          );
    getMacroGoal = physiqueOS
        ? PhysiqueGetMacroGoalUsecase(configRepository, service)
        : GetMacroGoalUsecase(configRepository);
    getUser = GetUserUsecase(userRepository);
    final getConfig = GetConfigUsecase(configRepository);
    addConfig = AddConfigUsecase(configRepository);
    _addActivity = AddUserActivityUsecase(activityRepository);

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
      _addActivity,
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
  }

  Future<void> dispose() async {
    DayBoundaryCalc.clock = DateTime.now;
    await homeBloc.close();
    await activityDetailBloc.close();
    await settingsBloc.close();
    await profileBloc.close();
    await mealDetailBloc.close();
    await GetIt.instance.reset();
  }

  /// 40% carbs, 30% protein, 30% fat, so a goal split by the user's
  /// percentages differs from one split by upstream's default 60/25/15.
  Future<void> useCustomSplit() =>
      addConfig.setConfigMacroGoalPct(0.4, 0.3, 0.3);

  Future<void> logActivity(double kcal, {String? externalId, DateTime? on}) {
    final label = on ?? day;
    return LogUserActivityUsecase(
      _addActivity,
      addTrackedDay,
      getKcalGoal,
      getMacroGoal,
    ).logActivity(
      UserActivityEntity(
        externalId ?? 'manual',
        60,
        kcal,
        label.add(const Duration(hours: 9)),
        PhysicalActivityFixtures.moderateBicycling,
        externalId: externalId,
      ),
      day: label,
    );
  }

  Future<void> logOnActivityScreen(double kcal) =>
      activityDetailBloc.persistActivity(
        '60',
        kcal,
        PhysicalActivityFixtures.moderateBicycling,
        day,
      );

  Future<void> logMeal(DateTime day) => mealDetailBloc.addIntake(
    _FakeContext(),
    'g',
    '100',
    IntakeTypeEntity.lunch,
    MealEntityFixtures.mealOne,
    day,
  );

  UserActivityEntity get onlyActivity =>
      UserActivityEntity.fromUserActivityDBO(db.userActivityBox.values.single);

  Goals stored(DateTime day) {
    final row = db.trackedDayBox.get(day.toParsedDay())!;
    return (
      kcal: row.calorieGoal,
      carbs: row.carbsGoal!,
      fat: row.fatGoal!,
      protein: row.proteinGoal!,
    );
  }

  /// The goals Home shows: computed now, not read from the row.
  Future<Goals> shownOnHome() async {
    final kcal = await getKcalGoal.getKcalGoal();
    return (
      kcal: kcal,
      carbs: await getMacroGoal.getCarbsGoal(kcal),
      fat: await getMacroGoal.getFatsGoal(kcal),
      protein: await getMacroGoal.getProteinsGoal(kcal),
    );
  }
}
