// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/data/data_source/user_data_source.dart';
import 'package:opennutritracker/core/data/dbo/tracked_day_dbo.dart';
import 'package:opennutritracker/core/data/repository/user_repository.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/usecase/send_intake_to_profiles_usecase.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/core/utils/tracked_day_reconciler.dart';
import 'package:opennutritracker/features/settings/domain/export_import_failure.dart';
import 'package:opennutritracker/physiqueos/features/targets/data/targets_backup.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_snapshot.dart';
import 'package:opennutritracker/physiqueos/features/targets/target_day_capture.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import '../../../fixture/meal_entity_fixtures.dart';
import '../../../helpers/hive_test_setup.dart';
import 'goal_harness.dart';

class _FakePathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  final String root;

  _FakePathProvider(this.root);

  @override
  Future<String?> getApplicationDocumentsPath() async => root;
}

const _todayKey = '2026-10-14';
const _yesterdayKey = '2026-10-13';
const _other = 'other';

TargetProfile _fixed(double kcal) => TargetProfile(
  standard: DayTargets(
    kcal: FixedKcal(kcal),
    macros: const GramMacros(carbs: 250, fat: 60, protein: 160),
  ),
);

/// Days written around PhysiqueOS's use cases: by another profile's copy, a
/// boundary move, an import.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final today = GoalHarness.day;
  final yesterday = GoalHarness.yesterday;
  late GoalHarness h;

  setUpAll(registerHiveAdaptersOnce);

  Future<GoalHarness> device({required DateTime firstRun}) async {
    final harness = await GoalHarness.create(physiqueOS: true);
    await harness.targets.recordCutOverDay(noLaterThan: firstRun);
    return harness;
  }

  setUp(() async => h = await device(firstRun: DateTime(2026, 10)));
  tearDown(() => h.dispose());

  TrackedDayDBO upstreamRow(DateTime day) => TrackedDayDBO(
    day: day,
    calorieGoal: 1900,
    caloriesTracked: 0,
    carbsGoal: 190,
    carbsTracked: 0,
    fatGoal: 60,
    fatTracked: 0,
    proteinGoal: 120,
    proteinTracked: 0,
  );

  Future<Map<String, String>> snapshots() async => {
    for (final MapEntry(:key, :value)
        in (await h.targets.getSnapshots()).entries)
      key: jsonEncode(value.toJson()),
  };

  group('capturing the days upstream created', () {
    test('copies each once and changes no goal', () async {
      await h.db.trackedDayBox.putAll({
        '2026-09-30': upstreamRow(DateTime(2026, 9, 30)),
        _yesterdayKey: upstreamRow(yesterday),
      });
      await h.targets.saveProfile(_fixed(2200));
      await h.logMeal(today);

      await h.service.captureUpstreamDays();

      final all = await h.targets.getSnapshots();
      expect(all.keys, unorderedEquals([_yesterdayKey, _todayKey]));
      expect(all[_yesterdayKey]!.reason, TargetSnapshotReason.upstreamCreated);
      expect(all[_yesterdayKey]!.kcal, 1900);
      expect(all[_todayKey]!.reason, TargetSnapshotReason.created);
      expect(h.stored(yesterday).kcal, 1900);

      final before = await snapshots();
      await h.logActivity(100, externalId: 'hc', on: yesterday);
      await h.service.captureUpstreamDays();
      expect(await snapshots(), before);
    });

    test('does nothing while targets are off', () async {
      await h.db.trackedDayBox.put(_yesterdayKey, upstreamRow(yesterday));
      await h.service.captureUpstreamDays();
      expect(await snapshots(), isEmpty);
    });

    test('survives broken storage', () async {
      h.storageBroken = true;
      await h.service.captureUpstreamDays();
    });

    testWidgets('runs after startup, on resume and after a profile '
        'switch', (tester) async {
      // Hive's in-memory boxes finish outside the test's fake time.
      Future<List<String>> settled() async => (await tester.runAsync(() async {
        await pumpEventQueue();
        await withTrackedDayLock(() async {});
        return [...(await h.targets.getSnapshots()).keys];
      }))!;
      final capture = (await tester.runAsync(() async {
        await h.db.trackedDayBox.put(_yesterdayKey, upstreamRow(yesterday));
        await h.targets.saveProfile(_fixed(2200));
        return TargetDayCapture(h.service, h.db)..start();
      }))!;
      addTearDown(() => WidgetsBinding.instance.removeObserver(capture));
      expect(await settled(), isEmpty, reason: 'startup is not over');

      await tester.runAsync(() async {
        await tester.pumpWidget(const SizedBox());
      });
      expect(await settled(), [_yesterdayKey]);

      await tester.runAsync(() async {
        await h.db.trackedDayBox.put(_todayKey, upstreamRow(today));
        capture.didChangeAppLifecycleState(AppLifecycleState.inactive);
      });
      expect(await settled(), [_yesterdayKey]);
      await tester.runAsync(() async {
        capture.didChangeAppLifecycleState(AppLifecycleState.resumed);
      });
      expect(await settled(), unorderedEquals([_yesterdayKey, _todayKey]));

      await tester.runAsync(() async {
        await h.switchTo(_other);
        await h.targets.saveProfile(_fixed(3000));
        await h.db.trackedDayBox.put(_yesterdayKey, upstreamRow(yesterday));
        await h.switchTo('');
      });
      await settled();
      await tester.runAsync(() => h.switchTo(_other));
      expect(await settled(), [_yesterdayKey]);
    });
  });

  group('two profiles', () {
    setUp(() async {
      await h.targets.saveProfile(_fixed(2200));
      await h.switchTo(_other);
      await UserRepository(
        UserDataSource(h.db),
      ).updateUserData(GoalHarness.user);
      await h.targets.saveProfile(_fixed(3000));
    });

    test('keep their own targets and days', () async {
      await h.logMeal(today);
      await h.switchTo('');
      await h.logMeal(today);

      expect(h.stored(today).kcal, 2200);
      expect((await h.targets.getSnapshot(_todayKey))!.kcal, 2200);
      await h.switchTo(_other);
      expect(h.stored(today).kcal, 3000);
      expect((await h.targets.getSnapshot(_todayKey))!.kcal, 3000);
      expect((await h.shownOnHome()).kcal, 3000);
    });

    test("a copied meal leaves the other profile's targets alone, and its "
        'day is captured once that profile is opened', () async {
      await h.switchTo('');
      await SendIntakeToProfilesUsecase(h.db).copyToProfiles(
        [
          IntakeEntity(
            id: 'copied',
            unit: 'g',
            amount: 100,
            type: IntakeTypeEntity.lunch,
            meal: MealEntityFixtures.mealOne,
            dateTime: today.add(const Duration(hours: 12)),
          ),
        ],
        [GoalHarness.profile(_other)],
      );
      expect(await snapshots(), isEmpty, reason: 'nothing on this profile');

      await h.switchTo(_other);
      await h.service.captureUpstreamDays();

      final copy = (await h.targets.getSnapshot(_todayKey))!;
      expect(copy.reason, TargetSnapshotReason.upstreamCreated);
      expect(copy.kcal, h.stored(today).kcal);
      expectGoals(await h.shownOnHome(), h.stored(today));

      await h.settingsBloc.updateTrackedDay(today);
      expect(h.stored(today).kcal, 3000);
    });
  });

  test('a boundary move keeps every snapshot, and a day it creates is '
      'captured', () async {
    await h.targets.saveProfile(_fixed(2200));
    await h.logActivity(100);
    final before = await snapshots();

    // The 09:00 activity is on the day before under a 10:00 boundary.
    await moveDayBoundary(h.db, h.configDataSource, 10, 0);
    await h.service.captureUpstreamDays();

    final after = await snapshots();
    expect(after[_todayKey], before[_todayKey]);
    expect(after.keys, unorderedEquals([_todayKey, _yesterdayKey]));
    final created = (await h.targets.getSnapshot(_yesterdayKey))!;
    expect(created.reason, TargetSnapshotReason.upstreamCreated);
    expect(created.kcal, 2300);

    await moveDayBoundary(h.db, h.configDataSource, 0, 0);
    await h.service.captureUpstreamDays();
    expect(await snapshots(), after);
    expect(h.stored(today).kcal, 2300);
    expect(h.stored(yesterday).kcal, 2200);
  });

  group('backup', () {
    late Directory dir;
    late PathProviderPlatform original;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('physiqueos_targets_test');
      original = PathProviderPlatform.instance;
      PathProviderPlatform.instance = _FakePathProvider(dir.path);
    });
    tearDown(() {
      PathProviderPlatform.instance = original;
      dir.deleteSync(recursive: true);
    });

    /// A backup of a device with targets, two days and one activity; [h] is
    /// a new device afterwards, first run today.
    Future<Archive> backupFromOldDevice() async {
      await h.targets.saveProfile(_fixed(2200));
      await h.logMeal(yesterday);
      await h.logActivity(100);
      final archive = await h.exportBackup();
      await h.dispose();
      h = await device(firstRun: today);
      return archive;
    }

    Archive without(Archive archive, String name) {
      final copy = Archive();
      archive.files.where((f) => f.name != name).forEach(copy.addFile);
      return copy;
    }

    Archive withTargets(Archive archive, String content) {
      final bytes = utf8.encode(content);
      return without(archive, TargetsBackupContributor.fileName)..addFile(
        ArchiveFile(TargetsBackupContributor.fileName, bytes.length, bytes),
      );
    }

    test('restores targets, days, snapshots and the cut-over; twice changes '
        'nothing', () async {
      final archive = await backupFromOldDevice();

      await h.importBackup(archive, dir);

      expect((await h.targets.getProfile())!.toJson(), _fixed(2200).toJson());
      expect(await h.targets.getCutOverDay(), DateTime(2026, 10));
      expect(h.stored(yesterday).kcal, 2200);
      expect(h.stored(today).kcal, 2300);
      expectGoals(await h.shownOnHome(), h.stored(today));
      final once = await snapshots();
      expect(once.keys, unorderedEquals([_yesterdayKey, _todayKey]));
      expect(
        (await h.targets.getSnapshot(_yesterdayKey))!.reason,
        TargetSnapshotReason.created,
      );

      await h.importBackup(archive, dir);
      expect(await snapshots(), once);
      expect(h.stored(today).kcal, 2300);
    });

    test("an older or upstream backup keeps the device's targets and drops "
        'the snapshots of the days it replaces', () async {
      final archive = without(
        await backupFromOldDevice(),
        TargetsBackupContributor.fileName,
      );
      await h.targets.recordCutOverDay(noLaterThan: DateTime(2026, 10));
      await h.targets.saveProfile(_fixed(2500));
      await h.logMeal(yesterday);
      await h.logMeal(DateTime(2026, 10, 12));

      await h.importBackup(archive, dir);
      await h.service.captureUpstreamDays();

      expect((await h.targets.getProfile())!.toJson(), _fixed(2500).toJson());
      final all = await h.targets.getSnapshots();
      expect(all['2026-10-12']!.reason, TargetSnapshotReason.created);
      expect(all[_yesterdayKey]!.reason, TargetSnapshotReason.upstreamCreated);
      expect(all[_yesterdayKey]!.kcal, 2200);
      expect(h.stored(today).kcal, 2600, reason: 'the import updates today');
    });

    test('a backup made without targets turns them off', () async {
      final archive = await h.exportBackup();
      await h.targets.saveProfile(_fixed(2500));
      await h.importBackup(archive, dir);
      expect(await h.targets.getProfile(), isNull);
    });

    test('an older backup never moves the cut-over forward', () async {
      final archive = withTargets(
        await h.exportBackup(),
        '{"version":1,"cutOverDay":"2026-10-10","snapshots":{}}',
      );
      await h.importBackup(archive, dir);
      expect(await h.targets.getCutOverDay(), DateTime(2026, 10));
    });

    test('a file of a newer version is skipped', () async {
      await h.targets.saveProfile(_fixed(2500));
      final archive = withTargets(await h.exportBackup(), '{"version":2}');
      await h.importBackup(archive, dir);
      expect((await h.targets.getProfile())!.toJson(), _fixed(2500).toJson());
    });

    test('a damaged file aborts the import before any write', () async {
      final archive = await backupFromOldDevice();
      for (final content in [
        'not json',
        '[]',
        '{}',
        '{"version":1}',
        '{"version":1,"cutOverDay":"soon","snapshots":{}}',
        '{"version":1,"snapshots":{"$_todayKey":{"reason":"created"}}}',
        '{"version":1,"profile":{"version":1},"snapshots":{}}',
      ]) {
        await expectLater(
          h.importBackup(withTargets(archive, content), dir),
          throwsA(isA<ExportImportFailure>()),
          reason: content,
        );
      }
      expect(h.db.trackedDayBox.isEmpty, isTrue);
      expect(await h.targets.getProfile(), isNull);
    });
  });
}
