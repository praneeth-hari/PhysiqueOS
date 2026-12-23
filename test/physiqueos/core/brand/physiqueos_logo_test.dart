// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/presentation/splash_screen.dart';
import 'package:opennutritracker/core/presentation/widgets/app_banner_version.dart';
import 'package:opennutritracker/core/presentation/widgets/home_appbar.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/brand/physiqueos_logo.dart';

/// Seam B4 in the app: the PhysiqueOS "P" replaces the OpenNutriTracker logo.
void main() {
  Widget app(Widget home, {Brightness brightness = Brightness.light}) =>
      MaterialApp(
        theme: ThemeData(brightness: brightness),
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en')],
        home: home,
        routes: {
          NavigationOptions.mainRoute: (_) => const Text('main'),
          NavigationOptions.onboardingRoute: (_) => const Text('onboarding'),
        },
      );

  Color symbolColor(WidgetTester tester) =>
      tester.widget<PhysiqueOSSymbol>(find.byType(PhysiqueOSSymbol)).color;

  test('the symbol geometry matches the master SVG', () {
    final svg = File(
      'assets/physiqueos/brand/physiqueos_symbol.svg',
    ).readAsStringSync();
    final paths = RegExp(r'\bd="([^"]+)"').allMatches(svg).toList();
    expect(paths, hasLength(PhysiqueOSSymbolGeometry.shapes.length));
    for (var i = 0; i < paths.length; i++) {
      final points = RegExp(r'(-?[\d.]+),(-?[\d.]+)')
          .allMatches(paths[i].group(1)!)
          .map(
            (m) => Offset(double.parse(m.group(1)!), double.parse(m.group(2)!)),
          )
          .toList();
      expect(points, PhysiqueOSSymbolGeometry.shapes[i], reason: 'path $i');
    }
    expect(svg, contains('viewBox="0 0 500 650"'));
  });

  test('the brand colours match the Android resources', () {
    final colors = File(
      'android/app/src/main/res/values/physiqueos_colors.xml',
    ).readAsStringSync();
    String hex(Color c) =>
        '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
    expect(colors, contains('>${hex(PhysiqueOSBrandColors.ink)}<'));
    expect(colors, contains('>${hex(PhysiqueOSBrandColors.lime)}<'));
  });

  testWidgets('the logo is ink on a light theme', (tester) async {
    await tester.pumpWidget(app(const PhysiqueOSLogo()));
    expect(symbolColor(tester), PhysiqueOSBrandColors.ink);
  });

  testWidgets('the logo is lime on a dark theme', (tester) async {
    await tester.pumpWidget(
      app(const PhysiqueOSLogo(), brightness: Brightness.dark),
    );
    expect(symbolColor(tester), PhysiqueOSBrandColors.lime);
  });

  testWidgets('the home app bar shows the PhysiqueOS logo', (tester) async {
    await tester.pumpWidget(app(const Scaffold(appBar: HomeAppbar())));
    await tester.pumpAndSettle();
    expect(find.byType(PhysiqueOSLogo), findsOneWidget);
    expect(find.byType(SvgPicture), findsNothing);
  });

  testWidgets('the version banner shows the PhysiqueOS logo', (tester) async {
    await tester.pumpWidget(
      app(const Scaffold(body: AppBannerVersion(versionNumber: '1.0.0'))),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PhysiqueOSLogo), findsOneWidget);
    expect(find.byType(SvgPicture), findsNothing);
  });

  testWidgets(
    'the splash shows the lime mark on ink, pulses once and routes on',
    (tester) async {
      await tester.pumpWidget(app(const SplashScreen(userInitialized: true)));
      expect(find.byType(PhysiqueOSSplashMark), findsOneWidget);
      expect(
        tester.getCenter(find.byType(PhysiqueOSSplashMark)),
        tester.getCenter(find.byType(Scaffold)),
      );
      expect(find.text('Developed by Hari Praneeth'), findsOneWidget);
      expect(find.byType(SvgPicture), findsNothing);
      expect(symbolColor(tester), PhysiqueOSBrandColors.lime);
      final circle = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(PhysiqueOSSplashMark),
          matching: find.byType(DecoratedBox),
        ),
      );
      expect(
        (circle.decoration as BoxDecoration).color,
        PhysiqueOSBrandColors.ink,
      );

      double scale() => tester
          .widget<Transform>(
            find.descendant(
              of: find.byType(PhysiqueOSSplashMark),
              matching: find.byType(Transform),
            ),
          )
          .transform
          .getMaxScaleOnAxis();

      expect(scale(), 1);
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 850));
      expect(scale(), greaterThan(1));
      await tester.pumpAndSettle();
      expect(find.text('main'), findsOneWidget);
    },
  );

  testWidgets('the splash mark ends at its resting size', (tester) async {
    final controller = AnimationController(vsync: const TestVSync(), value: 1);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      app(
        Center(child: PhysiqueOSSplashMark(animation: controller, size: 168)),
      ),
    );
    final transform = tester.widget<Transform>(
      find.descendant(
        of: find.byType(PhysiqueOSSplashMark),
        matching: find.byType(Transform),
      ),
    );
    expect(transform.transform.getMaxScaleOnAxis(), closeTo(1, 1e-9));
  });
}
