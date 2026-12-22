// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/profile_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_profiles_usecase.dart';
import 'package:opennutritracker/core/presentation/splash_screen.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/brand/physiqueos_logo.dart';

class _Profiles extends Fake implements GetProfilesUsecase {
  final String name;
  _Profiles(this.name);

  @override
  ProfileEntity? getActiveProfile() => ProfileEntity(
    id: '1',
    name: name,
    createdAt: DateTime.utc(2026),
    boxSuffix: '',
  );
}

/// Seam B4: the greeting while the app opens.
void main() {
  setUp(locator.reset);
  tearDown(locator.reset);

  Future<void> open(
    WidgetTester tester, {
    String? name,
    Size size = const Size(412, 892),
    double textScale = 1,
    bool initialized = true,
  }) async {
    if (name != null) {
      locator.registerSingleton<GetProfilesUsecase>(_Profiles(name));
    }
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en')],
        home: SplashScreen(userInitialized: initialized),
        routes: {
          NavigationOptions.mainRoute: (_) => const Text('main'),
          NavigationOptions.onboardingRoute: (_) => const Text('onboarding'),
        },
      ),
    );
  }

  double opacity(WidgetTester tester, String text) => tester
      .widget<FadeTransition>(
        find
            .ancestor(
              of: find.text(text),
              matching: find.byType(FadeTransition),
            )
            .first,
      )
      .opacity
      .value;

  /// To [ms] after the animation started.
  Future<void> playTo(WidgetTester tester, int ms) async {
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(Duration(milliseconds: ms));
  }

  testWidgets('greets by name, then asks, then opens the app', (tester) async {
    await open(tester, name: ' Hari Praneeth ');
    final mark = find.byType(PhysiqueOSSplashMark);
    final start = tester.getCenter(mark);
    expect(start, tester.getCenter(find.byType(Scaffold)));
    expect(opacity(tester, 'Hi Hari Praneeth!'), 0);

    await playTo(tester, 650);
    expect(opacity(tester, 'Hi Hari Praneeth!'), 1);
    expect(opacity(tester, 'Ready to train?'), 0);
    expect(tester.getCenter(mark).dy, lessThan(start.dy));

    await tester.pump(const Duration(milliseconds: 450));
    expect(opacity(tester, 'Ready to train?'), 1);
    expect(find.text('main'), findsNothing);

    await tester.pumpAndSettle();
    expect(find.text('main'), findsOneWidget);
  });

  testWidgets('without a name it is a plain hi', (tester) async {
    await open(tester, name: '  ', initialized: false);
    expect(find.text('Hi!'), findsOneWidget);
    await playTo(tester, 1650);
    await tester.pumpAndSettle();
    expect(find.text('onboarding'), findsOneWidget);
  });

  testWidgets('reduce motion shows it at once', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await open(tester, name: 'Hari');
    expect(opacity(tester, 'Hi Hari!'), 1);
    expect(opacity(tester, 'Ready to train?'), 1);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('main'), findsOneWidget);
  });

  for (final (label, size, scale) in [
    ('a narrow phone with large text', const Size(320, 568), 2.0),
    ('landscape', const Size(740, 360), 1.0),
  ]) {
    testWidgets('fits $label, above the credit', (tester) async {
      await open(
        tester,
        name: 'Maximiliana Alexandra Featherstonehaugh',
        size: size,
        textScale: scale,
      );
      await playTo(tester, 1400);
      expect(tester.takeException(), isNull);
      expect(
        tester.getRect(find.text('Ready to train?')).bottom,
        lessThanOrEqualTo(
          tester.getRect(find.textContaining('Developed by')).top,
        ),
      );
      await tester.pumpAndSettle();
    });
  }
}
