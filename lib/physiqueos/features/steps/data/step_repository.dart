// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/store/json_records.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/steps/domain/daily_steps.dart';

/// The active profile's steps, by day key (`2026-10-14`).
class StepRepository {
  static const backupFileName = 'physiqueos/steps.json';
  static const _phone = 'last';

  final JsonRecords<DailySteps> _days;

  /// The phone's last counter reading, there while the user counts with the
  /// phone. Never in a backup: it means nothing on another phone.
  final JsonRecords<SensorReading> _readings;

  StepRepository(PhysiqueStore store)
    : _days = JsonRecords(
        store,
        prefix: 'steps',
        fromJson: (day, json) {
          if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(day)) {
            throw FormatException('Not a day', day);
          }
          return DailySteps.fromJson(json);
        },
        toJson: (steps) => steps.toJson(),
      ),
      _readings = JsonRecords(
        store,
        prefix: 'step-sensor',
        fromJson: (_, json) => SensorReading.fromJson(json),
        toJson: (reading) => reading.toJson(),
      );

  RecordsBackupContributor get backup =>
      RecordsBackupContributor(backupFileName, [_days]);

  Future<Map<String, DailySteps>> getAll() => _days.getAll();

  Future<DailySteps> get(String day) async =>
      await _days.get(day) ?? const DailySteps();

  /// Sets what [source] says about [day], and leaves the other sources.
  Future<void> set(
    String day,
    StepSource source,
    int? steps, {
    ProfileStamp? startedOn,
  }) => _changeDay(
    day,
    (stored) => stored.withSource(source, steps),
    startedOn,
  ).orThrow;

  Future<bool> _changeDay(
    String day,
    DailySteps Function(DailySteps stored) change,
    ProfileStamp? startedOn,
  ) async =>
      await withTrackedDayLockOnProfile(
        () async => _days.put(day, change(await get(day))),
        startedOn: startedOn,
      ) ??
      false;

  Future<bool> countsWithPhone() async => await _readings.get(_phone) != null;

  Future<void> stopCountingWithPhone({ProfileStamp? startedOn}) =>
      _readings.delete(_phone, startedOn: startedOn).orThrow;

  /// Counting starts at [reading]: what the counter already has is from before.
  Future<void> startCountingWithPhone(
    SensorReading reading, {
    ProfileStamp? startedOn,
  }) => _readings.put(_phone, reading, startedOn: startedOn).orThrow;

  /// Adds the steps since the last reading to [day], and keeps this one as the
  /// new last. Does nothing when the user does not count with the phone.
  Future<void> addReading(
    String day,
    SensorReading reading, {
    ProfileStamp? startedOn,
  }) async {
    await withTrackedDayLockOnProfile(() async {
      final last = await _readings.get(_phone);
      if (last == null) return;
      final steps = reading.stepsSince(last);
      // The reading first: if the app dies in between, steps are missed rather
      // than counted twice.
      await _readings.put(_phone, reading);
      if (steps == 0) return;
      await _changeDay(
        day,
        (stored) =>
            stored.withSource(StepSource.sensor, (stored.sensor ?? 0) + steps),
        null,
      );
    }, startedOn: startedOn);
  }
}
