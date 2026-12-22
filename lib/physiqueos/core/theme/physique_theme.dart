// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';

/// The PhysiqueOS colours (see `docs/physiqueos/BRAND.md`).
///
/// [lime] is the brand accent, but it is only 1.1:1 against the light canvas,
/// so it is never text, an icon or a ring there. On light surfaces the default
/// accent is [ink] (with lime content on it); on dark surfaces the default
/// accent is lime (with ink content on it). A saved accent or Material You
/// still replaces either through `AppPalette.withAccent`.
class PhysiqueOSColors {
  PhysiqueOSColors._();

  static const ink = Color(0xFF0E1012);
  static const slate = Color(0xFF1B1F23);
  static const offWhite = Color(0xFFF5F6F4);
  static const lime = Color(0xFFC6FF00);
  static const coolSlate = Color(0xFF6E7781);
}

/// The default light palette (seam S9, installed as `AppPalette.light`).
///
/// Only the neutrals, the accent and the muted text differ from upstream; the
/// macro colours stay fixed so the dashboard always reads the same.
const physiqueOSLightPalette = AppPalette(
  brightness: Brightness.light,
  canvas: PhysiqueOSColors.offWhite,
  surface: Color(0xFFFFFFFF),
  surfaceMuted: Color(0xFFECEEEB),
  border: Color(0xFFDDE1DD),
  shadow: Color(0x140E1012),
  accent: PhysiqueOSColors.ink,
  onAccent: PhysiqueOSColors.lime,
  carbsColor: Color(0xFFB87410),
  fatColor: Color(0xFFD05536),
  proteinColor: Color(0xFF1F8E80),
  textStrong: PhysiqueOSColors.ink,
  // Cool slate (#6E7781) is 4.2:1 on the canvas; this is the same hue
  // darkened to 5.6:1 so secondary text passes WCAG AA.
  textMuted: Color(0xFF5A636B),
);

/// The default dark palette (seam S9, installed as `AppPalette.dark`).
const physiqueOSDarkPalette = AppPalette(
  brightness: Brightness.dark,
  canvas: PhysiqueOSColors.ink,
  surface: PhysiqueOSColors.slate,
  surfaceMuted: Color(0xFF252A2F),
  border: Color(0xFF2E343A),
  shadow: Color(0x33000000),
  accent: PhysiqueOSColors.lime,
  onAccent: PhysiqueOSColors.ink,
  carbsColor: Color(0xFFF2B45A),
  fatColor: Color(0xFFFF937B),
  proteinColor: Color(0xFF49C9B8),
  textStrong: PhysiqueOSColors.offWhite,
  // Cool slate lightened to 4.8:1 on the muted fill, 6.3:1 on the canvas.
  textMuted: Color(0xFF8B95A0),
);
