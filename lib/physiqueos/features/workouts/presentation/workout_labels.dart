// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:opennutritracker/core/domain/entity/body_weight_unit_entity.dart';
import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/utils/calc/unit_calc.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/dialogs.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle_recovery.dart';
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

extension MuscleLabel on Muscle {
  String label(PhysiqueStrings l10n) => switch (this) {
    Muscle.chest => l10n.gymMuscleChest,
    Muscle.frontDelts => l10n.muscleFrontDelts,
    Muscle.sideDelts => l10n.muscleSideDelts,
    Muscle.rearDelts => l10n.muscleRearDelts,
    Muscle.biceps => l10n.muscleBiceps,
    Muscle.triceps => l10n.muscleTriceps,
    Muscle.forearms => l10n.muscleForearms,
    Muscle.upperBack => l10n.muscleUpperBack,
    Muscle.lats => l10n.muscleLats,
    Muscle.lowerBack => l10n.muscleLowerBack,
    Muscle.abs => l10n.muscleAbs,
    Muscle.obliques => l10n.muscleObliques,
    Muscle.quads => l10n.muscleQuads,
    Muscle.hamstrings => l10n.muscleHamstrings,
    Muscle.glutes => l10n.muscleGlutes,
    Muscle.calves => l10n.muscleCalves,
  };
}

extension TrainedMusclesLabel on TrainedMuscles {
  /// "Chest, Triceps, Front shoulders", the main ones first.
  String describe(PhysiqueStrings l10n) =>
      [...main, ...helping].map((muscle) => muscle.label(l10n)).join(', ');
}

extension MuscleStatusLabel on MuscleStatus {
  String label(PhysiqueStrings l10n) => switch (this) {
    MuscleStatus.recentlyTrained => l10n.muscleRecent,
    MuscleStatus.trainAgainSoon => l10n.muscleSoon,
    MuscleStatus.potentiallyRecovered => l10n.muscleRecovered,
    MuscleStatus.insufficientData => l10n.muscleNoData,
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
        RecordKind.time => minutesAndSeconds(value.round()),
      };
}

extension NewRecordLabel on NewRecord {
  /// "Heaviest set", "Most reps with 30 kg"
  String label(BuildContext context, LiftUnit unit) {
    final l10n = physiqueStringsOf(context);
    return switch (weightKg) {
      final weight? => l10n.recordsRepsWith(unit.format(context, weight)),
      null => kind.label(l10n),
    };
  }
}

/// "5 hours ago", from two days on "2 days ago"
String describeAgo(PhysiqueStrings l10n, DateTime time, DateTime now) {
  final hours = math.max(0, now.difference(time).inHours);
  return hours < 48
      ? l10n.muscleAgoHours(hours)
      : l10n.muscleAgoDays(hours ~/ 24);
}

/// "1:30"
String minutesAndSeconds(int seconds) =>
    '${seconds ~/ 60}:${'${seconds % 60}'.padLeft(2, '0')}';

/// "60 kg × 8", "12", "1:30"
String describeSet(
  BuildContext context,
  LiftUnit unit,
  ExerciseKind kind,
  WorkoutSet set,
) {
  final count = set.count ?? 0;
  if (kind == ExerciseKind.timed) return minutesAndSeconds(count);
  final weight = set.weightKg;
  return weight == null || weight == 0
      ? '$count'
      : '${unit.format(context, weight)} × $count';
}

extension RepRangeLabel on RepRange {
  /// "8–12 reps", "30 s"
  String label(PhysiqueStrings l10n, ExerciseKind kind) {
    final range = from == to ? '$from' : '$from–$to';
    return kind == ExerciseKind.timed
        ? l10n.gymGoalSeconds(range)
        : l10n.gymGoalReps(range);
  }
}
