// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/physiqueos/core/presentation/dialogs.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

void main() {
  testWidgets('a failed load says so and can be retried', (tester) async {
    var loads = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LoadOrRetry<int>(
            load: () async =>
                ++loads == 1 ? throw StateError('disk full') : loads,
            builder: (_, data, reload) =>
                TextButton(onPressed: reload, child: Text('$data')),
          ),
        ),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
    final l10n = physiqueStringsFor(const Locale('en'));
    expect(find.text(l10n.physiqueLoadError), findsOneWidget);

    await tester.tap(find.text(l10n.targetsRetry));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2'));
    await tester.pumpAndSettle();
    expect(find.text('3'), findsOneWidget);
  });

  test('numbers as people type them', () {
    expect(parseNumber(' 72,5 '), 72.5);
    expect(parseNumber('72.5'), 72.5);
    expect(parseNumber('x'), isNull);
    expect(parseNumber('Infinity'), isNull);
    expect(formatNumber(80), '80');
    expect(formatNumber(80.5), '80.5');
    expect(formatNumber(33.333333), '33.33');
  });
}
