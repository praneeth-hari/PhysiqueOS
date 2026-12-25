// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/data/data_source/user_data_source.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/utils/tracked_day_reconciler.dart';
import 'package:opennutritracker/features/profile/presentation/utils/profile_switch_coordinator.dart';
import 'package:opennutritracker/features/settings/domain/usecase/export_data_usecase.dart';
import 'package:opennutritracker/features/settings/domain/usecase/import_data_usecase.dart';
import 'package:opennutritracker/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:opennutritracker/features/trends/presentation/bloc/trends_bloc.dart';
import 'package:opennutritracker/physiqueos/core/backup/backup_contributor.dart';
import 'package:opennutritracker/physiqueos/core/backup/profile_backup.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/data/backup_file.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/data/drive_access.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/data/drive_backups.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/domain/cloud_backup.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/meal_photo_repository.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/photo_repository.dart';

/// Of the user's own backup file, what may go to Drive. Progress photos never
/// do, whatever is set for that file.
List<BackupContributor> cloudContributors(
  List<BackupContributor> all, {
  required bool withMealPictures,
}) => [
  for (final contributor in all)
    if (contributor is! PhotoBackupContributor &&
        (withMealPictures || contributor is! MealPhotoBackupContributor))
      contributor,
];

void registerCloudBackup(GetIt locator) {
  locator.registerLazySingleton<CloudBackup>(() {
    List<BackupContributor> contributors({required bool withMealPictures}) => [
      ...cloudContributors(
        locator<BackupContributors>().all,
        withMealPictures: withMealPictures,
      ),
      ProfileBackupContributor(locator<UserDataSource>(), locator()),
    ];
    return CloudBackup(
      access: const GoogleDriveAccess(),
      drive: DriveBackups(http.Client()),
      // Same constructor arguments as upstream's registrations in
      // locator.dart.
      file: BackupFile(
        ({required withMealPictures}) => ExportDataUsecase(
          locator(),
          locator(),
          locator(),
          locator(),
          locator(),
          locator(),
          locator(),
          locator(),
          locator(),
          backupContributors: contributors(withMealPictures: withMealPictures),
        ),
        (pickFile) => ImportDataUsecase(
          locator(),
          locator(),
          locator(),
          locator(),
          locator(),
          locator(),
          locator(),
          locator(),
          pickFile: pickFile,
          restoreTrackedDays:
              (
                write, {
                required importedDayKeys,
                required importedActivities,
                required keyedByOffsetMinutes,
              }) => restoreTrackedDays(
                locator(),
                locator(),
                write: write,
                importedDayKeys: importedDayKeys,
                importedActivities: importedActivities,
                keyedByOffsetMinutes: keyedByOffsetMinutes,
              ),
          backupContributors: contributors(withMealPictures: true),
        ),
      ),
      store: locator<PhysiqueStore>(),
      hasUserData: () => locator<UserDataSource>().hasUserData(),
      isSampleData: () async =>
          (await locator<ConfigRepository>().getConfig()).isDemoData,
      onRestored: () => _refreshAfterRestore(locator),
    );
  });
}

/// What upstream's import does when it is done: today's goals, then every page
/// that keeps what it read.
Future<void> _refreshAfterRestore(GetIt locator) async {
  try {
    if (await locator<UserDataSource>().hasUserData()) {
      await locator<SettingsBloc>().updateTrackedDay(DateTime.now());
    }
  } on Object catch (e, stack) {
    // The data is back. A stale goal for today is not worth an error.
    Logger('CloudBackup').warning('Could not set today\'s goals', e, stack);
  }
  ProfileSwitchCoordinator.reloadTabBlocs();
  final trends = locator<TrendsBloc>();
  if (trends.state case TrendsLoaded(:final rangeDays)) {
    trends.add(LoadTrendsEvent(rangeDays: rangeDays));
  }
}
