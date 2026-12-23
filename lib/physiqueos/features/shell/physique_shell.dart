// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_look.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:opennutritracker/physiqueos/features/shell/shell_tab.dart';

/// The main screen's pages with a large title each, over a bar of glass with
/// the tabs, and the Add button beside it (seam S2).
class PhysiqueShell extends StatelessWidget {
  final List<ShellTab> tabs;
  final int selected;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;
  final Widget body;

  const PhysiqueShell({
    super.key,
    required this.tabs,
    required this.selected,
    required this.onSelect,
    required this.onAdd,
    required this.body,
  });

  /// Shows the tab with [id]. Does nothing outside the main screen.
  static void open(BuildContext context, String id) {
    final shell = context.findAncestorWidgetOfExactType<PhysiqueShell>();
    final index = shell?.tabs.indexWhere((tab) => tab.id == id) ?? -1;
    if (index >= 0) shell!.onSelect(index);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canvas = theme.scaffoldBackgroundColor;
    final tab = tabs[selected];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: theme.brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Today greets instead.
              if (tab.id != 'nav-home')
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Dimens.spacing20,
                    Dimens.spacing16,
                    Dimens.spacing20,
                    Dimens.spacing8,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            tab.label(context),
                            style: theme.textTheme.headlineLarge,
                          ),
                        ),
                      ),
                      ?tab.action?.call(context),
                    ],
                  ),
                ),
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(child: body),
                    // The page fades out over the bar instead of being cut.
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 24,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [canvas.withValues(alpha: 0), canvas],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.only(bottom: Dimens.spacing12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing12),
            // Five labels side by side have no room to grow much.
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Row(
                    spacing: Dimens.spacing8,
                    children: [
                      Expanded(child: _tabs(context)),
                      _add(context),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tabs(BuildContext context) => Container(
    decoration: glass(context),
    padding: const EdgeInsets.all(5),
    child: Row(
      children: [
        for (final (index, tab) in tabs.indexed)
          Expanded(
            child: _TabItem(
              tab: tab,
              isSelected: index == selected,
              onTap: () => onSelect(index),
            ),
          ),
      ],
    ),
  );

  Widget _add(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // The brand's green for white pages is for text; a button can be brighter.
    final (color, onColor) = scheme.primary == PhysiqueOSColors.leaf
        ? (PhysiqueOSColors.food, physiqueOSDarkPalette.onAccent)
        : (scheme.primary, scheme.onPrimary);
    return Semantics(
      identifier: 'fab-add-item',
      button: true,
      label: S.of(context).addLabel,
      child: Material(
        color: color,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onAdd,
          child: SizedBox.square(
            dimension: 64,
            child: Icon(Icons.add_rounded, size: 30, color: onColor),
          ),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  final ShellTab tab;
  final bool isSelected;
  final VoidCallback onTap;

  const _TabItem({
    required this.tab,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = isSelected ? scheme.primary : scheme.onSurfaceVariant;
    return Semantics(
      identifier: tab.id,
      button: true,
      selected: isSelected,
      child: Material(
        color: isSelected
            ? scheme.onSurface.withValues(alpha: 0.08)
            : Colors.transparent,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: SizedBox(
            height: 54,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 2,
              children: [
                Icon(
                  isSelected ? tab.selectedIcon : tab.icon,
                  color: color,
                  size: 23,
                ),
                Text(
                  tab.label(context),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: color,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
