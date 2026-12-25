// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/home/today_tiles.dart';
import 'package:opennutritracker/physiqueos/features/steps/presentation/steps_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

import '../../physique_app.dart';
import 'steps_test.dart' show StepHarness;

final _l10n = physiqueStringsFor(const Locale('en'));

void main() {
  late StepHarness h;

  Future<void> show(
    WidgetTester tester, {
    StepHarness? harness,
    Widget home = const StepsScreen(),
    Size size = const Size(420, 900),
    double textScale = 1,
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    h = harness ?? StepHarness();
    locator
      ..registerSingleton(h.steps)
      ..registerSingleton(h.service)
      ..registerSingleton<GetConfigUsecase>(h.config);
    addTearDown(locator.reset);
    await tester.pumpWidget(
      physiqueApp(home, locale: locale, textScale: textScale),
    );
    await settleStorage(tester);
  }

  final today = Scaffold(
    body: Builder(
      builder: (context) => ListView(
        children: const [
          TodayTiles(waterMl: 0, waterGoalMl: 2500, usesImperialUnits: false),
        ],
      ),
    ),
  );

  testWidgets('from Today, a number is entered, removed and brought back', (
    tester,
  ) async {
    await show(tester, home: today);
    expect(find.text(_l10n.stepsOff), findsOneWidget);
    await tester.tapId('home-steps');
    await tester.tapId('steps-day-2026-10-14');
    await tester.enterId('physique-text-input', '8412');
    await tester.tapId('physique-text-ok');
    expect(find.text('8,412 · ${_l10n.stepsManual}'), findsOneWidget);
    await tester.pageBack();
    await settleStorage(tester);
    expect(find.text('8,412'), findsOneWidget);

    await tester.tapId('home-steps');
    await tester.tapId('steps-clear-2026-10-14');
    expect(find.text('8,412 · ${_l10n.stepsManual}'), findsNothing);

    await tester.tap(find.text(_l10n.undo));
    await settleStorage(tester);
    expect(find.text('8,412 · ${_l10n.stepsManual}'), findsOneWidget);
  });

  testWidgets('Today says whether anything counts', (tester) async {
    await show(tester, home: today);
    await tester.runAsync(h.service.startCountingWithPhone);
    await settleStorage(tester);
    expect(find.text(_l10n.stepsNone), findsOneWidget);

    h.phone.allowed = false;
    await tester.runAsync(h.service.refresh);
    await settleStorage(tester);
    expect(find.text(_l10n.stepsOff), findsOneWidget);
  });

  testWidgets('the phone\'s steps are labelled partial', (tester) async {
    await show(tester);
    await tester.tap(find.byType(Switch));
    await settleStorage(tester);
    h.phone.count = 700;
    await tester.runAsync(h.service.refresh);
    await settleStorage(tester);
    expect(find.text('700 · Partial (phone sensor)'), findsOneWidget);
    expect(find.text(_l10n.stepsHealthConnectAsk), findsNothing);
  });

  testWidgets('a refusal says where to allow it', (tester) async {
    await show(tester);
    h.phone
      ..allowed = false
      ..allowsWhenAsked = false;
    await tester.tap(find.byType(Switch));
    await settleStorage(tester);
    expect(find.text(_l10n.stepsPhoneDenied), findsOneWidget);
    await tester.tap(find.text(_l10n.stepsPhoneSettings));
    expect(h.phone.settingsOpened, 1);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
  });

  testWidgets('a permission taken back later says so too', (tester) async {
    await show(tester);
    await tester.tap(find.byType(Switch));
    await settleStorage(tester);
    expect(find.text(_l10n.stepsPhoneHelp), findsOneWidget);
    h.phone.allowed = false;
    await tester.runAsync(h.service.refresh);
    await settleStorage(tester);
    expect(find.text(_l10n.stepsPhoneDenied), findsOneWidget);
  });

  testWidgets('no phone counter, no switch; Health Connect only where it is '
      'declared', (tester) async {
    final harness = StepHarness(healthConnect: true)..phone.supported = false;
    await show(tester, harness: harness);
    expect(find.byType(Switch), findsNothing);
    harness.health.grants = false;
    await tester.tapId('steps-health-connect');
    expect(find.text(_l10n.stepsHealthConnectDenied), findsOneWidget);
    harness.health
      ..grants = true
      ..steps = (_, _) => 9000;
    await tester.tapId('steps-health-connect');
    expect(find.text('9,000 · ${_l10n.stepsHealthConnect}'), findsNWidgets(2));
  });

  testWidgets('without activity tracking, Today has no steps', (tester) async {
    final harness = StepHarness()..config.showActivityTracking = false;
    await show(tester, harness: harness, home: today);
    expect(find.bySemanticsIdentifier('home-steps'), findsNothing);
  });

  for (final (name, locale, scale) in [
    ('twice the text size', const Locale('en'), 2.0),
    ('Arabic', const Locale('ar'), 1.0),
  ]) {
    testWidgets('fits a narrow phone with $name', (tester) async {
      await show(
        tester,
        size: const Size(320, 640),
        locale: locale,
        textScale: scale,
        home: today,
      );
      await tester.tapId('home-steps');
      expect(tester.takeException(), isNull);
    });
  }
}
