// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health/health.dart';
import 'package:opennutritracker/core/domain/entity/app_theme_entity.dart';
import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/features/steps/data/health_connect_steps.dart';
import 'package:opennutritracker/physiqueos/features/steps/data/phone_step_counter.dart';
import 'package:opennutritracker/physiqueos/features/steps/data/step_repository.dart';
import 'package:opennutritracker/physiqueos/features/steps/domain/daily_steps.dart';
import 'package:opennutritracker/physiqueos/features/steps/domain/step_service.dart';

import '../../memory_store.dart';

class FakePhone implements PhoneStepCounter {
  bool supported = true;
  bool allowed = true;
  bool allowsWhenAsked = true;
  int? count = 0;
  int reads = 0;
  int settingsOpened = 0;

  /// Runs while the counter is being read.
  Future<void> Function()? duringRead;

  @override
  bool get isSupported => supported;
  @override
  Future<bool> isAllowed() async => allowed;
  @override
  Future<bool> askToAllow() async => allowed = allowsWhenAsked;
  @override
  Future<void> openSettings() async => settingsOpened++;
  @override
  Future<int?> read() async {
    reads++;
    await duringRead?.call();
    return count;
  }
}

class FakeHealth extends Fake implements Health {
  bool available = true;
  bool grants = true;
  Object? failure;

  /// Steps by the interval's start; null is what a refused read answers.
  int? Function(DateTime from, DateTime to) steps = (_, _) => null;
  final calls = <String>[];

  @override
  Future<void> configure() async {}
  @override
  Future<bool> isHealthConnectAvailable() async {
    calls.add('available');
    return available;
  }

  @override
  Future<bool> requestAuthorization(
    List<HealthDataType> types, {
    List<HealthDataAccess>? permissions,
  }) async {
    calls.add('ask');
    expect(types, [HealthDataType.STEPS]);
    expect(permissions, [HealthDataAccess.READ]);
    return grants;
  }

  @override
  Future<int?> getTotalStepsInInterval(
    DateTime startTime,
    DateTime endTime, {
    bool includeManualEntry = true,
  }) async {
    calls.add('read');
    if (failure case final failure?) throw failure;
    return steps(startTime, endTime);
  }
}

class FakeConfig extends Fake implements GetConfigUsecase {
  int dayStartHours = 0;
  bool showActivityTracking = true;

  @override
  Future<ConfigEntity> getConfig() async => ConfigEntity(
    true,
    true,
    false,
    AppThemeEntity.system,
    dayStartOffsetHours: dayStartHours,
    showActivityTracking: showActivityTracking,
  );
}

class StepHarness {
  final hive = MemoryHive();
  final phone = FakePhone();
  final health = FakeHealth();
  final config = FakeConfig();
  DateTime now = DateTime(2026, 10, 14, 9);
  late final steps = StepRepository(hive.store);
  late final StepService service;

  StepHarness({bool healthConnect = false}) {
    service = StepService(
      steps,
      phone,
      HealthConnectSteps(health, isDeclared: healthConnect),
      config,
      now: () => now,
    );
  }

  Future<DailySteps> on(int day) => steps.get('2026-10-$day');

  Future<void> readAt(DateTime time, int count) {
    now = time;
    phone.count = count;
    return service.refresh();
  }
}

