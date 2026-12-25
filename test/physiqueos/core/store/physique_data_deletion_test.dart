// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:opennutritracker/core/data/data_source/config_data_source.dart';
import 'package:opennutritracker/core/data/data_source/profile_data_source.dart';
import 'package:opennutritracker/core/data/data_source/user_activity_dbo.dart';
import 'package:opennutritracker/core/data/dbo/config_dbo.dart';
import 'package:opennutritracker/core/data/dbo/fasting_session_dbo.dart';
import 'package:opennutritracker/core/data/dbo/favourite_meal_dbo.dart';
import 'package:opennutritracker/core/data/dbo/intake_dbo.dart';
import 'package:opennutritracker/core/data/dbo/profile_dbo.dart';
import 'package:opennutritracker/core/data/dbo/tracked_day_dbo.dart';
import 'package:opennutritracker/core/data/dbo/user_dbo.dart';
import 'package:opennutritracker/core/data/dbo/water_intake_dbo.dart';
import 'package:opennutritracker/core/data/dbo/weight_log_dbo.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/data/repository/profile_repository.dart';
import 'package:opennutritracker/core/domain/entity/profile_entity.dart';
import 'package:opennutritracker/core/domain/usecase/switch_profile_usecase.dart';
import 'package:opennutritracker/core/utils/ai_credential_storage.dart';
import 'package:opennutritracker/core/utils/daily_reminder_scheduler.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/notification_service.dart';
import 'package:opennutritracker/core/utils/widget/calorie_widget_writer.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_data_deletion.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';

import '../../../helpers/fake_hive_db_provider.dart';
import '../../../helpers/hive_test_setup.dart';
import '../../fake_path_provider.dart';

class _ScopedBoxHive extends FakeHiveDBProvider {
  _ScopedBoxHive({
    super.configBox,
    super.appConfigBox,
    super.intakeBox,
    super.userActivityBox,
    super.userBox,
    super.trackedDayBox,
    super.weightLogBox,
    super.waterIntakeBox,
    super.fastingBox,
    super.favouriteMealBox,
    super.profileBox,
  }) : super(activeProfileId: 'default');

  @override
  Future<Box<E>> openScopedBox<E>(String baseName, String boxSuffix) =>
      Hive.openBox<E>(HiveDBProvider.boxNameFor(baseName, boxSuffix));

  @override
  Future<void> closeScopedBox<E>(String baseName, String boxSuffix) async {
    final name = HiveDBProvider.boxNameFor(baseName, boxSuffix);
    if (Hive.isBoxOpen(name)) await Hive.box<E>(name).close();
  }
}

class _MemoryStorage implements FlutterSecureStorage {
  final store = <String, String>{};

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => store[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      store.remove(key);
    } else {
      store[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => store.remove(key);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SilentNotificationService extends NotificationService {
  @override
  Future<void> cancelAllScheduled() async {}
}

class _NoWidgetStore extends Fake implements CalorieWidgetStore {
  @override
  Future<void> clear() async {}
}

class _UnusedSwitch extends Fake implements SwitchProfileUsecase {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  late _ScopedBoxHive hive;
  late PhysiqueStore store;
  late String activeSuffix;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('physique_deletion_test');
    Hive.init(dir.path);
    registerHiveAdaptersOnce();
    hive = _ScopedBoxHive(
      configBox: await Hive.openBox<ConfigDBO>('config'),
      appConfigBox: await Hive.openBox<ConfigDBO>('app_config'),
      intakeBox: await Hive.openBox<IntakeDBO>('intake'),
      userActivityBox: await Hive.openBox<UserActivityDBO>('activity'),
      userBox: await Hive.openBox<UserDBO>('user'),
      trackedDayBox: await Hive.openBox<TrackedDayDBO>('day'),
      weightLogBox: await Hive.openBox<WeightLogDBO>('weight'),
      waterIntakeBox: await Hive.openBox<WaterIntakeDBO>('water'),
      fastingBox: await Hive.openBox<FastingSessionDBO>('fasting'),
      favouriteMealBox: await Hive.openBox<FavouriteMealDBO>('favourite'),
      profileBox: await Hive.openBox<ProfileDBO>('profile'),
    );
    activeSuffix = '';
    store = PhysiqueStore(hive, activeBoxSuffix: () => activeSuffix);
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await dir.delete(recursive: true);
  });

  test(
    'delete all: upstream wipe, then the active PhysiqueOS profile box',
    () async {
      await store.run((boxes) async {
        await boxes.profile.put('targets', '{"kcal":2400}');
        await boxes.global.put('cutover', '2026-12-20');
      });
      final sut = PhysiqueDeleteAllUserDataUsecase(
        hive,
        DailyReminderScheduler(
          ConfigRepository(ConfigDataSource(hive)),
          _SilentNotificationService(),
        ),
        AiCredentialStorage(_MemoryStorage()),
        store,
        calorieWidgetStore: _NoWidgetStore(),
      );

      await sut.deleteAll();

      expect(hive.intakeBox.isEmpty, isTrue, reason: 'upstream wipe ran');
      final left = await store.run(
        (boxes) async => (boxes.profile.length, boxes.global.get('cutover')),
      );
      expect(left!.$1, 0);
      // Installation-wide data stays, as upstream keeps its shared libraries.
      expect(left.$2, '2026-12-20');
    },
  );

  test(
    'delete profile: upstream deletion, then no PhysiqueOS box remains',
    () async {
      final profiles = ProfileRepository(ProfileDataSource(hive));
      final keep = ProfileEntity(
        id: 'default',
        name: 'Me',
        createdAt: DateTime(2026, 1, 1),
        boxSuffix: '',
      );
      final doomed = ProfileEntity(
        id: 'other',
        name: 'Other',
        createdAt: DateTime(2026, 1, 2),
        boxSuffix: 'other',
      );
      await profiles.saveProfile(keep);
      await profiles.saveProfile(doomed);

      activeSuffix = 'other';
      await store.run((boxes) async => boxes.profile.put('k', 'other'));
      activeSuffix = '';
      hive.notifyListeners();
      await store.run((boxes) async => boxes.profile.put('k', 'me'));
      expect(await Hive.boxExists('PhysiqueOSProfileBox_other'), isTrue);

      final sut = PhysiqueDeleteProfileUsecase(
        profiles,
        hive,
        _UnusedSwitch(),
        store,
      );
      final folder = await useTemporaryAppFolder();
      final pictures = Directory('${folder.path}/profile_images')..createSync();
      for (final name in ['other-1.webp', 'other-1-whole.webp', 'default-1']) {
        File('${pictures.path}/$name').writeAsStringSync('');
      }
      await sut.deleteProfile(doomed);

      expect(profiles.getProfile('other'), isNull, reason: 'upstream ran');
      expect(
        [for (final file in pictures.listSync()) file.uri.pathSegments.last],
        ['default-1'],
      );
      expect(await Hive.boxExists('PhysiqueOSProfileBox_other'), isFalse);
      expect(
        await store.run<String?>((boxes) async => boxes.profile.get('k')),
        'me',
      );
    },
  );
}
