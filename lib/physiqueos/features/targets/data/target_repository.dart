// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';

import 'package:logging/logging.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_snapshot.dart';

/// Keeps the active profile's [TargetProfile] and [TargetSnapshot]s, and the
/// installation's cut-over date, as JSON in [PhysiqueStore].
class TargetRepository {
  static const _profileKey = 'targetProfile';
  static const _snapshotPrefix = 'targetSnapshot:';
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

  /// Records today as the cut-over date unless one is stored already. One
  /// date for the installation: days before it are never given a snapshot,
  /// whichever profile they belong to (plan AD-7).
  Future<void> recordCutOverDay() async {
    await _store.run((boxes) async {
      if (_parseDay(boxes.global.get(_cutOverKey)) != null) return;
      // The calendar date: a boundary set later must not move it.
      final today = DayBoundaryCalc.currentLogicalDayLabel(0, 0);
      await boxes.global.put(
        _cutOverKey,
        today.toIso8601String().substring(0, 10),
      );
    });
  }

  /// The date [recordCutOverDay] stored, as a local midnight like upstream's
  /// day labels, or null if there is none.
  Future<DateTime?> getCutOverDay() => _store.run<DateTime?>(
    (boxes) async => _parseDay(boxes.global.get(_cutOverKey)),
  );

  static DateTime? _parseDay(String? stored) =>
      stored != null && _day.hasMatch(stored)
      ? DateTime.tryParse(stored)
      : null;
}
