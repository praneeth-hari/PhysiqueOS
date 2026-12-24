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

final _photo = find.byWidgetPredicate(
  (widget) =>
      widget is Image &&
      widget.image is AssetImage &&
      (widget.image as AssetImage).assetName.endsWith('/opening.webp'),
);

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

  double opacity(WidgetTester tester, String word) =>
      opacityOf(tester, find.text(word));

  Finder lift(String name) => find.byWidgetPredicate(
    (widget) =>
        widget is Image &&
        widget.image is AssetImage &&
        (widget.image as AssetImage).assetName.endsWith('opening-$name.webp'),
  );

  /// To [ms] after the animation started.
  Future<void> playTo(WidgetTester tester, int ms) async {
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(Duration(milliseconds: ms));
  }

  testWidgets('shows three lifts, greets by name, then opens the app', (
    tester,
  ) async {
    await open(tester, name: ' Hari Praneeth ');
    final screen = tester.getRect(find.byType(Scaffold));
    final mark = find.byType(PhysiqueOSSplashMark);
    expect(tester.getCenter(mark), screen.center);
    const lifts = ['squat', 'bench', 'pull-up'];
    for (final name in lifts) {
      expect(tester.getRect(lift(name)).overlaps(screen), isFalse);
    }

    // The mark has gone, and the lifts are there from the top to the bottom.
    await playTo(tester, 1700);
    expect(opacityOf(tester, mark), 0);
    for (final name in lifts) {
      expect(tester.getRect(lift(name)).overlaps(screen), isTrue);
    }
    expect(opacity(tester, 'Hi'), 0);
    expect(opacityOf(tester, find.textContaining('Developed by')), 0);

    await tester.pump(const Duration(milliseconds: 1000));
    for (final name in lifts) {
      expect(tester.getRect(lift(name)).overlaps(screen), isFalse);
    }
    expect(opacity(tester, 'Hi'), greaterThan(opacity(tester, 'Praneeth,')));
    expect(opacity(tester, 'ready'), 0);

    await tester.pump(const Duration(milliseconds: 1000));
    for (final word in ['Hi', 'Hari', 'Praneeth,', 'ready', 'to', 'train?']) {
      expect(opacity(tester, word), 1);
    }
    expect(opacityOf(tester, find.textContaining('Developed by')), 1);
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
    await open(tester, name: '  ', initialized: false);
    expect(find.text('there,'), findsOneWidget);
    await playTo(tester, 3950);
    await tester.pumpAndSettle();
    expect(find.text('onboarding'), findsOneWidget);
  });

  testWidgets('reduce motion shows it at once', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await open(tester, name: 'Hari');
    expect(opacity(tester, 'Hari,'), 1);
    expect(opacity(tester, 'train?'), 1);
    expect(opacityOf(tester, find.textContaining('Developed by')), 1);
    expect(
      tester
          .getRect(lift('bench'))
          .overlaps(tester.getRect(find.byType(Scaffold))),
      isFalse,
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('main'), findsOneWidget);
  });

  for (final (label, size, scale) in [
    ('a narrow phone with large text', const Size(320, 568), 2.0),
    ('landscape', const Size(740, 360), 1.0),
  ]) {
    testWidgets('fits $label, below the photo and above the credit', (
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
        tester.getRect(_photo).bottom,
        lessThanOrEqualTo(tester.getRect(find.text('Hi')).top),
      );
      expect(
        tester.getRect(find.text('train?')).bottom,
        lessThanOrEqualTo(
          tester.getRect(find.textContaining('Developed by')).top,
        ),
      );
      await tester.pumpAndSettle();
    });
  }
}
