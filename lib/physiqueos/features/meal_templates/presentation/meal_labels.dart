// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/generated/l10n.dart';

extension IntakeTypeLabel on IntakeTypeEntity {
  String label(BuildContext context) => switch (this) {
    IntakeTypeEntity.breakfast => S.of(context).breakfastLabel,
    IntakeTypeEntity.lunch => S.of(context).lunchLabel,
    IntakeTypeEntity.dinner => S.of(context).dinnerLabel,
    IntakeTypeEntity.snack => S.of(context).snackLabel,
  };
}

String dayLabel(BuildContext context, DateTime day) => DateFormat.MMMEd(
  Localizations.localeOf(context).toLanguageTag(),
).format(day);
