// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:get_it/get_it.dart';

/// The upstream Settings and onboarding rows PhysiqueOS turns off (seam S4).
///
/// `registerPhysiqueOS` registers one, so the app always uses it. Where it is
/// not registered (upstream's own tests), every row shows, as upstream.
class PhysiqueOSSettingsRows {
  /// Settings → About → Support (upstream's Support page): the tip jar,
  /// rating and sharing upstream's store listing, and upstream's translation
  /// project. PhysiqueOS sells nothing and has no store listing, so the row
  /// is hidden (M1). The source link stays in the About dialog, and Report
  /// Error stays in Settings.
  final bool showSupport;

  /// Settings → Food databases, and the same list in onboarding: switches for
  /// the databases upstream's backend serves. Without that backend the
  /// built-in foods answer instead, whatever the switches say, so they are
  /// hidden.
  final bool showFoodSources;

  /// Settings → Theme, and the same choice in onboarding. PhysiqueOS is always
  /// dark (seam S9), so there is nothing to choose.
  final bool showTheme;

  const PhysiqueOSSettingsRows({
    this.showSupport = false,
    this.showFoodSources = false,
    this.showTheme = false,
  });

  /// Whether Settings shows the Support row.
  static bool showsSupport(GetIt locator) =>
      !locator.isRegistered<PhysiqueOSSettingsRows>() ||
      locator<PhysiqueOSSettingsRows>().showSupport;

  /// Whether Settings and onboarding show the food database switches.
  static bool showsFoodSources(GetIt locator) =>
      !locator.isRegistered<PhysiqueOSSettingsRows>() ||
      locator<PhysiqueOSSettingsRows>().showFoodSources;

  /// Whether Settings and onboarding let the user choose light or dark.
  static bool showsTheme(GetIt locator) =>
      !locator.isRegistered<PhysiqueOSSettingsRows>() ||
      locator<PhysiqueOSSettingsRows>().showTheme;
}
