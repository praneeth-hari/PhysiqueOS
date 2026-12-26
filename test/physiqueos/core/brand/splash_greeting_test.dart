// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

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
import 'package:opennutritracker/physiqueos/core/brand/splash_greeting.dart';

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

  double opacityOf(WidgetTester tester, Finder finder) => tester
      .widget<FadeTransition>(
        find.ancestor(of: finder, matching: find.byType(FadeTransition)).first,
      )
      .opacity
      .value;

  /// Of one letter of the greeting.
  double letter(WidgetTester tester, String letter) => tester
      .widget<Opacity>(
        find
            .ancestor(
              of: find.text(letter).first,
              matching: find.byType(Opacity),
            )
            .first,
      )
      .opacity;

  /// To [ms] after the animation started.
  Future<void> playTo(WidgetTester tester, int ms) async {
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(Duration(milliseconds: ms));
  }

  testWidgets('bursts into the P, greets by name, then opens the app', (
    tester,
  ) async {
    await open(tester, name: ' Hari Praneeth ');
    final screen = tester.getRect(find.byType(Scaffold));
    final mark = find.byType(PhysiqueOSSplashMark);
    final symbol = find.byType(PhysiqueOSSymbol).first;
    expect(tester.getCenter(mark), screen.center);
    final credit = find.textContaining('Developed by Hari Praneeth');

    // The mark has gone and the lights are spinning.
    await playTo(tester, 900);
    expect(opacityOf(tester, mark), 0);
    expect(letter(tester, 'H'), 0);
    expect(opacityOf(tester, find.text('ready to train?')), 0);
    expect(opacityOf(tester, credit), greaterThan(0));

    // The first letters are there before the last.
    await tester.pump(const Duration(milliseconds: 1400));
    expect(tester.getCenter(symbol).dy, lessThan(screen.center.dy));
    expect(letter(tester, 'H'), greaterThan(letter(tester, 'P')));

    await tester.pump(const Duration(milliseconds: 1200));
    for (final part in ['H', 'P', 'n', ',']) {
      expect(letter(tester, part), 1);
    }
    expect(opacityOf(tester, find.text('ready to train?')), 1);
    expect(opacityOf(tester, credit), 1);
    expect(find.text('main'), findsNothing);

    await tester.pumpAndSettle();
    expect(find.text('main'), findsOneWidget);
  });

  testWidgets('a tap goes on at once, and only once', (tester) async {
    await open(tester, name: 'Hari');
    await playTo(tester, 500);
    await tester.tapAt(const Offset(200, 300));
    await tester.tapAt(const Offset(200, 300));
    await tester.pumpAndSettle();
    expect(find.text('main'), findsOneWidget);
    expect(find.byType(SplashScreen, skipOffstage: false), findsNothing);
  });

  testWidgets('a tap before it starts goes on too', (tester) async {
    await open(tester, name: 'Hari');
    await tester.tapAt(const Offset(200, 300));
    await tester.pumpAndSettle();
    expect(find.text('main'), findsOneWidget);
  });

  testWidgets('the greeting is read out as a sentence', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, name: 'Hari Praneeth');
    await playTo(tester, 3900);
    expect(find.bySemanticsLabel(RegExp('Hi Hari Praneeth,')), findsOneWidget);
    expect(find.bySemanticsIdentifier('splash-skip'), findsOneWidget);
    await tester.pumpAndSettle();
    semantics.dispose();
  });

  test('the system splash before it is as black, in both modes', () {
    for (final mode in ['', '-night']) {
      expect(
        File(
          'android/app/src/main/res/values$mode/colors.xml',
        ).readAsStringSync(),
        contains('<color name="splash_background">#000000</color>'),
      );
    }
    expect(SplashGreeting.ground, const Color(0xFF000000));
  });

  testWidgets('without a name it is a plain hi', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, name: '  ', initialized: false);
    expect(find.bySemanticsLabel(RegExp('Hi there,')), findsOneWidget);
    await playTo(tester, 3950);
    await tester.pumpAndSettle();
    expect(find.text('onboarding'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('reduce motion shows it at once', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await open(tester, name: 'Hari');
    expect(letter(tester, 'H'), 1);
    expect(opacityOf(tester, find.text('ready to train?')), 1);
    expect(opacityOf(tester, find.textContaining('Developed by')), 1);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('main'), findsOneWidget);
  });

  for (final (label, size, scale) in [
    ('a narrow phone with large text', const Size(320, 568), 2.0),
    ('landscape', const Size(740, 360), 1.0),
  ]) {
    testWidgets('fits $label, below the P and above the credit', (
      tester,
    ) async {
      await open(
        tester,
        name: 'Maximiliana Alexandra Featherstonehaugh',
        size: size,
        textScale: scale,
      );
      await playTo(tester, 3900);
      expect(tester.takeException(), isNull);
      expect(
        tester.getRect(find.byType(PhysiqueOSSymbol).first).bottom,
        lessThanOrEqualTo(tester.getRect(find.text('H').first).top),
      );
      expect(
        tester.getRect(find.text('ready to train?')).bottom,
        lessThanOrEqualTo(
          tester.getRect(find.textContaining('Developed by')).top,
        ),
      );
      await tester.pumpAndSettle();
    });
  }
}
