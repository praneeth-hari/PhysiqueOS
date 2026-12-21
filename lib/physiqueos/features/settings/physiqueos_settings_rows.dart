// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:get_it/get_it.dart';

/// The upstream Settings rows PhysiqueOS turns off (seam S4).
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

  const PhysiqueOSSettingsRows({this.showSupport = false});

  /// Whether Settings shows the Support row.
  static bool showsSupport(GetIt locator) =>
      !locator.isRegistered<PhysiqueOSSettingsRows>() ||
      locator<PhysiqueOSSettingsRows>().showSupport;
}
