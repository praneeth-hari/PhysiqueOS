// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:opennutritracker/core/domain/entity/tracked_day_entity.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_calculator.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';

/// Why a [TargetSnapshot] holds the values it does.
enum TargetSnapshotReason {
  /// PhysiqueOS created the day.
  created,

  /// The user changed a goal setting or their profile on that day.
  settingsChange,

  /// The user chose the day's type.
  userMarked,

  /// The user put their targets on a day upstream had created.
  userAppliedTarget,

  /// Upstream created the day without PhysiqueOS (a meal copied from another
  /// profile, a backup, a startup repair, or before targets were turned on).
  upstreamCreated,
}

/// What one day's goals started from, kept so a later change of targets
/// cannot rewrite the past (plan AD-7).
///
/// The activity bonus is not stored: for calories it is the day's stored goal
/// minus [kcal], and upstream always splits it 60/25/15 over the macros.
class TargetSnapshot {
  final double kcal;
  final double? carbs;
  final double? fat;
  final double? protein;

  /// Null when it is not known: upstream created the day.
  final TargetDayType? dayType;
  final TargetSnapshotReason reason;

  const TargetSnapshot({
    required this.kcal,
    required this.carbs,
    required this.fat,
    required this.protein,
    required this.dayType,
    required this.reason,
  });

  TargetSnapshot.ofBase(BaseTargets base, this.dayType, this.reason)
    : kcal = base.kcal,
      carbs = base.carbs,
      fat = base.fat,
      protein = base.protein;

  /// An exact copy of the goals of a day upstream created.
  TargetSnapshot.ofUpstream(TrackedDayEntity day)
    : kcal = day.calorieGoal,
      carbs = day.carbsGoal,
      fat = day.fatGoal,
      protein = day.proteinGoal,
      dayType = null,
      reason = TargetSnapshotReason.upstreamCreated;

  /// False when the values are a copy of the day's goals, which may include
  /// an activity bonus already.
  bool get baseKnown => reason != TargetSnapshotReason.upstreamCreated;

  /// Throws a [FormatException] for anything [toJson] did not write.
  factory TargetSnapshot.fromJson(Map<String, dynamic> json) {
    double? number(String key) => switch (json[key]) {
      null => null,
      final num value => value.toDouble(),
      final value => throw FormatException('$key is not a number', value),
    };
    T byName<T extends Enum>(List<T> values, Object? name) => values.firstWhere(
      (value) => value.name == name,
      orElse: () => throw FormatException('Unknown value', name),
    );
    final dayType = json['dayType'];
    return TargetSnapshot(
      kcal: number('kcal') ?? (throw FormatException('No kcal', json)),
      carbs: number('carbs'),
      fat: number('fat'),
      protein: number('protein'),
      dayType: dayType == null ? null : byName(TargetDayType.values, dayType),
      reason: byName(TargetSnapshotReason.values, json['reason']),
    );
  }

  Map<String, dynamic> toJson() => {
    'kcal': kcal,
    'carbs': ?carbs,
    'fat': ?fat,
    'protein': ?protein,
    'dayType': ?dayType?.name,
    'reason': reason.name,
  };
}
