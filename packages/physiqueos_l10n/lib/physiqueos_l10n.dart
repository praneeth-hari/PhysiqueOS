// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

/// PhysiqueOS's own strings (plan AD-2).
library;

import 'package:flutter/widgets.dart';
import 'package:physiqueos_l10n/generated/physiqueos_strings.dart';

export 'package:physiqueos_l10n/generated/physiqueos_strings.dart'
    show PhysiqueStrings;

/// The strings for the app's current language, or English where PhysiqueOS is
/// not translated.
///
/// Looked up from the locale instead of through a delegate, so upstream's
/// `MaterialApp` needs no change.
PhysiqueStrings physiqueStringsOf(BuildContext context) =>
    physiqueStringsFor(Localizations.localeOf(context));

PhysiqueStrings physiqueStringsFor(Locale locale) => lookupPhysiqueStrings(
  PhysiqueStrings.delegate.isSupported(locale) ? locale : const Locale('en'),
);
