// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';

/// The PhysiqueOS colours (see `docs/physiqueos/BRAND.md`).
///
/// [ink] and [lime] are the symbol's. Every part of the app has a light of its
/// own: [training], [food], [water], [walking], [music] and [progress]. The
/// accent is [food], and a part's own colour inside it (`SectionTheme`). A saved
/// accent or Material You still replaces both through `AppPalette.withAccent`.
class PhysiqueOSColors {
  PhysiqueOSColors._();

  static const ink = Color(0xFF0E1012);
  static const slate = Color(0xFF1B1F23);
  static const offWhite = Color(0xFFF5F6F4);
  static const lime = Color(0xFFC6FF00);
  static const coolSlate = Color(0xFF6E7781);

  static const training = Color(0xFFFF7A21);
  static const food = Color(0xFFB8F03A);
  static const water = Color(0xFF2F9BFF);
  static const walking = Color(0xFFFFC81E);
  static const music = Color(0xFF9A6BFF);
  static const progress = Color(0xFFFF4F6E);
}

/// The palette (seam S9, installed as `AppPalette.dark`). There is no light one:
/// the app is always dark.
const physiqueOSDarkPalette = AppPalette(
  brightness: Brightness.dark,
  canvas: Color(0xFF08090B),
  surface: Color(0xFF191A1F),
  surfaceMuted: Color(0xFF292B32),
  border: Color(0xFF2B2D34),
  shadow: Color(0x33000000),
  accent: PhysiqueOSColors.food,
  onAccent: Color(0xFF101600),
  carbsColor: Color(0xFFF0A72B),
  fatColor: Color(0xFFFF7C62),
  proteinColor: Color(0xFF37C99A),
  textStrong: Color(0xFFF6F7F9),
  textMuted: Color(0xFFA9ADB6),
);
