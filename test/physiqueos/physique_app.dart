// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/app_theme.dart';
import 'package:opennutritracker/core/utils/energy_unit_provider.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:provider/provider.dart';

/// [home] in an app with its look, and upstream's strings and energy unit.
Widget physiqueApp(
  Widget home, {
  Locale locale = const Locale('en'),
  double textScale = 1,
}) => ChangeNotifierProvider(
  create: (_) => EnergyUnitProvider(usesKilojoules: false),
  child: MaterialApp(
    theme: buildAppTheme(AppPalette.dark),
    locale: locale,
    localizationsDelegates: const [
      S.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: S.supportedLocales,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: home,
  ),
);

/// Lets storage, which runs outside the test's clock, finish.
Future<void> settleStorage(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

extension ById on WidgetTester {
  Future<void> tapId(String id) async {
    final target = find.bySemanticsIdentifier(id);
    await ensureVisible(target);
    await tap(target);
    await settleStorage(this);
  }

  Future<void> enterId(String id, String text) async {
    await enterText(
      find.descendant(
        of: find.bySemanticsIdentifier(id),
        matching: find.byType(TextField),
      ),
      text,
    );
    await pumpAndSettle();
  }
}
