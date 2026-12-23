// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';

/// Upstream's bold titles and numbers, calm like ours (seams S17 and S18).
FontWeight get physiqueBold =>
    locator.isRegistered<PhysiqueStore>() ? FontWeight.w500 : FontWeight.w700;

bool _fontLicenseRegistered = false;

/// Lists the licence of our font on the licence page.
void registerFontLicense() {
  if (_fontLicenseRegistered) return; // Entries cannot be removed.
  _fontLicenseRegistered = true;
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Inter',
    ], await rootBundle.loadString('assets/physiqueos/fonts/Inter-OFL.txt'));
  });
}

/// Inter in calm weights, in place of upstream's heavy Nunito (seam S9). It is
/// the free font closest to the one of iPhones. Nunito still draws the letters
/// it has not.
TextTheme physiqueTextTheme(TextTheme texts) {
  TextStyle? styled(TextStyle? style, [double spacing = -0.012]) =>
      style?.copyWith(
        fontFamily: 'Inter',
        fontFamilyFallback: const ['Nunito'],
        fontWeight: style.fontWeight!.value > 500 ? FontWeight.w500 : null,
        letterSpacing: style.fontSize! * spacing,
      );
  return texts.copyWith(
    displayLarge: styled(texts.displayLarge, -0.035),
    displayMedium: styled(texts.displayMedium, -0.035),
    displaySmall: styled(texts.displaySmall, -0.03),
    headlineLarge: styled(texts.headlineLarge, -0.03),
    headlineMedium: styled(texts.headlineMedium, -0.03),
    headlineSmall: styled(texts.headlineSmall, -0.025),
    titleLarge: styled(texts.titleLarge, -0.02),
    titleMedium: styled(texts.titleMedium),
    titleSmall: styled(texts.titleSmall),
    bodyLarge: styled(texts.bodyLarge),
    bodyMedium: styled(texts.bodyMedium),
    bodySmall: styled(texts.bodySmall, 0),
    labelLarge: styled(texts.labelLarge),
    labelMedium: styled(texts.labelMedium, 0),
    labelSmall: styled(texts.labelSmall, 0),
  );
}

/// Makes upstream's theme look like an iPhone's (seam S9). The platform stays
/// what it is, because upstream asks the theme for it to know what the phone
/// can do.
ThemeData physiqueThemeData(ThemeData theme) {
  final isDark = theme.brightness == Brightness.dark;
  final scheme = theme.colorScheme;
  const dialog = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(30)),
  );
  return theme.copyWith(
    splashFactory: NoSplash.splashFactory,
    appBarTheme: theme.appBarTheme.copyWith(
      centerTitle: true,
      titleTextStyle: theme.textTheme.titleMedium?.copyWith(fontSize: 17),
    ),
    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (_) =>
          const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
    ),
    // The full-sized white thumb of iPhones, on a track that stands out from
    // the card also when it is off (WCAG 1.4.11).
    switchTheme: SwitchThemeData(
      thumbIcon: const WidgetStatePropertyAll(Icon(null)),
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith((states) {
        final color = states.contains(WidgetState.selected)
            ? const Color(0xFF2AA34A)
            : isDark
            ? const Color(0xFF6A6D76)
            : const Color(0xFF8C8F98);
        return states.contains(WidgetState.disabled)
            ? color.withValues(alpha: 0.4)
            : color;
      }),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    // What is chosen stands out as the chosen day and set do.
    chipTheme: theme.chipTheme.copyWith(
      color: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) &&
                !states.contains(WidgetState.disabled)
            ? scheme.onSurface
            : theme.chipTheme.backgroundColor,
      ),
      labelStyle: theme.textTheme.labelLarge?.copyWith(
        color: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? scheme.onSurface.withValues(alpha: 0.38)
              : states.contains(WidgetState.selected)
              ? scheme.surface
              : scheme.onSurface,
        ),
      ),
      checkmarkColor: scheme.surface,
    ),
    checkboxTheme: theme.checkboxTheme.copyWith(shape: const CircleBorder()),
    dialogTheme: theme.dialogTheme.copyWith(shape: dialog),
    bottomSheetTheme: theme.bottomSheetTheme.copyWith(
      showDragHandle: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
      ),
    ),
    cupertinoOverrideTheme: CupertinoThemeData(
      brightness: theme.brightness,
      primaryColor: scheme.primary,
    ),
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values)
          platform: const CupertinoPageTransitionsBuilder(),
      },
    ),
  );
}

/// The page's colour behind every page (seam S9). Upstream's pages for a food,
/// a recipe and an activity do not reach under the phone's own bars, which
/// were black there, on light pages as well.
class PhysiquePageGround extends StatelessWidget {
  final Widget child;

  const PhysiquePageGround({super.key, required this.child});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).scaffoldBackgroundColor,
    child: child,
  );
}

/// Pages that give at their ends, as on an iPhone (seam S9).
class PhysiqueScrollBehavior extends MaterialScrollBehavior {
  const PhysiqueScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}

/// The look of glass: light from above on a rounded edge.
BoxDecoration glass(BuildContext context, {BoxShape shape = .rectangle}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return BoxDecoration(
    shape: shape,
    borderRadius: shape == .circle ? null : BorderRadius.circular(40),
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: isDark
          ? const [Color(0xFF2A2C31), Color(0xFF191A1E)]
          : const [Color(0xFFFFFFFF), Color(0xFFFAFAFC)],
    ),
    border: Border.all(
      color: isDark ? const Color(0x2EFFFFFF) : const Color(0x0F000000),
      width: 0.8,
    ),
    boxShadow: [
      BoxShadow(
        color: isDark ? const Color(0x66000000) : const Color(0x1F1A2030),
        blurRadius: 24,
        offset: const Offset(0, 8),
      ),
    ],
  );
}
