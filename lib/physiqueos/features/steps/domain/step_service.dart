// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/features/steps/data/health_connect_steps.dart';
import 'package:opennutritracker/physiqueos/features/steps/data/phone_step_counter.dart';
import 'package:opennutritracker/physiqueos/features/steps/data/step_repository.dart';
import 'package:opennutritracker/physiqueos/features/steps/domain/daily_steps.dart';

/// What came of turning on the phone's step counter.
enum PhoneCounting { started, notAllowed, noAnswer }

/// Collects the active profile's steps (plan AD-10).
class StepService {
  static final _log = Logger('StepService');

  final StepRepository _steps;
  final PhoneStepCounter phone;
  final HealthConnectSteps healthConnect;
  final GetConfigUsecase _getConfig;
  final DateTime Function() _now;
  final _changed = ValueNotifier(0);

  StepService(
    this._steps,
    this.phone,
    this.healthConnect,
    this._getConfig, {
    DateTime Function() now = DateTime.now,
  }) : _now = now;

  /// Fires after [refresh] and after every change made here.
  Listenable get changed => _changed;

  Future<int> _dayStart() async =>
      (await _getConfig.getConfig()).dayStartOffsetTotalMinutes;

  /// The key of the user's current day.
  Future<String> today() async =>
      DayBoundaryCalc.dayKeyOf(_now(), await _dayStart(), clockReading: true);

  /// Reads the sources again. Health Connect also for yesterday, because a
  /// watch often syncs late.
  Future<void> refresh() async {
    final stamp = ProfileStamp.now();
    await _logged('the phone', () => _readPhone(stamp));
    await _logged('Health Connect', () => _readHealthConnect(stamp));
    _changed.value++;
  }

  /// One source failing must not keep the other from being read.
  Future<void> _logged(String source, Future<void> Function() read) async {
    try {
      await read();
    } on Object catch (e, stack) {
      _log.warning('Could not read steps from $source', e, stack);
    }
  }

  Future<void> _readPhone(ProfileStamp stamp) async {
    if (!phone.isSupported ||
        !await _steps.countsWithPhone() ||
        !await phone.isAllowed()) {
      return;
    }
    final count = await phone.read();
    if (count == null) return;
    final reading = SensorReading(count, _now());
    await _steps.addReading(await today(), reading, startedOn: stamp);
  }

  Future<void> _readHealthConnect(ProfileStamp stamp) async {
    if (!await healthConnect.isAvailable()) return;
    final dayStart = await _dayStart();
    final today = DateTime.parse(await this.today());
    for (final daysAgo in [0, 1]) {
      final day = DateTime(today.year, today.month, today.day - daysAgo);
      final steps = await healthConnect.read(
        DateTime(day.year, day.month, day.day, 0, dayStart),
        DateTime(day.year, day.month, day.day + 1, 0, dayStart),
      );
      // No answer does not take back an earlier one.
      if (steps == null) continue;
      await _steps.set(
        DayBoundaryCalc.dayKeyOf(day, null),
        StepSource.healthConnect,
        steps,
        startedOn: stamp,
      );
    }
  }

  /// Sets or, with null, removes the user's own number for [day].
  Future<void> enter(String day, int? steps, {ProfileStamp? startedOn}) async {
    await _steps.set(day, StepSource.manual, steps, startedOn: startedOn);
    _changed.value++;
  }

  Future<PhoneCounting> startCountingWithPhone({
    ProfileStamp? startedOn,
  }) async {
    if (!await phone.isAllowed() && !await phone.askToAllow()) {
      return PhoneCounting.notAllowed;
    }
    final count = await phone.read();
    if (count == null) return PhoneCounting.noAnswer;
    await _steps.startCountingWithPhone(
      await today(),
      SensorReading(count, _now()),
      startedOn: startedOn,
    );
    _changed.value++;
    return PhoneCounting.started;
  }

  Future<void> stopCountingWithPhone({ProfileStamp? startedOn}) async {
    await _steps.stopCountingWithPhone(startedOn: startedOn);
    _changed.value++;
  }
}
