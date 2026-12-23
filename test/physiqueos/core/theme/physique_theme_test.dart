// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/styles/accent_colors.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/app_theme.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_look.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

const _aaText = 4.5;
const _aaGraphic = 3.0;

void _expectAtLeast(String what, Color fg, Color bg, double min) {
  expect(
    _contrast(fg, bg),
    greaterThanOrEqualTo(min),
    reason: '$what is ${_contrast(fg, bg).toStringAsFixed(2)}:1, need $min:1',
  );
}

void _expectPaletteReadable(String name, AppPalette p) {
  final grounds = {
    'canvas': p.canvas,
    'surface': p.surface,
    'surfaceMuted': p.surfaceMuted,
  };
  for (final g in grounds.entries) {
    _expectAtLeast(
      '$name textStrong on ${g.key}',
      p.textStrong,
      g.value,
      _aaText,
    );
    _expectAtLeast(
      '$name textMuted on ${g.key}',
      p.textMuted,
      g.value,
      _aaText,
    );
    // Unselected nav icons/labels, off-switch thumbs and outlines.
    _expectAtLeast(
      '$name textMuted graphic on ${g.key}',
      p.textMuted,
      g.value,
      _aaGraphic,
    );
    // Macro bars and dots are graphics.
    for (final macro in [p.carbs, p.fat, p.protein]) {
      _expectAtLeast('$name macro on ${g.key}', macro, g.value, _aaGraphic);
    }
  }
  // Buttons, selected segments, the FAB.
  _expectAtLeast('$name onAccent on accent', p.onAccent, p.accent, _aaText);
  // Selected nav item, ring, focus border and links drawn in the accent.
  for (final g in [p.canvas, p.surface]) {
    _expectAtLeast('$name accent as text on surface', p.accent, g, _aaText);
  }
  _expectAtLeast(
    '$name focus border on field fill',
    p.accent,
    p.surfaceMuted,
    _aaGraphic,
  );
  final scheme = p.colorScheme;
  _expectAtLeast('$name error on surface', scheme.error, p.surface, _aaGraphic);
  _expectAtLeast(
    '$name onError on error',
    scheme.onError,
    scheme.error,
    _aaText,
  );
}

