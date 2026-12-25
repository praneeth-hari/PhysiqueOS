// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_ce/hive.dart';
import 'package:opennutritracker/core/data/data_source/config_data_source.dart';
import 'package:opennutritracker/core/data/data_source/custom_activity_template_data_source.dart';
import 'package:opennutritracker/core/data/data_source/custom_meal_data_source.dart';
import 'package:opennutritracker/core/data/data_source/favourite_meal_data_source.dart';
import 'package:opennutritracker/core/data/data_source/intake_data_source.dart';
import 'package:opennutritracker/core/data/data_source/recipe_data_source.dart';
import 'package:opennutritracker/core/data/data_source/remote_search_cache_data_source.dart';
import 'package:opennutritracker/core/data/data_source/tracked_day_data_source.dart';
import 'package:opennutritracker/core/data/data_source/user_activity_data_source.dart';
import 'package:opennutritracker/core/data/data_source/user_activity_dbo.dart';
import 'package:opennutritracker/core/data/data_source/user_data_source.dart';
import 'package:opennutritracker/core/data/data_source/weight_log_data_source.dart';
import 'package:opennutritracker/core/data/dbo/config_dbo.dart';
import 'package:opennutritracker/core/data/dbo/favourite_meal_dbo.dart';
import 'package:opennutritracker/core/data/dbo/intake_dbo.dart';
import 'package:opennutritracker/core/data/dbo/tracked_day_dbo.dart';
import 'package:opennutritracker/core/data/dbo/user_dbo.dart';
import 'package:opennutritracker/core/data/dbo/weight_log_dbo.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/data/repository/custom_activity_template_repository.dart';
import 'package:opennutritracker/core/data/repository/favourite_meal_repository.dart';
import 'package:opennutritracker/core/data/repository/intake_repository.dart';
import 'package:opennutritracker/core/data/repository/recipe_repository.dart';
import 'package:opennutritracker/core/data/repository/tracked_day_repository.dart';
import 'package:opennutritracker/core/data/repository/user_activity_repository.dart';
import 'package:opennutritracker/core/data/repository/user_repository.dart';
import 'package:opennutritracker/core/data/repository/weight_log_repository.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/entity/profile_entity.dart';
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
import 'package:opennutritracker/core/domain/usecase/get_kcal_goal_breakdown_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_kcal_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_macro_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_tracked_day_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_user_activity_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_user_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_water_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/log_user_activity_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/set_day_boundary_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/switch_profile_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/update_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/update_user_activity_usecase.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/extensions.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/secure_app_storage_provider.dart';
import 'package:opennutritracker/core/utils/tracked_day_reconciler.dart';
import 'package:opennutritracker/features/activity_detail/presentation/bloc/activity_detail_bloc.dart';
import 'package:opennutritracker/features/add_meal/data/repository/products_repository.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/calendar_day_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/diary_bloc.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/features/meal_detail/presentation/bloc/meal_detail_bloc.dart';
import 'package:opennutritracker/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:opennutritracker/features/settings/domain/usecase/export_data_usecase.dart';
import 'package:opennutritracker/features/settings/domain/usecase/import_data_usecase.dart';
import 'package:opennutritracker/features/settings/presentation/bloc/export_import_bloc.dart';
import 'package:opennutritracker/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:opennutritracker/features/trends/presentation/bloc/trends_bloc.dart';
import 'package:opennutritracker/physiqueos/core/backup/backup_contributor.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/targets/data/target_repository.dart';
import 'package:opennutritracker/physiqueos/features/targets/data/targets_backup.dart';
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
  DateTime currentDay = GoalHarness.day;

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

  @override
  int get count => 0;

  @override
  Future<int> getStorageSizeBytes() async => 0;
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

/// Every box of the app in memory, one set per profile, as the real provider
/// keeps them. A closed in-memory box would lose its data, so none closes.
class GoalHarnessHive extends FakeHiveDBProvider {
  final int tag;
  bool broken = false;
  String suffix = '';
  final _sets = <String, _ProfileBoxes>{};

  GoalHarnessHive._(
    this.tag, {
    super.appConfigBox,
    super.customMealBox,
    super.cachedOffMealBox,
    super.recipeBox,
    super.customActivityTemplateBox,
    super.waterIntakeBox,
    super.fastingBox,
  }) : super(activeProfileId: '');

