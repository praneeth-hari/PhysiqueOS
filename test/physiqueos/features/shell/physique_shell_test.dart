// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/app_theme.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:opennutritracker/physiqueos/features/shell/physique_shell.dart';
import 'package:opennutritracker/physiqueos/features/shell/shell_tab.dart';

ShellTab _tab(String name, [Color? color]) => ShellTab(
  id: 'nav-$name',
  icon: Icons.circle_outlined,
  selectedIcon: Icons.circle,
  label: (_) => name,
  color: color,
  page: const SizedBox(),
  appBar: (_) => AppBar(),
);

void main() {
  Future<void> show(WidgetTester tester, int selected, {Color? picked}) =>
      tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [S.delegate],
          supportedLocales: S.supportedLocales,
          themeAnimationDuration: Duration.zero,
          theme: buildAppTheme(
            picked == null
                ? AppPalette.dark
                : AppPalette.dark.withAccent(picked),
          ),
          home: PhysiqueShell(
            tabs: [_tab('today'), _tab('gym', PhysiqueOSColors.training)],
            selected: selected,
            onSelect: (_) {},
            onAdd: () {},
            body: const SizedBox(),
          ),
        ),
      );

  Color colorOf(WidgetTester tester, String name) => tester
      .widget<Icon>(
        find.descendant(
          of: find.bySemanticsIdentifier('nav-$name'),
          matching: find.byType(Icon),
        ),
      )
      .color!;

  testWidgets('the chosen tab has the colour of its part of the app', (
    tester,
  ) async {
    await show(tester, 0);
    expect(colorOf(tester, 'today'), PhysiqueOSColors.food);
    expect(colorOf(tester, 'gym'), AppPalette.dark.textMuted);
    await show(tester, 1);
    expect(colorOf(tester, 'today'), AppPalette.dark.textMuted);
    expect(colorOf(tester, 'gym'), PhysiqueOSColors.training);
  });

  testWidgets('an accent the user picked is on every tab', (tester) async {
    const picked = Color(0xFF1E88E5);
    await show(tester, 1, picked: picked);
    expect(colorOf(tester, 'gym'), picked);
  });
}
