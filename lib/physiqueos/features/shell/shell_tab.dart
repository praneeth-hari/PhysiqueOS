// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';

/// One tab of the main screen's bottom navigation: its page, its app bar and
/// how it looks in the bar.
///
/// [id] is the Semantics identifier of the nav item (kebab-case, locale
/// independent, e.g. `nav-home`), so tests and store-screenshot scripts keep
/// finding a tab whatever language the label is in.
@immutable
class ShellTab {
  final String id;
  final IconData icon;
  final IconData selectedIcon;
  final String Function(BuildContext context) label;
  final Widget page;
  final PreferredSizeWidget Function(BuildContext context) appBar;

  /// A button beside the page's large title.
  final WidgetBuilder? action;

  /// The colour of the page's part of the app. The accent without one.
  final Color? color;

  const ShellTab({
    required this.id,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.page,
    required this.appBar,
    this.action,
    this.color,
  });
}

/// How many tabs sit left of the docked Add button. The bar is balanced when
/// the count is even; with an odd count the extra tab goes on the left.
int shellTabsLeftOfFab(int tabCount) => (tabCount + 1) ~/ 2;

/// The width share of the tab at [index]. Both sides of the Add button get the
/// same room, so the button stays in its gap with an odd number of tabs too.
int shellTabFlex(int index, int tabCount) {
  final left = shellTabsLeftOfFab(tabCount);
  return index < left ? tabCount - left : left;
}
