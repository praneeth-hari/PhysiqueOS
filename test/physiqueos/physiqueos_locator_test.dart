// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_ce/hive.dart';
import 'package:opennutritracker/core/data/data_source/custom_meal_data_source.dart';
import 'package:opennutritracker/core/data/data_source/water_intake_data_source.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/data/repository/profile_repository.dart';
import 'package:opennutritracker/core/data/repository/tracked_day_repository.dart';
import 'package:opennutritracker/core/data/repository/user_activity_repository.dart';
import 'package:opennutritracker/core/data/repository/user_repository.dart';
import 'package:opennutritracker/core/domain/entity/profile_entity.dart';
import 'package:opennutritracker/core/domain/usecase/add_tracked_day_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_all_user_data_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_profile_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_kcal_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_macro_goal_usecase.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/widget/calorie_widget_writer.dart';
import 'package:opennutritracker/features/add_meal/data/data_sources/sp_food_data_source.dart';
import 'package:opennutritracker/features/fasting/data/data_source/fasting_data_source.dart';
import 'package:opennutritracker/features/settings/data/tip_store.dart';
import 'package:opennutritracker/physiqueos/core/backup/backup_contributor.dart';
import 'package:opennutritracker/physiqueos/core/backup/custom_meals_backup.dart';
import 'package:opennutritracker/physiqueos/core/backup/water_fasting_backup.dart';
import 'package:opennutritracker/physiqueos/core/store/json_records.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/core/tip/noop_tip_store.dart';
import 'package:opennutritracker/physiqueos/features/indian_food/data/offline_catalog_food_data_source.dart';
import 'package:opennutritracker/physiqueos/features/settings/physiqueos_settings_rows.dart';
import 'package:opennutritracker/physiqueos/features/targets/data/target_repository.dart';
import 'package:opennutritracker/physiqueos/features/targets/data/targets_backup.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/usecase/physique_add_tracked_day_usecase.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/usecase/physique_get_kcal_goal_usecase.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/usecase/physique_get_macro_goal_usecase.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/meal_photo_repository.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/photo_repository.dart';
import 'package:opennutritracker/physiqueos/physiqueos_locator.dart';

class _UpstreamDeleteAll extends Fake implements DeleteAllUserDataUsecase {}

class _UpstreamDeleteProfile extends Fake implements DeleteProfileUsecase {}

class _UpstreamSpFood extends Fake implements SpFoodDataSource {}

class _Water extends Fake implements WaterIntakeDataSource {}

class _Fasting extends Fake implements FastingDataSource {}

class _CustomMeals extends Fake implements CustomMealDataSource {}

class _UpstreamTipStore extends Fake implements TipStore {}

class _UpstreamKcalGoal extends Fake implements GetKcalGoalUsecase {}

class _UpstreamMacroGoal extends Fake implements GetMacroGoalUsecase {}

class _UpstreamTrackedDay extends Fake implements AddTrackedDayUsecase {}

class _Users extends Fake implements UserRepository {}

class _Configs extends Fake implements ConfigRepository {}

class _Activities extends Fake implements UserActivityRepository {}

class _TrackedDays extends Fake implements TrackedDayRepository {}

class _MemoryHive extends HiveDBProvider {
  @override
  String get activeProfileId => 'default';

  @override
  Future<Box<E>> openScopedBox<E>(String baseName, String boxSuffix) =>
      Hive.openBox<E>('locator_$baseName$boxSuffix', bytes: Uint8List(0));
}

class _BrokenHive extends _MemoryHive {
  @override
  Future<Box<E>> openScopedBox<E>(String baseName, String boxSuffix) =>
      throw StateError('disk full');
}

class _Profiles extends Fake implements ProfileRepository {
  @override
  ProfileEntity? getProfile(String id) => ProfileEntity(
    id: id,
    name: 'Default',
    createdAt: DateTime(2026),
    boxSuffix: '',
  );
}

/// Upstream's registrations of the replaced types, as `initLocator` has them
/// before seam S1: lazy singletons, none resolved yet.
GetIt _upstreamLocator({HiveDBProvider? hive}) => GetIt.asNewInstance()
  ..registerSingleton<HiveDBProvider>(hive ?? _MemoryHive())
  ..registerLazySingleton<ProfileRepository>(_Profiles.new)
  ..registerLazySingleton<UserRepository>(_Users.new)
  ..registerLazySingleton<ConfigRepository>(_Configs.new)
  ..registerLazySingleton<UserActivityRepository>(_Activities.new)
  ..registerLazySingleton<TrackedDayRepository>(_TrackedDays.new)
  ..registerLazySingleton<GetKcalGoalUsecase>(_UpstreamKcalGoal.new)
  ..registerLazySingleton<GetMacroGoalUsecase>(_UpstreamMacroGoal.new)
  ..registerLazySingleton<AddTrackedDayUsecase>(_UpstreamTrackedDay.new)
  ..registerLazySingleton<DeleteAllUserDataUsecase>(_UpstreamDeleteAll.new)
  ..registerLazySingleton<DeleteProfileUsecase>(_UpstreamDeleteProfile.new)
  ..registerLazySingleton<SpFoodDataSource>(_UpstreamSpFood.new)
  ..registerLazySingleton<WaterIntakeDataSource>(_Water.new)
  ..registerLazySingleton<FastingDataSource>(_Fasting.new)
  ..registerLazySingleton<CustomMealDataSource>(_CustomMeals.new)
  ..registerLazySingleton<CalorieWidgetStore>(HomeWidgetCalorieStore.new)
  ..registerLazySingleton<TipStore>(_UpstreamTipStore.new);

