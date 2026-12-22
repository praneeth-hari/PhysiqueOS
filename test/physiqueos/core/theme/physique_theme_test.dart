// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/styles/accent_colors.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/app_theme.dart';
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
    });

    test('light: off-white canvas, ink text, ink accent with lime on it', () {
      const p = physiqueOSLightPalette;
      expect(p.brightness, Brightness.light);
      expect(p.canvas, PhysiqueOSColors.offWhite);
      expect(p.textStrong, PhysiqueOSColors.ink);
      expect(p.accent, PhysiqueOSColors.ink);
      expect(p.onAccent, PhysiqueOSColors.lime);
    });

    test('dark: ink canvas, slate surface, lime accent with ink on it', () {
      const p = physiqueOSDarkPalette;
      expect(p.brightness, Brightness.dark);
      expect(p.canvas, PhysiqueOSColors.ink);
      expect(p.surface, PhysiqueOSColors.slate);
      expect(p.accent, PhysiqueOSColors.lime);
      expect(p.onAccent, PhysiqueOSColors.ink);
    });

    test('lime is never the accent on the light canvas (1.1:1)', () {
      expect(
        _contrast(PhysiqueOSColors.lime, PhysiqueOSColors.offWhite),
        lessThan(1.2),
      );
      expect(AppPalette.light.accent, isNot(PhysiqueOSColors.lime));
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
      expect(light.scaffoldBackgroundColor, PhysiqueOSColors.offWhite);
      expect(dark.scaffoldBackgroundColor, PhysiqueOSColors.ink);
    });

    test('with no override the theme uses the brand accent', () {
      expect(
        buildAppTheme(AppPalette.light).colorScheme.primary,
        PhysiqueOSColors.ink,
      );
      expect(
        buildAppTheme(AppPalette.dark).colorScheme.primary,
        PhysiqueOSColors.lime,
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
}
