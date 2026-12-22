// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/physiqueos/features/steps/domain/daily_steps.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

extension StepSourceLabel on StepSource {
  String label(PhysiqueStrings l10n) => switch (this) {
    StepSource.manual => l10n.stepsManual,
    StepSource.healthConnect => l10n.stepsHealthConnect,
    StepSource.sensor => l10n.stepsSensor,
  };
}

/// "8,412"
String formatSteps(BuildContext context, int steps) =>
    NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(steps);
