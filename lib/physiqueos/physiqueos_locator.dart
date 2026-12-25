// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get_it/get_it.dart';
import 'package:health/health.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/physiqueos/features/music/data/aeri_library_repository.dart';
import 'package:opennutritracker/physiqueos/features/music/data/aeri_music.dart';
import 'package:opennutritracker/physiqueos/features/music/data/phone_music.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/aeri_player.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/music_player.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/youtube_station.dart';
import 'package:opennutritracker/physiqueos/features/music/data/youtube_library.dart';
import 'package:opennutritracker/physiqueos/features/music/data/youtube_share.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/meal_photo_repository.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/photo_files.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/photo_repository.dart';
import 'package:opennutritracker/physiqueos/features/progress/domain/progress_service.dart';
import 'package:opennutritracker/physiqueos/features/steps/data/health_connect_steps.dart';
import 'package:opennutritracker/physiqueos/features/steps/data/phone_step_counter.dart';
import 'package:opennutritracker/physiqueos/features/steps/data/step_repository.dart';
import 'package:opennutritracker/physiqueos/features/steps/domain/step_service.dart';
import 'package:opennutritracker/core/data/repository/profile_repository.dart';
import 'package:opennutritracker/core/domain/usecase/add_tracked_day_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_all_user_data_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_profile_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_kcal_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_macro_goal_usecase.dart';
import 'package:opennutritracker/core/utils/ai_credential_storage.dart';
import 'package:opennutritracker/core/utils/daily_reminder_scheduler.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/notification_service.dart';
import 'package:opennutritracker/core/utils/widget/calorie_widget_writer.dart';
import 'package:opennutritracker/features/add_meal/data/data_sources/sp_food_data_source.dart';
import 'package:opennutritracker/features/settings/data/tip_store.dart';
import 'package:opennutritracker/features/settings/presentation/bloc/tip_jar_cubit.dart';
import 'package:opennutritracker/physiqueos/core/backup/backup_contributor.dart';
import 'package:opennutritracker/physiqueos/core/backup/custom_meals_backup.dart';
import 'package:opennutritracker/physiqueos/core/backup/water_fasting_backup.dart';
import 'package:opennutritracker/physiqueos/core/catch_up.dart';
import 'package:opennutritracker/physiqueos/core/di/replace_lazy_singleton.dart';
import 'package:opennutritracker/physiqueos/core/refresh_logged_days.dart';
import 'package:opennutritracker/physiqueos/core/sound/app_sounds.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_data_deletion.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_look.dart';
import 'package:opennutritracker/physiqueos/core/tip/noop_tip_store.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/cloud_backup_locator.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/domain/cloud_backup.dart';
import 'package:opennutritracker/physiqueos/features/diet/data/diet_repository.dart';
import 'package:opennutritracker/physiqueos/features/diet/data/off_dairy_data_source.dart';
import 'package:opennutritracker/physiqueos/features/diet/domain/diet_service.dart';
import 'package:opennutritracker/physiqueos/features/home_widgets/domain/home_widgets.dart';
import 'package:opennutritracker/physiqueos/features/home_widgets/home_widgets_locator.dart';
import 'package:opennutritracker/physiqueos/features/indian_food/data/catalog_attribution.dart';
import 'package:opennutritracker/physiqueos/features/indian_food/data/offline_catalog_food_data_source.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/data/meal_ideas_repository.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/domain/meal_ideas_service.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/data/meal_template_repository.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/log_intakes_usecase.dart';
import 'package:opennutritracker/physiqueos/features/reminders/data/reminder_repository.dart';
import 'package:opennutritracker/physiqueos/features/reminders/domain/reminder_notifications.dart';
import 'package:opennutritracker/physiqueos/features/recap/domain/recap_reminder.dart';
import 'package:opennutritracker/physiqueos/features/recap/domain/recap_service.dart';
import 'package:opennutritracker/physiqueos/features/recomposition/recomposition.dart';
import 'package:opennutritracker/physiqueos/features/settings/physiqueos_settings_rows.dart';
import 'package:opennutritracker/physiqueos/features/targets/data/target_repository.dart';
import 'package:opennutritracker/physiqueos/features/targets/data/targets_backup.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_service.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/usecase/physique_add_tracked_day_usecase.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/usecase/physique_get_kcal_goal_usecase.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/usecase/physique_get_macro_goal_usecase.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/exercise_library.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout_activity_linker.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The single PhysiqueOS DI entry point, called once from `initLocator` at
/// seam S1: after upstream's last registration and before its startup steps
/// resolve anything (plan AD-3).
///
/// [supabaseConfigured] is the same answer seam S10 used, so the catalog
/// replaces upstream's backend data source exactly when Supabase was skipped.
Future<void> registerPhysiqueOS(
  GetIt locator, {
  required bool supabaseConfigured,
}) async {
  locator.registerLazySingleton<PhysiqueStore>(
    () => PhysiqueStore(
      locator<HiveDBProvider>(),
      activeBoxSuffix: () => _activeBoxSuffix(locator),
      eraseFiles: PhotoFiles.deleteAll,
    ),
  );
  locator.registerLazySingleton<AppSounds>(
    () => AppSounds(locator<PhysiqueStore>()),
  );
  locator.registerLazySingleton<TargetRepository>(
    () => TargetRepository(locator<PhysiqueStore>()),
  );
  locator.registerLazySingleton<Recomposition>(
    () => Recomposition(locator<PhysiqueStore>(), locator<TargetRepository>()),
  );
  locator.registerLazySingleton<TargetService>(
    () => TargetService(
      locator<TargetRepository>(),
      locator(),
      locator(),
      locator(),
      locator(),
    ),
  );
  locator.registerLazySingleton<DietRepository>(
    () => DietRepository(locator<PhysiqueStore>()),
  );
  locator.registerLazySingleton<DietService>(() => _dietService(locator));
  locator.registerLazySingleton<MealTemplateRepository>(
    () => MealTemplateRepository(locator<PhysiqueStore>()),
  );
  locator.registerLazySingleton<LogIntakesUsecase>(
    () => LogIntakesUsecase(
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
    ),
  );
  locator.registerLazySingleton<ExerciseLibraryLoader>(
    ExerciseLibraryLoader.new,
  );
  locator.registerLazySingleton<WorkoutRepository>(
    () => WorkoutRepository(locator<PhysiqueStore>()),
  );
  locator.registerLazySingleton<WorkoutActivityLinker>(
    () => WorkoutActivityLinker(
      locator<WorkoutRepository>(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
      locator(),
    ),
  );
  locator.registerLazySingleton<StepRepository>(
    () => StepRepository(locator<PhysiqueStore>()),
  );
  locator.registerLazySingleton<StepService>(
    () => StepService(
      locator<StepRepository>(),
      const SensorStepCounter(),
      HealthConnectSteps(Health()),
      locator(),
    ),
  );
  locator.registerLazySingleton<ProgressService>(
    () => ProgressService(
      locator(),
      locator(),
      locator(),
      locator<TargetRepository>(),
      locator<WorkoutRepository>(),
      locator<StepRepository>(),
      locator(),
      locator(),
    ),
  );
  locator.registerLazySingleton<MealIdeasRepository>(
    () => MealIdeasRepository(locator<PhysiqueStore>()),
  );
  locator.registerLazySingleton<MealIdeasService>(
    () => MealIdeasService(
      locator(),
      locator(),
      locator(),
      locator(),
      locator<MealIdeasRepository>(),
      locator<DietService>(),
      OfflineCatalogFoodDataSource.bundled,
    ),
  );
  locator.registerLazySingleton<PhotoRepository>(
    () => PhotoRepository(locator<PhysiqueStore>()),
  );
  locator.registerLazySingleton<MealPhotoRepository>(
    () => MealPhotoRepository(locator<PhysiqueStore>()),
  );
  locator.registerLazySingleton<MusicPlayer>(
    () => MusicPlayer(const ChannelPhoneMusic(), locator<PhysiqueStore>()),
  );
  locator.registerLazySingleton<AeriLibraryRepository>(
    () => AeriLibraryRepository(locator<PhysiqueStore>()),
  );
  locator.registerLazySingleton<AeriPlayer>(
    () => AeriPlayer(
      const ChannelAeriMusic(),
      library: locator<AeriLibraryRepository>(),
      onStartPlaying: () {
        final local = MusicPlayer.instance;
        if (local != null && (local.playback?.isPlaying ?? false)) {
          local.toggle();
        }
      },
    ),
  );
  locator.registerLazySingleton<YouTubeLibrary>(
    () => YouTubeLibrary(locator<PhysiqueStore>()),
  );
  locator.registerLazySingleton<YouTubeStation>(
    () => YouTubeStation(locator<YouTubeLibrary>()),
  );
  locator.registerLazySingleton<RecapService>(
    () => RecapService(
      locator<ProgressService>(),
      locator<WorkoutActivityLinker>(),
    ),
  );
  locator.registerLazySingleton<RecapReminder>(
    () => RecapReminder(
      locator<PhysiqueStore>(),
      locator<NotificationService>(),
      FlutterLocalNotificationsPlugin(),
    ),
  );
  locator.registerLazySingleton<ReminderRepository>(
    () => ReminderRepository(locator<PhysiqueStore>()),
  );
  locator.registerLazySingleton<ReminderNotifications>(
    () => ReminderNotifications(
      locator<ReminderRepository>(),
      locator<NotificationService>(),
      FlutterLocalNotificationsPlugin(),
    ),
  );
  registerFontLicense();
  locator.registerLazySingleton<BackupContributors>(
    () => BackupContributors([
      WaterIntakeBackupContributor(locator()),
      FastingBackupContributor(locator()),
      CustomMealsBackupContributor(locator()),
      TargetsBackupContributor(locator<TargetRepository>()),
      locator<DietRepository>().backup,
      locator<MealTemplateRepository>().backup,
      locator<WorkoutRepository>().backup,
      locator<StepRepository>().backup,
      locator<MealIdeasRepository>().backup,
      locator<PhotoRepository>().backup,
      locator<MealPhotoRepository>().backup,
      locator<ReminderRepository>().backup,
      locator<YouTubeLibrary>().backup,
    ]),
  );

  if (defaultTargetPlatform == TargetPlatform.android) {
    registerCloudBackup(locator);
  }

  // Same constructor arguments as upstream's registrations in locator.dart.
  await replaceLazySingleton<DeleteAllUserDataUsecase>(
    locator,
    () => PhysiqueDeleteAllUserDataUsecase(
      locator(),
      locator<DailyReminderScheduler>(),
      locator<AiCredentialStorage>(),
      locator<PhysiqueStore>(),
      calorieWidgetStore: locator<CalorieWidgetStore>(),
      forgetTipRecord: () => locator<TipJarCubit>().forgetTip(),
    ),
  );
  await replaceLazySingleton<DeleteProfileUsecase>(
    locator,
    () => PhysiqueDeleteProfileUsecase(
      locator(),
      locator(),
      locator(),
      locator<PhysiqueStore>(),
    ),
  );
  // The user's own targets; upstream's goals while they have none (AD-7).
  await replaceLazySingleton<GetKcalGoalUsecase>(
    locator,
    () => PhysiqueGetKcalGoalUsecase(
      locator(),
      locator(),
      locator(),
      locator<TargetService>(),
    ),
  );
  await replaceLazySingleton<GetMacroGoalUsecase>(
    locator,
    () => PhysiqueGetMacroGoalUsecase(locator(), locator<TargetService>()),
  );
  await replaceLazySingleton<AddTrackedDayUsecase>(
    locator,
    () => PhysiqueAddTrackedDayUsecase(locator(), locator<TargetService>()),
  );
  if (defaultTargetPlatform == TargetPlatform.android) {
    await registerHomeWidgets(locator);
  }
  // The tip jar is off: no store, and no Play Billing (seam B3a).
  await replaceLazySingleton<TipStore>(locator, NoopTipStore.new);
  // The Support row, which leads to the tip jar, is hidden, and so are the
  // database switches when there is no backend for them to act on (seam S4).
  locator.registerSingleton<PhysiqueOSSettingsRows>(
    PhysiqueOSSettingsRows(showFoodSources: supabaseConfigured),
  );
  if (!supabaseConfigured) {
    await replaceLazySingleton<SpFoodDataSource>(
      locator,
      OfflineCatalogFoodDataSource.new,
    );
    registerCatalogAttribution(() => locator<SpFoodDataSource>());
  }

  unawaited(locator<AppSounds>().load());
  unawaited(locator<MusicPlayer>().loadSetting());

  // Before upstream's startup steps, which can create day rows.
  await _recordCutOverDay(locator);
  CatchUp(
    locator<HiveDBProvider>(),
    () => locator<TargetService>().captureUpstreamDays(),
  ).start();
  final changes = Listenable.merge([
    locator<HiveDBProvider>(),
    locator<PhysiqueStore>().replaced,
  ]);
  CatchUp(changes, () async {
    if (await locator<WorkoutActivityLinker>().reconcile()) {
      refreshLoggedDays();
    }
  }).start();
  CatchUp(changes, () => locator<Recomposition>().load()).start();
  if (locator.isRegistered<CloudBackup>()) {
    CatchUp(changes, () => locator<CloudBackup>().catchUp()).start();
    WidgetsBinding.instance.addObserver(locator<CloudBackup>());
  }
  if (locator.isRegistered<HomeWidgets>()) {
    CatchUp(changes, () => locator<HomeWidgets>().publish()).start();
    WidgetsBinding.instance.addObserver(locator<HomeWidgets>());
  }
  CatchUp(changes, () => locator<StepService>().refresh()).start();
  CatchUp(changes, () => locator<MusicPlayer>().reloadPlaylists()).start();
  if (YouTubeStation.instance case final station?) {
    CatchUp(changes, station.load).start();
    unawaited(
      YouTubeShare(
        station,
        () => physiqueStringsFor(PlatformDispatcher.instance.locale),
      ).start(),
    );
  }
  CatchUp(
    changes,
    () => locator<RecapReminder>().refresh(
      physiqueStringsFor(PlatformDispatcher.instance.locale),
    ),
  ).start();
  CatchUp(
    changes,
    () => locator<ReminderNotifications>().refresh(
      physiqueStringsFor(PlatformDispatcher.instance.locale),
    ),
  ).start();
}

/// Created by the first widget that needs it. Its callbacks run in the root
/// zone: upstream announces a switch while it holds its lock, which is reentrant
/// by zone, and the read must wait for the switch to end.
DietService _dietService(GetIt locator) {
  final service = DietService(
    locator<DietRepository>(),
    OffDairyDataSource(),
    () async => switch (locator<SpFoodDataSource>()) {
      final OfflineCatalogFoodDataSource source => (await source.catalog).dairy,
      _ => const <int, bool>{},
    },
  );
  final zone = Zone.root;
  locator<HiveDBProvider>().addListener(
    zone.bindCallbackGuarded(service.onProfileChanged),
  );
  locator<PhysiqueStore>().replaced.addListener(
    zone.bindCallbackGuarded(service.reload),
  );
  zone.runGuarded(() => unawaited(service.reload()));
  return service;
}

/// A failure does not stop the app: the next start records a later date,
/// which only leaves more past days untouched.
Future<void> _recordCutOverDay(GetIt locator) async {
  try {
    await locator<TargetRepository>().recordCutOverDay();
  } on Object catch (e, stack) {
    Logger('PhysiqueOS').warning('Could not record the cut-over day', e, stack);
  }
}

String _activeBoxSuffix(GetIt locator) {
  final profileId = locator<HiveDBProvider>().activeProfileId;
  final profile = locator<ProfileRepository>().getProfile(profileId);
  if (profile == null) {
    // Never fall back to the default profile's box: that would mix two
    // profiles' data.
    throw StateError('PhysiqueOS: active profile $profileId not found');
  }
  return profile.boxSuffix;
}
