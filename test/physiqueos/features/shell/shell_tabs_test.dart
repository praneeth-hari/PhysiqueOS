// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/features/diary/diary_page.dart';
import 'package:opennutritracker/features/home/home_page.dart';
import 'package:opennutritracker/features/profile/profile_page.dart';
import 'package:opennutritracker/features/trends/presentation/trends_page.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/features/shell/physiqueos_shell_tabs.dart';
import 'package:opennutritracker/physiqueos/features/shell/shell_tab.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

import '../../../helpers/test_l10n.dart';

Future<List<ShellTab>> _pumpTabs(WidgetTester tester, {Locale? locale}) async {
  late List<ShellTab> tabs;
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: S.supportedLocales,
      home: Builder(
        builder: (context) {
          tabs = physiqueOSShellTabs(context);
          return const SizedBox();
        },
      ),
    ),
  );
  return tabs;
}

void main() {
  testWidgets('without PhysiqueOS, exactly upstream\'s four tabs, in order', (
    tester,
  ) async {
    final tabs = await _pumpTabs(tester);
    expect(tabs.map((t) => t.id), [
      'nav-home',
      'nav-diary',
      'nav-trends',
      'nav-you',
    ]);
    expect(tabs[0].page, isA<HomePage>());
    expect(tabs[1].page, isA<DiaryPage>());
    expect(tabs[2].page, isA<TrendsPage>());
    expect(tabs[3].page, isA<ProfilePage>());
  });

  testWidgets('labels and app bars come from the localisation', (tester) async {
    final tabs = await _pumpTabs(tester);
    final context = tester.element(find.byType(SizedBox));
    expect(tabs.map((t) => t.label(context)), [
      l10nEn.homeLabel,
      physiqueStringsFor(const Locale('en')).mealsTab,
      physiqueStringsFor(const Locale('en')).progress,
      l10nEn.youLabel,
    ]);
    for (final tab in tabs.skip(1)) {
      expect(tab.appBar(context), isA<PreferredSizeWidget>());
    }
  });

  testWidgets('every tab has distinct icons and a kebab-case id', (
    tester,
  ) async {
    final tabs = await _pumpTabs(tester);
    expect(tabs.map((t) => t.id).toSet(), hasLength(tabs.length));
    expect(tabs.map((t) => t.icon).toSet(), hasLength(tabs.length));
    for (final tab in tabs) {
      expect(tab.id, matches(RegExp(r'^[a-z]+(-[a-z]+)*$')));
      expect(tab.icon, isNot(tab.selectedIcon));
    }
  });

  test('the FAB sits in the middle of the bar, extra tab on the left', () {
    expect(shellTabsLeftOfFab(4), 2);
    expect(shellTabsLeftOfFab(5), 3);
    expect(shellTabsLeftOfFab(3), 2);
    expect(shellTabsLeftOfFab(2), 1);
  });

  test('both sides of the FAB get the same width', () {
    for (var count = 2; count <= 6; count++) {
      final left = shellTabsLeftOfFab(count);
      int sum(int from, int to) => [
        for (var i = from; i < to; i++) shellTabFlex(i, count),
      ].fold(0, (a, b) => a + b);
      expect(sum(0, left), sum(left, count));
    }
  });
}