void main() {
  group('a day', () {
    test('takes the best source and never adds them up', () {
      const all = DailySteps(manual: 1, healthConnect: 20, sensor: 300);
      expect((all.steps, all.source), (1, StepSource.manual));
      final withoutManual = all.withSource(StepSource.manual, null);
      expect(
        (withoutManual.steps, withoutManual.source),
        (20, StepSource.healthConnect),
      );
      final sensor = withoutManual.withSource(StepSource.healthConnect, null);
      expect((sensor.steps, sensor.source), (300, StepSource.sensor));
      expect(const DailySteps().steps, isNull);
    });

    test('an entered zero counts', () {
      const day = DailySteps(manual: 0, sensor: 300);
      expect((day.steps, day.source), (0, StepSource.manual));
    });

    test('impossible numbers are refused', () {
      for (final value in [-1, DailySteps.max + 1, 1.5, '3']) {
        expect(
          () => DailySteps.fromJson({'manual': value}),
          throwsFormatException,
        );
      }
    });
  });

  group('the phone', () {
    late StepHarness h;

    setUp(() async {
      h = StepHarness();
      h.phone.count = 5000;
      expect(await h.service.startCountingWithPhone(), PhoneCounting.started);
    });

    test('counts from when it was turned on', () async {
      await h.service.refresh();
      expect((await h.on(14)).steps, isNull);
      await h.readAt(DateTime(2026, 10, 14, 12), 6200);
      await h.readAt(DateTime(2026, 10, 14, 18), 7000);
      final day = await h.on(14);
      expect((day.steps, day.source), (2000, StepSource.sensor));
    });

    test('after a restart, counts what came since', () async {
      await h.readAt(DateTime(2026, 10, 14, 12), 6000);
      await h.readAt(DateTime(2026, 10, 14, 18), 300);
      expect((await h.on(14)).steps, 1300);
    });

    test('puts a night\'s gap on the day it is read, and a longer one on '
        'none', () async {
      await h.readAt(DateTime(2026, 10, 15, 8), 5400);
      expect((await h.on(14)).steps, isNull);
      expect((await h.on(15)).steps, 400);
      await h.readAt(DateTime(2026, 10, 17, 8), 30000);
      expect((await h.on(17)).steps, isNull);
      await h.readAt(DateTime(2026, 10, 17, 9), 30100);
      expect((await h.on(17)).steps, 100);
    });

    test('a clock set back adds nothing', () async {
      await h.readAt(DateTime(2026, 10, 13, 12), 6000);
      expect((await h.on(13)).steps, isNull);
    });

    test('follows the user\'s start of the day', () async {
      h.config.dayStartHours = 3;
      await h.readAt(DateTime(2026, 10, 15), 5300);
      await h.readAt(DateTime(2026, 10, 15, 2), 5500);
      expect((await h.on(14)).steps, 500);
      await h.readAt(DateTime(2026, 10, 15, 4), 5600);
      expect((await h.on(15)).steps, 100);
    });

    test('several refreshes at once count once', () async {
      h.phone.count = 5700;
      await Future.wait([for (var i = 0; i < 4; i++) h.service.refresh()]);
      expect((await h.on(14)).steps, 700);
    });

    test('no answer, or a permission taken back, changes nothing', () async {
      await h.readAt(DateTime(2026, 10, 14, 10), 5100);
      h.phone.count = null;
      await h.service.refresh();
      h.phone
        ..allowed = false
        ..reads = 0;
      await h.service.refresh();
      expect(h.phone.reads, 0);
      expect((await h.on(14)).steps, 100);
    });

    test('turned off, it is not read; turned on again, the phone\'s steps '
        'in between are added', () async {
      await h.service.stopCountingWithPhone();
      h.phone.reads = 0;
      await h.readAt(DateTime(2026, 10, 14, 10), 6000);
      expect(h.phone.reads, 0);
      expect((await h.on(14)).steps, isNull);
      await h.service.startCountingWithPhone();
      expect((await h.on(14)).steps, 1000);
      await h.readAt(DateTime(2026, 10, 14, 11), 6050);
      expect((await h.on(14)).steps, 1050);
    });

    test('off for days, the steps in between are dropped', () async {
      await h.service.stopCountingWithPhone();
      await h.readAt(DateTime(2026, 10, 17, 10), 30000);
      await h.service.startCountingWithPhone();
      expect((await h.on(17)).steps, isNull);
      await h.readAt(DateTime(2026, 10, 17, 11), 30050);
      expect((await h.on(17)).steps, 50);
    });

    test('nothing goes to a profile switched to meanwhile', () async {
      h.hive.switchTo('_b');
      await h.service.startCountingWithPhone();
      h.hive.switchTo('');
      h.phone
        ..count = 6000
        ..duringRead = () =>
            withProfileSwitchLock(() async => h.hive.switchTo('_b'));
      await h.service.refresh();
      expect((await h.on(14)).steps, isNull);
    });

    test('is not started without permission or without an answer', () async {
      final other = StepHarness();
      other.phone
        ..allowed = false
        ..allowsWhenAsked = false;
      expect(
        await other.service.startCountingWithPhone(),
        PhoneCounting.notAllowed,
      );
      other.phone
        ..allowed = true
        ..count = null;
      expect(
        await other.service.startCountingWithPhone(),
        PhoneCounting.noAnswer,
      );
      expect(await other.steps.countsWithPhone(), isFalse);
    });
  });

  group('Health Connect', () {
    test('not declared in the manifest: never touched', () async {
      final h = StepHarness();
      await h.service.refresh();
      expect(await h.service.healthConnect.askToAllow(), isFalse);
      expect(h.health.calls, isEmpty);
    });

    test('granted: today and yesterday, by the user\'s day', () async {
      final h = StepHarness(healthConnect: true);
      h.config.dayStartHours = 3;
      h.health.steps = (from, to) {
        expect((from.hour, to.hour), (3, 3));
        expect(to.day, from.day + 1);
        return from.day * 100;
      };
      await h.service.refresh();
      expect((await h.on(14)).healthConnect, 1400);
      expect((await h.on(13)).healthConnect, 1300);
    });

    test('goes before the phone, which stays as it is', () async {
      final h = StepHarness(healthConnect: true);
      await h.service.startCountingWithPhone();
      h.health.steps = (_, _) => 8000;
      await h.readAt(DateTime(2026, 10, 14, 12), 500);
      final day = await h.on(14);
      expect((day.steps, day.sensor), (8000, 500));
    });

    test('denied, empty, failing or missing: the phone\'s steps show, and '
        'what was read before stays', () async {
      final h = StepHarness(healthConnect: true);
      await h.service.startCountingWithPhone();
      await h.readAt(DateTime(2026, 10, 14, 10), 100);
      h.health.steps = (_, _) => 0;
      await h.readAt(DateTime(2026, 10, 14, 11), 200);
      h.health.failure = StateError('no');
      await h.readAt(DateTime(2026, 10, 14, 12), 300);
      final day = await h.on(14);
      expect((day.steps, day.source), (300, StepSource.sensor));

      h.health
        ..failure = null
        ..steps = (_, _) => 9000;
      await h.service.refresh();
      h.health
        ..available = false
        ..calls.clear();
      await h.service.refresh();
      expect(h.health.calls, isNot(contains('read')));
      expect((await h.on(14)).steps, 9000);
    });

    test('the code says what the manifest says (seam B3b)', () {
      final manifest = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();
      expect(
        RegExp(
          r'<uses-permission[^>]*android\.permission\.health\.READ_STEPS',
        ).hasMatch(manifest),
        healthConnectStepsDeclared,
      );
      expect(manifest, contains('android.permission.ACTIVITY_RECOGNITION'));
    });
  });

  group('the backup', () {
    test('holds the days, not the phone\'s counter', () async {
      final h = StepHarness();
      await h.service.startCountingWithPhone();
      await h.service.enter('2026-10-14', 8000);
      final archive = Archive();
      for (final file in await h.steps.backup.exportFiles()) {
        archive.addFile(file);
      }

      final other = StepHarness();
      await (await other.steps.backup.prepareImport(archive))!();
      expect((await other.on(14)).manual, 8000);
      expect(await other.steps.countsWithPhone(), isFalse);
    });
  });
}
