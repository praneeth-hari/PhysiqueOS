// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:typed_data';

import 'package:hive_ce/hive.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';

import '../helpers/fake_hive_db_provider.dart';

/// [PhysiqueStore] over boxes in memory, with profiles to switch between.
class MemoryHive extends FakeHiveDBProvider {
  static int _count = 0;
  final _tag = 'memory${_count++}';
  String suffix = '';

  late final store = PhysiqueStore(this, activeBoxSuffix: () => suffix);

  @override
  Future<Box<E>> openScopedBox<E>(String baseName, String boxSuffix) =>
      Hive.openBox<E>(
        '${_tag}_${HiveDBProvider.boxNameFor(baseName, boxSuffix)}',
        bytes: Uint8List(0),
      );

  // Closing would lose the data of a box in memory.
  @override
  Future<void> closeScopedBox<E>(String baseName, String boxSuffix) async {}

  void switchTo(String newSuffix) {
    suffix = newSuffix;
    notifyListeners();
  }
}