Object _nameOf(BackupContributor contributor) => switch (contributor) {
  RecordsBackupContributor(:final fileName) => fileName,
  _ => contributor.runtimeType,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('without Supabase: catalog replaces the backend data source', () async {
    final locator = _upstreamLocator();

    await registerPhysiqueOS(locator, supabaseConfigured: false);

    expect(locator<SpFoodDataSource>(), isA<OfflineCatalogFoodDataSource>());
    expect(locator.allowReassignment, isFalse);
  });

  test('with a configured backend: upstream data source is kept', () async {
    final locator = _upstreamLocator();

    await registerPhysiqueOS(locator, supabaseConfigured: true);

    expect(locator<SpFoodDataSource>(), isA<_UpstreamSpFood>());
  });

  test('registers the store and the backup contributors', () async {
    final locator = _upstreamLocator();

    await registerPhysiqueOS(locator, supabaseConfigured: false);

    expect(locator.isRegistered<PhysiqueStore>(), isTrue);
    expect(locator<BackupContributors>().all.map(_nameOf), [
      WaterIntakeBackupContributor,
      FastingBackupContributor,
      CustomMealsBackupContributor,
      TargetsBackupContributor,
      'physiqueos/diet.json',
      'physiqueos/meal_templates.json',
      'physiqueos/workouts.json',
      'physiqueos/steps.json',
      'physiqueos/meal_ideas.json',
      PhotoBackupContributor,
      MealPhotoBackupContributor,
      'physiqueos/reminders.json',
      'physiqueos/youtube.json',
    ]);
    // Both deletion usecases are replaced; resolving them would need the
    // whole upstream graph, so check the registration was swapped instead.
    expect(
      locator.checkLazySingletonInstanceExists<DeleteAllUserDataUsecase>(),
      isFalse,
    );
  });

  test('replaces the three goal use cases', () async {
    final locator = _upstreamLocator();

    await registerPhysiqueOS(locator, supabaseConfigured: false);

    expect(locator<GetKcalGoalUsecase>(), isA<PhysiqueGetKcalGoalUsecase>());
    expect(locator<GetMacroGoalUsecase>(), isA<PhysiqueGetMacroGoalUsecase>());
    expect(
      locator<AddTrackedDayUsecase>(),
      isA<PhysiqueAddTrackedDayUsecase>(),
    );
  });

  test('records the cut-over day before startup goes on', () async {
    final locator = _upstreamLocator();

    await registerPhysiqueOS(locator, supabaseConfigured: false);

    expect(await locator<TargetRepository>().getCutOverDay(), isNotNull);
  });

  test('starts even if the cut-over day cannot be recorded', () async {
    final locator = _upstreamLocator(hive: _BrokenHive());

    await registerPhysiqueOS(locator, supabaseConfigured: false);

    expect(locator.isRegistered<TargetRepository>(), isTrue);
  });

  test('the tip jar store is switched off', () async {
    final locator = _upstreamLocator();

    await registerPhysiqueOS(locator, supabaseConfigured: false);

    expect(locator<TipStore>(), isA<NoopTipStore>());
  });

  test('Settings hides the Support row (seam S4)', () async {
    final locator = _upstreamLocator();

    await registerPhysiqueOS(locator, supabaseConfigured: false);

    expect(PhysiqueOSSettingsRows.showsSupport(locator), isFalse);
  });

  test('fails startup if the tip store was resolved before S1', () async {
    final locator = _upstreamLocator();
    locator<TipStore>();

    await expectLater(
      registerPhysiqueOS(locator, supabaseConfigured: false),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('TipStore was resolved before S1'),
        ),
      ),
    );
  });

  test('fails startup if a replaced type was resolved before S1', () async {
    final locator = _upstreamLocator();
    locator<DeleteProfileUsecase>();

    await expectLater(
      registerPhysiqueOS(locator, supabaseConfigured: false),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('DeleteProfileUsecase was resolved before S1'),
        ),
      ),
    );
  });

  test(
    'fails startup if upstream no longer registers a replaced type',
    () async {
      final locator = GetIt.asNewInstance()
        ..registerLazySingleton<DeleteAllUserDataUsecase>(
          _UpstreamDeleteAll.new,
        )
        ..registerLazySingleton<SpFoodDataSource>(_UpstreamSpFood.new);

      await expectLater(
        registerPhysiqueOS(locator, supabaseConfigured: false),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('DeleteProfileUsecase is not registered upstream'),
          ),
        ),
      );
    },
  );
}
