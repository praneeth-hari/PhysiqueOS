// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:health/health.dart';

/// Whether the app's manifest declares Health Connect's `READ_STEPS`.
///
/// Off until Google Play has approved the permission for PhysiqueOS (seam B3b,
/// plan AD-10). Flip it in the same change that adds the permission; a test
/// compares the two.
const healthConnectStepsDeclared = false;

/// Steps added up by Health Connect, which counts none twice when several apps
/// recorded the same walk.
class HealthConnectSteps {
  final Health _health;
  final bool isDeclared;
  Future<void>? _configured;

  HealthConnectSteps(
    this._health, {
    this.isDeclared = healthConnectStepsDeclared,
  });

  Future<bool> isAvailable() async {
    if (!isDeclared) return false;
    await (_configured ??= _health.configure());
    return _health.isHealthConnectAvailable();
  }

  Future<bool> askToAllow() async =>
      await isAvailable() &&
      await _health.requestAuthorization(
        const [HealthDataType.STEPS],
        permissions: const [HealthDataAccess.READ],
      );

  /// Null when there are none or the user did not allow it.
  ///
  /// The permission is not checked first: the plugin's own check can end the
  /// app when Health Connect refuses to answer, while this read reports every
  /// refusal as null.
  Future<int?> read(DateTime from, DateTime to) async {
    if (!await isAvailable()) return null;
    final steps = await _health.getTotalStepsInInterval(from, to);
    return steps == null || steps == 0 ? null : steps;
  }
}
