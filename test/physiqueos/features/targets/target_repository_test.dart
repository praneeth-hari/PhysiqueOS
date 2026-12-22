// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/targets/data/target_repository.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';

class _ScopedBoxHive extends HiveDBProvider {
  @override
  Future<Box<E>> openScopedBox<E>(String baseName, String boxSuffix) =>
      Hive.openBox<E>(HiveDBProvider.boxNameFor(baseName, boxSuffix));

  @override
  Future<void> closeScopedBox<E>(String baseName, String boxSuffix) async {
    final name = HiveDBProvider.boxNameFor(baseName, boxSuffix);
    if (Hive.isBoxOpen(name)) await Hive.box<E>(name).close();
  }

  void simulateSwitch() => notifyListeners();
}

const _fixed2200 = TargetProfile(
  standard: DayTargets(kcal: FixedKcal(2200), macros: PercentMacros()),
);

void main() {
  late Directory dir;
  late _ScopedBoxHive hive;
  late String activeSuffix;
  late PhysiqueStore store;
  late TargetRepository repository;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('target_repository_test');
    Hive.init(dir.path);
    hive = _ScopedBoxHive();
    activeSuffix = '';
    store = PhysiqueStore(hive, activeBoxSuffix: () => activeSuffix);
    repository = TargetRepository(store);
  });

  tearDown(() async {
    DayBoundaryCalc.clock = DateTime.now;
    await Hive.deleteFromDisk();
    await dir.delete(recursive: true);
  });

  void switchTo(String suffix) {
    activeSuffix = suffix;
    hive.simulateSwitch();
  }

  group('target profile', () {
    test('none is stored at first', () async {
      expect(await repository.getProfile(), isNull);
    });

    test('is read back by a new repository', () async {
      expect(await repository.saveProfile(_fixed2200), isTrue);

      final read = await TargetRepository(store).getProfile();
      expect(read!.standard, _fixed2200.standard);
    });

    test('belongs to one user profile', () async {
      await repository.saveProfile(_fixed2200);

      switchTo('p2');
      expect(await repository.getProfile(), isNull);

      switchTo('');
      expect((await repository.getProfile())!.standard, _fixed2200.standard);
    });

    test('goes with "delete all data"', () async {
      await repository.saveProfile(_fixed2200);
      await store.clearActiveProfile();

      expect(await repository.getProfile(), isNull);
    });

    test('an invalid one is refused and the stored one kept', () async {
      await repository.saveProfile(_fixed2200);

      await expectLater(
        repository.saveProfile(
          const TargetProfile(
            standard: DayTargets(kcal: FixedKcal(10), macros: PercentMacros()),
          ),
        ),
        throwsArgumentError,
      );
      expect((await repository.getProfile())!.standard, _fixed2200.standard);
    });

    for (final stored in ['not json', '[]', '{"version":2}']) {
      test('unreadable data reads as none and is kept: $stored', () async {
        await store.run((b) => b.profile.put('targetProfile', stored));

        expect(await repository.getProfile(), isNull);
        expect(
          await store.run<String?>((b) async => b.profile.get('targetProfile')),
          stored,
        );
      });
    }

    test('calls overtaken by a profile switch do nothing', () async {
      await repository.saveProfile(_fixed2200);
      final stamp = ProfileStamp.now();
      await withProfileSwitchLock(() async => switchTo('p2'));

      expect(
        await repository.saveProfile(_fixed2200, startedOn: stamp),
        isFalse,
      );
      expect(await repository.getProfile(startedOn: stamp), isNull);
      expect(await repository.getProfile(), isNull, reason: 'p2 untouched');
    });
  });

  group('cut-over day', () {
    test('is the first day recorded and never moves', () async {
      expect(await repository.getCutOverDay(), isNull);

      DayBoundaryCalc.clock = () => DateTime(2026, 12, 22, 0, 30);
      await repository.recordCutOverDay();
      DayBoundaryCalc.clock = () => DateTime(2027, 1, 5, 9);
      await repository.recordCutOverDay();

      expect(await repository.getCutOverDay(), DateTime(2026, 12, 22));
    });

    test('is shared by every profile and outlives "delete all"', () async {
      DayBoundaryCalc.clock = () => DateTime(2026, 12, 22, 9);
      await repository.recordCutOverDay();
      await store.clearActiveProfile();

      switchTo('p2');
      DayBoundaryCalc.clock = () => DateTime(2027, 1, 5, 9);
      await repository.recordCutOverDay();

      expect(await repository.getCutOverDay(), DateTime(2026, 12, 22));
    });

    test('a damaged date is recorded again', () async {
      await store.run((b) => b.global.put('targetsCutOverDay', 'x'));
      expect(await repository.getCutOverDay(), isNull);

      DayBoundaryCalc.clock = () => DateTime(2026, 12, 22, 9);
      await repository.recordCutOverDay();

      expect(await repository.getCutOverDay(), DateTime(2026, 12, 22));
    });
  });
}
