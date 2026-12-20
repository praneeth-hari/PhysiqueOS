// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';

import '../../../helpers/fake_hive_db_provider.dart';

/// Opens real (unencrypted) Hive boxes through the same public entry points
/// PhysiqueStore uses in production, and records every call.
class _ScopedBoxHive extends FakeHiveDBProvider {
  final opened = <String>[];
  final closed = <String>[];

  @override
  Future<Box<E>> openScopedBox<E>(String baseName, String boxSuffix) {
    final name = HiveDBProvider.boxNameFor(baseName, boxSuffix);
    opened.add(name);
    return Hive.openBox<E>(name);
  }

  @override
  Future<void> closeScopedBox<E>(String baseName, String boxSuffix) async {
    final name = HiveDBProvider.boxNameFor(baseName, boxSuffix);
    closed.add(name);
    if (Hive.isBoxOpen(name)) await Hive.box<E>(name).close();
  }

  /// What upstream's switch does to listeners: swap, then notify.
  void simulateSwitch() => notifyListeners();
}

void main() {
  late Directory dir;
  late _ScopedBoxHive hive;
  late String activeSuffix;
  late PhysiqueStore store;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('physique_store_test');
    Hive.init(dir.path);
    hive = _ScopedBoxHive();
    activeSuffix = '';
    store = PhysiqueStore(hive, activeBoxSuffix: () => activeSuffix);
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await dir.delete(recursive: true);
  });

  Future<String?> readProfile(String key) =>
      store.run<String?>((boxes) async => boxes.profile.get(key));

  test('opens boxes only through upstream openScopedBox', () async {
    await store.run((boxes) async {
      await boxes.global.put('g', '1');
      await boxes.profile.put('p', '1');
    });

    expect(hive.opened, ['PhysiqueOSProfileBox', 'PhysiqueOSGlobalBox']);
    expect(await store.run<String?>((b) async => b.global.get('g')), '1');
    expect(await readProfile('p'), '1');
  });

  test('profile data is isolated per profile; global data is shared', () async {
    await store.run((boxes) async {
      await boxes.global.put('shared', 'yes');
      await boxes.profile.put('owner', 'default');
    });

    activeSuffix = 'p2';
    hive.simulateSwitch();

    expect(await readProfile('owner'), isNull);
    expect(
      await store.run<String?>((b) async => b.global.get('shared')),
      'yes',
    );
    expect(hive.closed, ['PhysiqueOSProfileBox']);
    expect(hive.opened.last, 'PhysiqueOSProfileBox_p2');

    activeSuffix = '';
    hive.simulateSwitch();
    expect(await readProfile('owner'), 'default');
  });

  test('a write stamped before a profile switch is discarded', () async {
    final stamp = ProfileStamp.now();
    final inSwitch = Completer<void>();
    final releaseSwitch = Completer<void>();
    addTearDown(() {
      if (!releaseSwitch.isCompleted) releaseSwitch.complete();
    });
    final switching = withProfileSwitchLock(() async {
      inSwitch.complete();
      await releaseSwitch.future;
      activeSuffix = 'p2';
      hive.simulateSwitch();
    });
    await inSwitch.future;

    var ran = false;
    final write = store.run((boxes) async {
      ran = true;
      await boxes.profile.put('late', 'write');
      return true;
    }, startedOn: stamp);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(ran, isFalse, reason: 'must wait for the switch to finish');

    releaseSwitch.complete();
    await switching;
    expect(await write, isNull);
    expect(ran, isFalse);
    expect(await readProfile('late'), isNull);
    activeSuffix = '';
    hive.simulateSwitch();
    expect(await readProfile('late'), isNull);
  });

  test('a switch waits for a running operation (no overlap)', () async {
    final log = <String>[];
    final started = Completer<void>();
    final resume = Completer<void>();
    addTearDown(() {
      if (!resume.isCompleted) resume.complete();
    });
    final op = store.run((boxes) async {
      log.add('op start');
      started.complete();
      await resume.future;
      await boxes.profile.put('k', 'v');
      log.add('op end');
    });
    await started.future;

    final switching = withProfileSwitchLock(() async {
      log.add('switch');
      activeSuffix = 'p2';
      hive.simulateSwitch();
    });
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(log, ['op start']);

    resume.complete();
    await op;
    await switching;
    expect(log, ['op start', 'op end', 'switch']);

    activeSuffix = '';
    hive.simulateSwitch();
    expect(await readProfile('k'), 'v');
  });

  test('concurrent operations run one at a time', () async {
    final log = <String>[];
    final aStarted = Completer<void>();
    final first = Completer<void>();
    addTearDown(() {
      if (!first.isCompleted) first.complete();
    });
    final a = store.run((_) async {
      log.add('a start');
      aStarted.complete();
      await first.future;
      log.add('a end');
    });
    final b = store.run((_) async => log.add('b'));
    await aStarted.future;
    // Long enough for b to have run if it were not queued behind a.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(log, ['a start']);

    first.complete();
    await Future.wait([a, b]);
    expect(log, ['a start', 'a end', 'b']);
  });

  test('a nested operation does not deadlock', () async {
    final result = await store
        .run((outer) async {
          await outer.profile.put('x', '1');
          return store.run<String?>((inner) async => inner.profile.get('x'));
        })
        .timeout(const Duration(seconds: 5));
    expect(result, '1');
  });

  test('clearActiveProfile empties only the active profile box', () async {
    await store.run((boxes) async {
      await boxes.global.put('g', '1');
      await boxes.profile.put('p', '1');
    });
    activeSuffix = 'p2';
    hive.simulateSwitch();
    await store.run((boxes) async => boxes.profile.put('p', '2'));
    activeSuffix = '';
    hive.simulateSwitch();

    await store.clearActiveProfile();

    expect(await readProfile('p'), isNull);
    expect(await store.run<String?>((b) async => b.global.get('g')), '1');
    activeSuffix = 'p2';
    hive.simulateSwitch();
    expect(await readProfile('p'), '2');
  });

  test('deleteProfileData removes that profile box from disk', () async {
    activeSuffix = 'p2';
    await store.run((boxes) async => boxes.profile.put('p', '2'));
    activeSuffix = '';
    hive.simulateSwitch();
    await store.run((boxes) async => boxes.profile.put('p', '1'));

    await store.deleteProfileData('p2');

    expect(await Hive.boxExists('PhysiqueOSProfileBox_p2'), isFalse);
    expect(await readProfile('p'), '1');
  });

  test('deleteProfileData works while that profile box is open', () async {
    activeSuffix = 'p2';
    await store.run((boxes) async => boxes.profile.put('p', '2'));

    await store.deleteProfileData('p2');
    expect(await Hive.boxExists('PhysiqueOSProfileBox_p2'), isFalse);

    // The next operation reopens a fresh, empty box instead of a closed one.
    expect(await readProfile('p'), isNull);
  });
}
