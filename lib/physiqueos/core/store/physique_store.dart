// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';

/// The boxes a [PhysiqueStore] operation may use. Only valid inside the
/// operation passed to [PhysiqueStore.run]; never keep a reference.
class PhysiqueStoreBoxes {
  /// Installation-wide PhysiqueOS data, shared by every profile.
  final Box<String> global;

  /// PhysiqueOS data of the profile that was active when the operation ran.
  final Box<String> profile;

  /// Which profile that is, as in upstream's box names; empty for the first.
  final String suffix;

  const PhysiqueStoreBoxes._(this.global, this.profile, this.suffix);
}

/// PhysiqueOS's own encrypted storage (plan AD-4).
///
/// - **Key never exposed:** boxes are opened and closed only through
///   upstream's [HiveDBProvider.openScopedBox] / [HiveDBProvider.closeScopedBox],
///   which use upstream's private cipher.
/// - **One lock, upstream's:** every operation and every box (re)open runs
///   inside upstream's reentrant tracked-day lock via
///   [withTrackedDayLockOnProfile]. Upstream's profile switch holds that lock
///   from the box swap to the last repair, so an operation never overlaps a
///   switch. PhysiqueOS adds no second lock.
/// - **Stale operations are discarded:** an operation stamped before a
///   profile switch returns null instead of writing into the new profile.
/// - **Lazy reopen:** a profile switch only marks the store stale; the next
///   locked operation closes the old profile box and opens the new one.
///
/// Values are strings (JSON), so they need no Hive type adapters. Targets are
/// stored this way too (M3); see `docs/physiqueos/HIVE_TYPE_IDS.md`.
class PhysiqueStore {
  static const globalBoxName = 'PhysiqueOSGlobalBox';
  static const profileBoxName = 'PhysiqueOSProfileBox';

  final HiveDBProvider _hive;
  final String Function() _activeBoxSuffix;

  /// Deletes what a profile keeps in files, given its box suffix.
  final Future<void> Function(String boxSuffix)? _eraseFiles;

  Box<String>? _global;
  Box<String>? _profile;
  String? _openSuffix;
  bool _stale = false;
  final _replaced = ValueNotifier(0);

  /// Notifies after the active profile's data was cleared or restored from a
  /// backup, for anything that keeps some of it in memory. A profile switch is
  /// announced by upstream's [HiveDBProvider].
  Listenable get replaced => _replaced;

  void announceReplaced() => _replaced.value++;

  /// [activeBoxSuffix] returns the box suffix of the profile that is active
  /// at the moment it is called (upstream keeps the suffix private).
  PhysiqueStore(
    this._hive, {
    required String Function() activeBoxSuffix,
    Future<void> Function(String boxSuffix)? eraseFiles,
  }) : _activeBoxSuffix = activeBoxSuffix,
       _eraseFiles = eraseFiles {
    _hive.addListener(_markStale);
  }

  // Synchronous and allocation-free: upstream notifies listeners right after
  // the swap, still inside its switch.
  void _markStale() => _stale = true;

  /// Runs [operation] under upstream's tracked-day lock, with the boxes of
  /// the profile active at that moment. Returns null, without running
  /// [operation], if a profile switch happened after [startedOn] (default:
  /// now).
  Future<T?> run<T>(
    Future<T> Function(PhysiqueStoreBoxes boxes) operation, {
    ProfileStamp? startedOn,
  }) {
    return withTrackedDayLockOnProfile<T>(() async {
      final boxes = await _openBoxes();
      return operation(boxes);
    }, startedOn: startedOn ?? ProfileStamp.now());
  }

  Future<PhysiqueStoreBoxes> _openBoxes() async {
    final suffix = _activeBoxSuffix();
    if (_stale || _openSuffix != suffix || !(_profile?.isOpen ?? false)) {
      if (_openSuffix != null && _openSuffix != suffix) {
        await _hive.closeScopedBox<String>(profileBoxName, _openSuffix!);
      }
      _profile = await _hive.openScopedBox<String>(profileBoxName, suffix);
      _openSuffix = suffix;
      _stale = false;
    }
    if (!(_global?.isOpen ?? false)) {
      _global = await _hive.openScopedBox<String>(globalBoxName, '');
    }
    return PhysiqueStoreBoxes._(_global!, _profile!, suffix);
  }

  /// Clears the active profile's PhysiqueOS data. Used by "delete all data",
  /// which upstream also limits to the active profile; installation-wide
  /// PhysiqueOS data is kept, as upstream keeps its shared libraries.
  Future<void> clearActiveProfile() async {
    await withTrackedDayLock(() async {
      final boxes = await _openBoxes();
      await boxes.profile.clear();
      await _eraseFiles?.call(boxes.suffix);
    });
    announceReplaced();
  }

  /// Deletes the PhysiqueOS box of a profile that is being deleted.
  Future<void> deleteProfileData(String boxSuffix) async {
    await withTrackedDayLock(() async {
      if (_openSuffix == boxSuffix) {
        _profile = null;
        _openSuffix = null;
      }
      await _hive.closeScopedBox<String>(profileBoxName, boxSuffix);
      await Hive.deleteBoxFromDisk(
        HiveDBProvider.boxNameFor(profileBoxName, boxSuffix),
      );
      await _eraseFiles?.call(boxSuffix);
    });
  }
}
