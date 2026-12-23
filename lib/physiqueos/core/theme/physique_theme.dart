// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';

/// The PhysiqueOS colours (see `docs/physiqueos/BRAND.md`).
///
/// [ink] and [lime] are the symbol's. Every part of the app has a light of its
/// own: [training], [food], [water], [walking], [music] and [progress]. The
/// accent is [food] on black, and [leaf] on white, where [food] cannot be read.
/// A saved accent or Material You still replaces it through
/// `AppPalette.withAccent`.
class PhysiqueOSColors {
  PhysiqueOSColors._();

  static const ink = Color(0xFF0E1012);
  static const slate = Color(0xFF1B1F23);
  static const offWhite = Color(0xFFF5F6F4);
  static const lime = Color(0xFFC6FF00);
  static const coolSlate = Color(0xFF6E7781);

  static const training = Color(0xFFFF7A21);
  static const food = Color(0xFFB8F03A);
  static const leaf = Color(0xFF3F7300);
  static const water = Color(0xFF2F9BFF);
  static const walking = Color(0xFFFFC81E);
  static const music = Color(0xFF9A6BFF);
  static const progress = Color(0xFFFF4F6E);
}

/// The default light palette (seam S9, installed as `AppPalette.light`).
const physiqueOSLightPalette = AppPalette(
  brightness: Brightness.light,
  canvas: Color(0xFFF2F2F7),
  surface: Color(0xFFFFFFFF),
  surfaceMuted: Color(0xFFE7E8ED),
  border: Color(0xFFE7E8ED),
  shadow: Color(0x0D1A2030),
  accent: PhysiqueOSColors.leaf,
  onAccent: Color(0xFFFFFFFF),
  carbsColor: Color(0xFFAE6D0C),
  fatColor: Color(0xFFCB4F31),
  proteinColor: Color(0xFF1C8477),
  textStrong: Color(0xFF0D0F12),
  textMuted: Color(0xFF5B606A),
);

/// The default dark palette (seam S9, installed as `AppPalette.dark`).
const physiqueOSDarkPalette = AppPalette(
  brightness: Brightness.dark,
  canvas: Color(0xFF08090B),
  surface: Color(0xFF17181C),
  surfaceMuted: Color(0xFF26282E),
  border: Color(0xFF212328),
  shadow: Color(0x33000000),
  accent: PhysiqueOSColors.food,
  onAccent: Color(0xFF101600),
  carbsColor: Color(0xFFF0A72B),
  fatColor: Color(0xFFFF7C62),
  proteinColor: Color(0xFF37C99A),
  textStrong: Color(0xFFF6F7F9),
  textMuted: Color(0xFFA1A5AE),
);