  static Future<GoalHarnessHive> open(int tag) async {
    final db = GoalHarnessHive._(
      tag,
      appConfigBox: await _open('app', tag),
      customMealBox: await _open('customMeal', tag),
      cachedOffMealBox: await _open('cachedMeal', tag),
      recipeBox: await _open('recipe', tag),
      customActivityTemplateBox: await _open('template', tag),
      waterIntakeBox: await _open('water', tag),
      fastingBox: await _open('fasting', tag),
    );
    await db._openSet('');
    return db;
  }

  static Future<Box<T>> _open<T>(String name, int tag) =>
      Hive.openBox<T>('goal_${name}_$tag', bytes: Uint8List(0));

  Future<void> _openSet(String suffix) async {
    Future<Box<T>> box<T>(String name) =>
        _open(HiveDBProvider.boxNameFor(name, suffix), tag);
    _sets[suffix] ??= (
      config: await box<ConfigDBO>(HiveDBProvider.configBoxName),
      intake: await box<IntakeDBO>(HiveDBProvider.intakeBoxName),
      day: await box<TrackedDayDBO>(HiveDBProvider.trackedDayBoxName),
      activity: await box<UserActivityDBO>(HiveDBProvider.userActivityBoxName),
      user: await box<UserDBO>(HiveDBProvider.userBoxName),
      weight: await box<WeightLogDBO>(HiveDBProvider.weightLogBoxName),
      favourite: await box<FavouriteMealDBO>(
        HiveDBProvider.favouriteMealBoxName,
      ),
    );
  }

  _ProfileBoxes get _set => _sets[suffix]!;

  @override
  Box<ConfigDBO> get configBox => _set.config;
  @override
  Box<IntakeDBO> get intakeBox => _set.intake;
  @override
  Box<TrackedDayDBO> get trackedDayBox => _set.day;
  @override
  Box<UserActivityDBO> get userActivityBox => _set.activity;
  @override
  Box<UserDBO> get userBox => _set.user;
  @override
  Box<WeightLogDBO> get weightLogBox => _set.weight;
  @override
  Box<FavouriteMealDBO> get favouriteMealBox => _set.favourite;

  @override
  Future<void> switchProfile(String profileId, String boxSuffix) async {
    await _openSet(boxSuffix);
    activeProfileId = profileId;
    suffix = boxSuffix;
    notifyListeners();
  }

  @override
  Future<Box<E>> openScopedBox<E>(String baseName, String boxSuffix) async =>
      broken
      ? throw StateError('disk full')
      : _open(HiveDBProvider.boxNameFor(baseName, boxSuffix), tag);

  @override
  Future<void> closeScopedBox<E>(String baseName, String boxSuffix) async {}
}

typedef _ProfileBoxes = ({
  Box<ConfigDBO> config,
  Box<IntakeDBO> intake,
  Box<TrackedDayDBO> day,
  Box<UserActivityDBO> activity,
  Box<UserDBO> user,
  Box<WeightLogDBO> weight,
  Box<FavouriteMealDBO> favourite,
});

class _FakeSecureStorage extends Fake implements SecureAppStorageProvider {
  @override
  Future<void> setActiveProfileId(String profileId) async {}
}

/// Same shape as upstream's `import_data_usecase_upsert_test.dart`.
final class _PickedFile extends PlatformFile {
  @override
  final Uri uri;

  _PickedFile(this.uri);

  @override
  String get name => 'backup.zip';

  @override
  Never get xFile => throw UnimplementedError();

  @override
  int? lengthSync() => null;

  @override
  Future<int> length() => File(path!).length();

  @override
  Future<Uint8List> readAsBytes() => File(path!).readAsBytes();

  @override
  Stream<Uint8List> readAsByteStream() => File(path!).openRead().cast();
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
  late final PhysiqueStore store;
  late final TargetRepository targets;
  late final TargetService service;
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

  /// What the backup has besides upstream's files.
  late final List<BackupContributor> contributors = [
    TargetsBackupContributor(targets),
  ];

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
    db = await GoalHarnessHive.open(tag);
    configDataSource = ConfigDataSource(db);
    await configDataSource.initializeConfig();
    final configRepository = ConfigRepository(configDataSource);
    final userRepository = UserRepository(UserDataSource(db));
    await userRepository.updateUserData(user);
    final activityRepository = UserActivityRepository(
      UserActivityDataSource(db),
    );
    final trackedDayRepository = TrackedDayRepository(TrackedDayDataSource(db));

