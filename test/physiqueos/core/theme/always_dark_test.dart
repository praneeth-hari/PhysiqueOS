// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/app_theme_entity.dart';
import 'package:opennutritracker/core/domain/entity/profile_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_profiles_usecase.dart';
import 'package:opennutritracker/core/presentation/splash_screen.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/utils/energy_unit_provider.dart';
import 'package:opennutritracker/core/utils/locale_provider.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/theme_mode_provider.dart';
import 'package:opennutritracker/main.dart';
import 'package:provider/provider.dart';

class _NoProfiles extends Fake implements GetProfilesUsecase {
  @override
  ProfileEntity? getActiveProfile() => null;
}

/// Seam S9: there is no light look, also for who chose it before.
void main() {
  for (final chosen in AppThemeEntity.values) {
    testWidgets('dark on a light phone with ${chosen.name} saved', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      locator.registerSingleton<GetProfilesUsecase>(_NoProfiles());
      addTearDown(locator.reset);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => ThemeModeProvider(appTheme: chosen),
            ),
            ChangeNotifierProvider(create: (_) => LocaleProvider()),
            ChangeNotifierProvider(
              create: (_) => EnergyUnitProvider(usesKilojoules: false),
            ),
          ],
          child: const OpenNutriTrackerApp(userInitialized: true),
        ),
      );
      await tester.pump();
      final theme = Theme.of(tester.element(find.byType(SplashScreen)));
      expect(theme.brightness, Brightness.dark);
      expect(theme.scaffoldBackgroundColor, AppPalette.dark.canvas);
      // Its timers end with it.
      await tester.pumpWidget(const SizedBox());
    });
  }
}
