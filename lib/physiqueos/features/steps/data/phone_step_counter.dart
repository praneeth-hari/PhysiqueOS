// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io' show Platform;

import 'package:logging/logging.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';

/// The phone's own step counter.
abstract class PhoneStepCounter {
  bool get isSupported;

  Future<bool> isAllowed();

  /// Asks the user, if Android still lets the app ask.
  Future<bool> askToAllow();

  /// Where the user can allow it after having refused.
  Future<void> openSettings();

  /// Steps since the phone was started; null when the phone does not say.
  Future<int?> read();
}

/// [PhoneStepCounter] over Android's `TYPE_STEP_COUNTER`. The sensor counts in
/// hardware, but Android tells the app only while it is open.
class SensorStepCounter implements PhoneStepCounter {
  static final _log = Logger('SensorStepCounter');

  /// A phone without the sensor, or without permission, may never answer.
  static const _timeout = Duration(seconds: 5);

  const SensorStepCounter();

  @override
  bool get isSupported => Platform.isAndroid;

  @override
  Future<bool> isAllowed() => Permission.activityRecognition.isGranted;

  @override
  Future<bool> askToAllow() =>
      Permission.activityRecognition.request().isGranted;

  @override
  Future<void> openSettings() => openAppSettings();

  @override
  Future<int?> read() async {
    try {
      return (await Pedometer.stepCountStream.first.timeout(_timeout)).steps;
    } on Object catch (e) {
      _log.info('The step counter did not answer: $e');
      return null;
    }
  }
}