void main() {
  group('brand palette', () {
    test('AppPalette defaults are the PhysiqueOS palettes', () {
      expect(AppPalette.light, same(physiqueOSLightPalette));
      expect(AppPalette.dark, same(physiqueOSDarkPalette));
    });

    test('the colours equal BRAND.md', () {
      expect(PhysiqueOSColors.ink, const Color(0xFF0E1012));
      expect(PhysiqueOSColors.slate, const Color(0xFF1B1F23));
      expect(PhysiqueOSColors.offWhite, const Color(0xFFF5F6F4));
      expect(PhysiqueOSColors.lime, const Color(0xFFC6FF00));
      expect(PhysiqueOSColors.coolSlate, const Color(0xFF6E7781));
      expect(PhysiqueOSColors.training, const Color(0xFFFF7A21));
      expect(PhysiqueOSColors.food, const Color(0xFFB8F03A));
      expect(PhysiqueOSColors.leaf, const Color(0xFF3F7300));
      expect(PhysiqueOSColors.water, const Color(0xFF2F9BFF));
      expect(PhysiqueOSColors.walking, const Color(0xFFFFC81E));
      expect(PhysiqueOSColors.music, const Color(0xFF9A6BFF));
      expect(PhysiqueOSColors.progress, const Color(0xFFFF4F6E));
    });

    test('light: a grey canvas and the green that reads on white', () {
      const p = physiqueOSLightPalette;
      expect(p.brightness, Brightness.light);
      expect(p.canvas, const Color(0xFFF2F2F7));
      expect(p.accent, PhysiqueOSColors.leaf);
    });

    test('dark: a black canvas and the green of food', () {
      const p = physiqueOSDarkPalette;
      expect(p.brightness, Brightness.dark);
      expect(p.canvas, const Color(0xFF08090B));
      expect(p.accent, PhysiqueOSColors.food);
    });
  });

  group('WCAG AA', () {
    test(
      'light palette',
      () => _expectPaletteReadable('light', AppPalette.light),
    );
    test('dark palette', () => _expectPaletteReadable('dark', AppPalette.dark));
  });

  group('user accent overrides', () {
    const picked = Color(0xFF7B1FA2);

    test('a saved accent replaces only the accent roles', () {
      for (final base in [AppPalette.light, AppPalette.dark]) {
        final p = base.withAccent(picked);
        expect(p.accent, picked);
        expect(p.canvas, base.canvas);
        expect(p.surface, base.surface);
        expect(p.textStrong, base.textStrong);
        expect(p.textMuted, base.textMuted);
        _expectAtLeast('onAccent on picked', p.onAccent, picked, _aaText);
      }
    });

    test('the theme follows the override and keeps the brand neutrals', () {
      final light = buildAppTheme(AppPalette.light.withAccent(picked));
      final dark = buildAppTheme(AppPalette.dark.withAccent(picked));
      expect(light.colorScheme.primary, picked);
      expect(dark.colorScheme.primary, picked);
      expect(light.scaffoldBackgroundColor, AppPalette.light.canvas);
      expect(dark.scaffoldBackgroundColor, AppPalette.dark.canvas);
    });

    test('with no override the theme uses the brand accent', () {
      expect(
        buildAppTheme(AppPalette.light).colorScheme.primary,
        PhysiqueOSColors.leaf,
      );
      expect(
        buildAppTheme(AppPalette.dark).colorScheme.primary,
        PhysiqueOSColors.food,
      );
    });

    test('every accent preset still has readable content on it', () {
      for (final c in accentPresetColors) {
        for (final base in [AppPalette.light, AppPalette.dark]) {
          final p = base.withAccent(c);
          _expectAtLeast(
            'onAccent on ${c.toARGB32().toRadixString(16)}',
            p.onAccent,
            c,
            _aaText,
          );
        }
      }
    });
  });

  test('switches show their state and thumb on any card', () {
    for (final palette in [AppPalette.light, AppPalette.dark]) {
      final track = buildAppTheme(palette).switchTheme.trackColor!;
      for (final states in [
        {WidgetState.selected},
        <WidgetState>{},
      ]) {
        final color = track.resolve(states)!;
        _expectAtLeast('thumb', Colors.white, color, _aaGraphic);
        _expectAtLeast('track', color, palette.surface, _aaGraphic);
      }
    }
  });

  test('the theme moves like an iPhone, and still knows the phone', () {
    final theme = buildAppTheme(AppPalette.light);
    expect(
      theme.pageTransitionsTheme.builders[TargetPlatform.android],
      isA<CupertinoPageTransitionsBuilder>(),
    );
    expect(theme.platform, defaultTargetPlatform);
  });

  test('text is Inter in calm weights, with Nunito for its gaps', () {
    final texts = buildAppTheme(AppPalette.light).textTheme;
    for (final style in [
      texts.displayLarge,
      texts.headlineLarge,
      texts.titleLarge,
      texts.bodyMedium,
      texts.labelSmall,
    ]) {
      expect(style!.fontFamily, 'Inter');
      expect(style.fontFamilyFallback, contains('Nunito'));
      expect(style.fontWeight!.value, lessThanOrEqualTo(500));
    }
  });

  testWidgets('bold text is as calm as the rest', (tester) async {
    final font = File('assets/physiqueos/fonts/Inter.ttf').readAsBytesSync();
    await tester.runAsync(
      (FontLoader(
        'Inter',
      )..addFont(Future.value(ByteData.sublistView(font)))).load,
    );
    double width(FontWeight weight) => (TextPainter(
      text: TextSpan(
        text: 'Hamstrings 1,652 kcal',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 100,
          fontWeight: weight,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout()).width;
    expect(width(FontWeight.w400), lessThan(width(FontWeight.w500)));
    for (final bold in [FontWeight.w600, FontWeight.w700, FontWeight.w800]) {
      expect(width(bold), closeTo(width(FontWeight.w500), 1));
    }
  });

  for (final palette in [AppPalette.light, AppPalette.dark]) {
    testWidgets('a chosen chip stands out, ${palette.brightness}', (
      tester,
    ) async {
      final theme = buildAppTheme(palette);
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Column(
              children: [
                for (final (name, isChosen) in [('Mon', true), ('Sun', false)])
                  FilterChip(
                    label: Text(name),
                    selected: isChosen,
                    showCheckmark: false,
                    onSelected: (_) {},
                  ),
              ],
            ),
          ),
        ),
      );
      Color ground(String name) => tester
          .widgetList<Ink>(
            find.descendant(
              of: find.widgetWithText(FilterChip, name),
              matching: find.byType(Ink),
            ),
          )
          .map((ink) => (ink.decoration! as ShapeDecoration).color!)
          .first;
      Color label(String name) =>
          DefaultTextStyle.of(tester.element(find.text(name))).style.color!;
      expect(_contrast(ground('Mon'), ground('Sun')), greaterThan(4.5));
      expect(_contrast(label('Mon'), ground('Mon')), greaterThan(4.5));
      expect(_contrast(label('Sun'), ground('Sun')), greaterThan(4.5));
    });
  }

  testWidgets('the page colour is behind pages that leave the bars out', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(AppPalette.light),
        builder: (_, child) => PhysiquePageGround(child: child!),
        home: const SafeArea(child: Scaffold()),
      ),
    );
    expect(
      tester
          .widget<ColoredBox>(
            find
                .descendant(
                  of: find.byType(PhysiquePageGround),
                  matching: find.byType(ColoredBox),
                )
                .first,
          )
          .color,
      AppPalette.light.canvas,
    );
  });
}
