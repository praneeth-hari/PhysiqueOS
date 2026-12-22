// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

extension TargetDayTypeLabels on TargetDayType {
  /// "Training day"
  String dayLabel(PhysiqueStrings l10n) => switch (this) {
    TargetDayType.standard => l10n.targetsStandardDay,
    TargetDayType.training => l10n.targetsTrainingDay,
    TargetDayType.rest => l10n.targetsRestDay,
  };

  /// "Training"
  String shortLabel(PhysiqueStrings l10n) => switch (this) {
    TargetDayType.standard => l10n.targetsStandard,
    TargetDayType.training => l10n.targetsTraining,
    TargetDayType.rest => l10n.targetsRest,
  };
}
