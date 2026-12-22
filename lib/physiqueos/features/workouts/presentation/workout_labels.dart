// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/widgets.dart';
import 'package:opennutritracker/core/domain/entity/body_weight_unit_entity.dart';
import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/utils/calc/unit_calc.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/dialogs.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/personal_records.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Weights are stored in kg, and shown in pounds to someone who weighs
/// themselves in pounds.
enum LiftUnit {
  kg,
  lb;

  factory LiftUnit.of(ConfigEntity config) =>
      config.bodyWeightUnit == BodyWeightUnit.lb ? lb : kg;

  double fromKg(double kg) => this == lb ? UnitCalc.kgToLbs(kg) : kg;
  double toKg(double value) => this == lb ? UnitCalc.lbsToKg(value) : value;

  String label(BuildContext context) =>
      this == lb ? S.of(context).lbsLabel : S.of(context).kgLabel;

  /// Without the unit. To the nearest 0.1, so 100 lb does not come back as
  /// 99.99.
  String number(double kg) =>
      formatNumber((fromKg(kg) * 100).roundToDouble() / 100);

  String format(BuildContext context, double kg) =>
      '${number(kg)} ${label(context)}';

  /// For a total, where a fraction says nothing.
  String formatTotal(BuildContext context, double kg) =>
      '${fromKg(kg).round()} ${label(context)}';
}

extension MuscleGroupLabel on MuscleGroup {
  String label(PhysiqueStrings l10n) => switch (this) {
    MuscleGroup.chest => l10n.gymMuscleChest,
    MuscleGroup.back => l10n.gymMuscleBack,
    MuscleGroup.legs => l10n.gymMuscleLegs,
    MuscleGroup.shoulders => l10n.gymMuscleShoulders,
    MuscleGroup.arms => l10n.gymMuscleArms,
    MuscleGroup.core => l10n.gymMuscleCore,
  };
}

extension ExerciseKindLabel on ExerciseKind {
  String label(PhysiqueStrings l10n) => switch (this) {
    ExerciseKind.weighted => l10n.gymKindWeighted,
    ExerciseKind.bodyweight => l10n.gymKindBodyweight,
    ExerciseKind.timed => l10n.gymKindTimed,
  };
}

extension RecordKindLabel on RecordKind {
  String label(PhysiqueStrings l10n) => switch (this) {
    RecordKind.weight => l10n.gymRecordWeight,
    RecordKind.oneRepMax => l10n.gymRecordOneRep,
    RecordKind.repetitions => l10n.gymRecordReps,
    RecordKind.time => l10n.gymRecordTime,
  };

  String format(BuildContext context, LiftUnit unit, double value) =>
      switch (this) {
        RecordKind.weight => unit.format(context, value),
        RecordKind.oneRepMax => unit.formatTotal(context, value),
        RecordKind.repetitions =>
          '${value.round()} ${physiqueStringsOf(context).gymReps}',
        RecordKind.time => _seconds(value.round()),
      };
}

/// "1:30"
String _seconds(int seconds) =>
    '${seconds ~/ 60}:${'${seconds % 60}'.padLeft(2, '0')}';

/// "60 kg × 8", "12", "1:30"
String describeSet(
  BuildContext context,
  LiftUnit unit,
  ExerciseKind kind,
  WorkoutSet set,
) {
  final count = set.count ?? 0;
  if (kind == ExerciseKind.timed) return _seconds(count);
  final weight = set.weightKg;
  return weight == null || weight == 0
      ? '$count'
      : '${unit.format(context, weight)} × $count';
}
