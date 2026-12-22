// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_snapshot.dart';

/// Keeps the active profile's [TargetProfile], [TargetSnapshot]s and day marks,
/// and the installation's cut-over date, as JSON in [PhysiqueStore].
class TargetRepository {
  static const _profileKey = 'targetProfile';
  static const _snapshotPrefix = 'targetSnapshot:';
  static const _markPrefix = 'targetDayMark:';
  static const _cutOverKey = 'targetsCutOverDay';

  static final _log = Logger('TargetRepository');
  static final _day = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  final PhysiqueStore _store;

  TargetRepository(this._store);

  /// The active profile's targets. Null means upstream's goals apply: none
  /// were saved, what is stored cannot be read, or a profile switch overtook
  /// the call.
  Future<TargetProfile?> getProfile({ProfileStamp? startedOn}) =>
      _store.run<TargetProfile?>((boxes) async {
        final stored = boxes.profile.get(_profileKey);
        if (stored == null) return null;
        try {
          return TargetProfile.fromJson(
            jsonDecode(stored) as Map<String, dynamic>,
          );
        } on Object catch (e, stack) {
          // Kept as it is: a newer build may be able to read it.
          _log.warning('Could not read the stored targets', e, stack);
          return null;
        }
      }, startedOn: startedOn);

  /// Saves [profile] for the active profile. Returns false, having written
  /// nothing, when a profile switch overtook the call. Throws an
  /// [ArgumentError] for a value out of range.
  Future<bool> saveProfile(
    TargetProfile profile, {
    ProfileStamp? startedOn,
  }) async {
    if (!profile.isValid) {
      throw ArgumentError.value(profile.toJson(), 'profile', 'Out of range');
    }
    final saved = await _store.run((boxes) async {
      await boxes.profile.put(_profileKey, jsonEncode(profile.toJson()));
      return true;
    }, startedOn: startedOn);
    return saved ?? false;
  }

  /// Turns the active profile's targets off.
  Future<void> deleteProfile() =>
      _store.run((boxes) => boxes.profile.delete(_profileKey));

  /// Every snapshot of the active profile that can be read, by day key.
  Future<Map<String, TargetSnapshot>> getSnapshots() async =>
      await _store.run((boxes) async {
        final snapshots = <String, TargetSnapshot>{};
        for (final key in boxes.profile.keys.cast<String>()) {
          if (!key.startsWith(_snapshotPrefix)) continue;
          final dayKey = key.substring(_snapshotPrefix.length);
          final snapshot = await getSnapshot(dayKey);
          if (snapshot != null) snapshots[dayKey] = snapshot;
        }
        return snapshots;
      }) ??
      const {};

  /// The active profile's snapshot of the day whose row has the key [dayKey],
  /// or null if it has none that can be read.
  Future<TargetSnapshot?> getSnapshot(String dayKey) =>
      _store.run<TargetSnapshot?>((boxes) async {
        final stored = boxes.profile.get('$_snapshotPrefix$dayKey');
        if (stored == null) return null;
        try {
          return TargetSnapshot.fromJson(
            jsonDecode(stored) as Map<String, dynamic>,
          );
        } on Object catch (e, stack) {
          _log.warning('Could not read the snapshot of $dayKey', e, stack);
          return null;
        }
      });

  Future<void> saveSnapshot(String dayKey, TargetSnapshot snapshot) =>
      _store.run(
        (boxes) => boxes.profile.put(
          '$_snapshotPrefix$dayKey',
          jsonEncode(snapshot.toJson()),
        ),
      );

  Future<void> deleteSnapshot(String dayKey) =>
      _store.run((boxes) => boxes.profile.delete('$_snapshotPrefix$dayKey'));

  /// The type the user gave the day [dayKey], or null. A mark also holds for a
  /// day that has no row yet, so it is kept apart from the snapshot.
  Future<TargetDayType?> getDayMark(String dayKey) =>
      _store.run<TargetDayType?>((boxes) async {
        final stored = boxes.profile.get('$_markPrefix$dayKey');
        return TargetDayType.values.firstWhereOrNull(
          (type) => type.name == stored,
        );
      });

  /// Every day the active profile gave a type, by day key.
  Future<Map<String, TargetDayType>> getDayMarks() async =>
      await _store.run((boxes) async {
        final marks = <String, TargetDayType>{};
        for (final key in boxes.profile.keys.cast<String>()) {
          if (!key.startsWith(_markPrefix)) continue;
          final dayKey = key.substring(_markPrefix.length);
          final type = await getDayMark(dayKey);
          if (type != null) marks[dayKey] = type;
        }
        return marks;
      }) ??
      const {};

  Future<void> saveDayMark(String dayKey, TargetDayType type) => _store.run(
    (boxes) => boxes.profile.put('$_markPrefix$dayKey', type.name),
  );

  /// Records today as the cut-over date unless one is stored already. One
  /// date for the installation: days before it are never given a snapshot,
  /// whichever profile they belong to (plan AD-7).
  ///
  /// [noLaterThan] moves it back: a restored backup knows of an earlier first
  /// run. It never moves forward.
  Future<void> recordCutOverDay({DateTime? noLaterThan}) async {
    await _store.run((boxes) async {
      final stored = parseDay(boxes.global.get(_cutOverKey));
      // The calendar date: a boundary set later must not move it.
      var day = stored ?? DayBoundaryCalc.currentLogicalDayLabel(0, 0);
      if (noLaterThan != null && noLaterThan.isBefore(day)) day = noLaterThan;
      if (day == stored) return;
      await boxes.global.put(_cutOverKey, DayBoundaryCalc.dayKeyOf(day, 0));
    });
  }

  /// The date [recordCutOverDay] stored, as a local midnight like upstream's
  /// day labels, or null if there is none.
  Future<DateTime?> getCutOverDay() => _store.run<DateTime?>(
    (boxes) async => parseDay(boxes.global.get(_cutOverKey)),
  );

  /// The local midnight of a `yyyy-MM-dd` date, or null for anything else.
  static DateTime? parseDay(String? stored) =>
      stored != null && _day.hasMatch(stored)
      ? DateTime.tryParse(stored)
      : null;
}