    store = PhysiqueStore(db, activeBoxSuffix: () => db.suffix);
    targets = TargetRepository(store);
    service = TargetService(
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

  /// Registers what the Targets screens look up.
  void registerForScreens() => GetIt.instance
    ..registerSingleton<TargetRepository>(targets)
    ..registerSingleton<TargetService>(service)
    ..registerSingleton<AddTrackedDayUsecase>(addTrackedDay)
    ..registerSingleton<GetUserUsecase>(getUser)
    ..registerSingleton<GetConfigUsecase>(
      GetConfigUsecase(ConfigRepository(configDataSource)),
    )
    ..registerSingleton<GetKcalGoalBreakdownUsecase>(
      GetKcalGoalBreakdownUsecase(
        UserRepository(UserDataSource(db)),
        ConfigRepository(configDataSource),
        UserActivityRepository(UserActivityDataSource(db)),
      ),
    )
    ..registerSingleton<SettingsBloc>(settingsBloc);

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

  /// Opens the profile whose boxes end in [suffix] with upstream's use case.
  Future<void> switchTo(String suffix) => SwitchProfileUsecase(
    db,
    _FakeSecureStorage(),
    configDataSource,
  ).switchProfile(profile(suffix));

  static ProfileEntity profile(String suffix) => ProfileEntity(
    id: suffix,
    name: suffix,
    createdAt: DateTime(2026),
    boxSuffix: suffix,
  );

  ExportDataUsecase exporter(List<BackupContributor> contributors) =>
      ExportDataUsecase(
        UserActivityRepository(UserActivityDataSource(db)),
        IntakeRepository(IntakeDataSource(db)),
        TrackedDayRepository(TrackedDayDataSource(db)),
        RecipeRepository(RecipeDataSource(db)),
        CustomMealDataSource(db),
        WeightLogRepository(WeightLogDataSource(db)),
        CustomActivityTemplateRepository(CustomActivityTemplateDataSource(db)),
        ConfigRepository(configDataSource),
        _favourites,
        backupContributors: contributors,
      );

  FavouriteMealRepository get _favourites => FavouriteMealRepository(
    FavouriteMealDataSource(db),
    CustomMealDataSource(db),
    RecipeDataSource(db),
  );

  /// The JSON backup, as Settings makes it.
  Future<Archive> exportBackup() => exporter(contributors).assembleArchive(
    format: ExportFormat.json,
    userActivityJsonFileName: ExportImportBloc.userActivityJsonFileName,
    userIntakeJsonFileName: ExportImportBloc.userIntakeJsonFileName,
    trackedDayJsonFileName: ExportImportBloc.trackedDayJsonFileName,
    recipeJsonFileName: ExportImportBloc.recipeJsonFileName,
    weightLogJsonFileName: ExportImportBloc.weightLogJsonFileName,
    customActivityTemplateJsonFileName:
        ExportImportBloc.customActivityTemplateJsonFileName,
  );

  /// Imports [archive] through a zip in [dir], then brings today up to date as
  /// `ExportImportBloc` does.
  Future<void> importBackup(Archive archive, Directory dir) async {
    final zip = File('${dir.path}/backup.zip')
      ..writeAsBytesSync(ZipEncoder().encode(archive));
    await importer(() async => _PickedFile(zip.uri), contributors).importData(
      ExportImportBloc.userActivityJsonFileName,
      ExportImportBloc.userIntakeJsonFileName,
      ExportImportBloc.trackedDayJsonFileName,
      ExportImportBloc.recipeJsonFileName,
      ExportImportBloc.weightLogJsonFileName,
      ExportImportBloc.customActivityTemplateJsonFileName,
    );
    await settingsBloc.updateTrackedDay(day);
  }

  ImportDataUsecase importer(
    PickImportFile pickFile,
    List<BackupContributor> contributors,
  ) => ImportDataUsecase(
    UserActivityRepository(UserActivityDataSource(db)),
    IntakeRepository(IntakeDataSource(db)),
    TrackedDayRepository(TrackedDayDataSource(db)),
    RecipeRepository(RecipeDataSource(db)),
    WeightLogRepository(WeightLogDataSource(db)),
    CustomActivityTemplateRepository(CustomActivityTemplateDataSource(db)),
    ConfigRepository(configDataSource),
    _favourites,
    pickFile: pickFile,
    restoreTrackedDays:
        (
          write, {
          required importedDayKeys,
          required importedActivities,
          required keyedByOffsetMinutes,
        }) => restoreTrackedDays(
          db,
          configDataSource,
          write: write,
          importedDayKeys: importedDayKeys,
          importedActivities: importedActivities,
          keyedByOffsetMinutes: keyedByOffsetMinutes,
        ),
    backupContributors: contributors,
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

  /// What the row of [day] says was eaten.
  double eatenOn(DateTime day) =>
      db.trackedDayBox.get(day.toParsedDay())!.caloriesTracked;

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
