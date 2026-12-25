// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:opennutritracker/core/domain/entity/app_theme_entity.dart';
import 'package:opennutritracker/core/presentation/widgets/app_banner_version.dart';
import 'package:opennutritracker/core/utils/ai_credential_storage.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/core/utils/theme_mode_provider.dart';
import 'package:opennutritracker/features/add_meal/domain/usecase/probe_ai_endpoint_usecase.dart';
import 'package:opennutritracker/features/add_meal/domain/usecase/run_ai_endpoint_probe_usecase.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/calendar_day_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/diary_bloc.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/features/onboarding/presentation/widgets/onboarding_other_options_page_body.dart';
import 'package:opennutritracker/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:opennutritracker/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:opennutritracker/features/settings/presentation/widgets/settings_rows.dart';
import 'package:opennutritracker/features/settings/settings_screen.dart';
import 'package:opennutritracker/features/trends/presentation/bloc/trends_bloc.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/brand/physiqueos_logo.dart';
import 'package:opennutritracker/physiqueos/features/settings/physiqueos_settings_rows.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

import '../../../helpers/test_l10n.dart';

/// Seam S4 (M1): Settings hides upstream's Support row once PhysiqueOS is
/// registered, and keeps every other About row. Seams B4 and B6: the About
/// card's banner and dialog carry the PhysiqueOS name and logo.

class _FakeSettingsBloc extends Fake implements SettingsBloc {
  @override
  SettingsState get state =>
      const SettingsLoadedState('1.0.0', false, AppThemeEntity.system, false);

  @override
  Stream<SettingsState> get stream => const Stream<SettingsState>.empty();

  @override
  void add(SettingsEvent event) {}
}

class _FakeProfileBloc extends Fake implements ProfileBloc {}

class _FakeHomeBloc extends Fake implements HomeBloc {
  @override
  void add(HomeEvent event) {}
}

class _FakeDiaryBloc extends Fake implements DiaryBloc {
  @override
  void add(DiaryEvent event) {}
}

class _FakeCalendarDayBloc extends Fake implements CalendarDayBloc {
  @override
  void add(CalendarDayEvent event) {}
}

class _FakeTrendsBloc extends Fake implements TrendsBloc {
  @override
  void add(TrendsEvent event) {}
}

/// Nothing is configured: the AI row reads this on load and finds no key.
class _EmptyStorage implements FlutterSecureStorage {
  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProber extends Fake implements AiEndpointProber {}

void main() {
  group('PhysiqueOSSettingsRows.showsSupport', () {
    test('is false once PhysiqueOS registers its rows', () {
      final getIt = GetIt.asNewInstance()
        ..registerSingleton<PhysiqueOSSettingsRows>(
          const PhysiqueOSSettingsRows(),
        );
      expect(PhysiqueOSSettingsRows.showsSupport(getIt), isFalse);
    });

    test('is true without them, as upstream', () {
      expect(
        PhysiqueOSSettingsRows.showsSupport(GetIt.asNewInstance()),
        isTrue,
      );
    });
  });

  group('Settings with PhysiqueOS registered', () {
    setUpAll(() {
      PackageInfo.setMockInitialValues(
        appName: 'PhysiqueOS',
        packageName: 'com.praneethhari.physiqueos',
        version: '2.7.0',
        buildNumber: '69',
        buildSignature: '',
      );
    });

    setUp(() {
      final getIt = GetIt.instance;
      getIt.registerSingleton<SettingsBloc>(_FakeSettingsBloc());
      getIt.registerSingleton<ProfileBloc>(_FakeProfileBloc());
      getIt.registerSingleton<HomeBloc>(_FakeHomeBloc());
      getIt.registerSingleton<DiaryBloc>(_FakeDiaryBloc());
      getIt.registerSingleton<CalendarDayBloc>(_FakeCalendarDayBloc());
      getIt.registerSingleton<TrendsBloc>(_FakeTrendsBloc());
      final credentials = AiCredentialStorage(_EmptyStorage());
      getIt.registerSingleton<AiCredentialStorage>(credentials);
      getIt.registerSingleton<AiEndpointProbeRunner>(
        AiEndpointProbeRunner(credentials, _FakeProber()),
      );
      getIt.registerSingleton<PhysiqueOSSettingsRows>(
        const PhysiqueOSSettingsRows(),
      );
    });

    tearDown(() async => locator.reset());

    Widget app() => MaterialApp(
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: S.supportedLocales,
      initialRoute: NavigationOptions.settingsRoute,
      onGenerateRoute: (settings) => MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SettingsScreen(),
      ),
    );

    // The About header and the About row can share their text.
    final aboutRow = find.widgetWithText(ListTile, l10nEn.settingAboutLabel);

    Future<void> pumpToAbout(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(aboutRow, 300);
      await tester.pumpAndSettle();
    }

    testWidgets('hides the Support row and keeps the other About rows', (
      tester,
    ) async {
      await pumpToAbout(tester);

      expect(find.text(l10nEn.settingsSupportLabel), findsNothing);
      expect(find.text(l10nEn.settingsSupportSubtitle), findsNothing);
      expect(find.bySemanticsIdentifier('settings-support'), findsNothing);

      final group = find.ancestor(
        of: aboutRow,
        matching: find.byType(SettingsGroup),
      );
      for (final row in [
        l10nEn.settingsPrivacySettings,
        l10nEn.settingsDisclaimerLabel,
        l10nEn.settingsSourcesLabel,
        l10nEn.settingsReportErrorLabel,
        l10nEn.settingAboutLabel,
      ]) {
        expect(
          find.descendant(
            of: group,
            matching: find.widgetWithText(ListTile, row),
          ),
          findsOneWidget,
          reason: row,
        );
      }
    });

    testWidgets('has no choice between light and dark', (tester) async {
      tester.view.physicalSize = const Size(1080, 12000);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsIdentifier('settings-accent-colour'),
        findsOneWidget,
      );
      expect(find.text(l10nEn.settingsThemeLabel), findsNothing);

      locator
        ..unregister<PhysiqueOSSettingsRows>()
        ..registerSingleton<PhysiqueOSSettingsRows>(
          const PhysiqueOSSettingsRows(showTheme: true),
        );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.text(l10nEn.settingsThemeLabel), findsOneWidget);
    });

    testWidgets('has no database switches, which only a backend would obey', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 12000);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final row = find.bySemanticsIdentifier('settings-food-sources');
      expect(
        find.bySemanticsIdentifier('settings-health-sync'),
        findsOneWidget,
      );
      expect(row, findsNothing);

      locator
        ..unregister<PhysiqueOSSettingsRows>()
        ..registerSingleton<PhysiqueOSSettingsRows>(
          const PhysiqueOSSettingsRows(showFoodSources: true),
        );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(row, findsOneWidget);
    });

    testWidgets('onboarding has none either', (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider<ThemeModeProvider>(
          create: (_) => ThemeModeProvider(appTheme: AppThemeEntity.system),
          child: MaterialApp(
            localizationsDelegates: const [S.delegate],
            supportedLocales: S.supportedLocales,
            home: Scaffold(
              body: OnboardingOtherOptionsPageBody(
                setPageContent: (_, _, _, _, _) {},
                initialTheme: AppThemeEntity.system,
                initialFoodSourceToggles: const {},
                initialDailyReminderEnabled: false,
                initialUseMaterialYou: true,
                initialAccentColor: null,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsIdentifier('onboarding-daily-reminder'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier('onboarding-food-sources'),
        findsNothing,
      );
      // Nor a choice between light and dark: the app is always dark.
      expect(find.byType(SegmentedButton<AppThemeEntity>), findsNothing);
      expect(find.text(l10nEn.settingsAccentColourTitle), findsOneWidget);
    });

    testWidgets('the version banner shows the PhysiqueOS logo and name', (
      tester,
    ) async {
      await pumpToAbout(tester);
      final banner = find.byType(AppBannerVersion);
      await tester.scrollUntilVisible(banner, 300);
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: banner, matching: find.byType(PhysiqueOSLogo)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: banner, matching: find.text('PhysiqueOS')),
        findsOneWidget,
      );
      for (final credit in ['Developed by Hari Praneeth', 'OpenNutriTracker']) {
        expect(
          find.descendant(of: banner, matching: find.textContaining(credit)),
          findsOneWidget,
        );
      }
    });

    testWidgets('the About dialog is named PhysiqueOS, with its logo', (
      tester,
    ) async {
      await pumpToAbout(tester);
      await tester.tap(aboutRow);
      await tester.pumpAndSettle();

      final dialog = find.byType(AboutDialog);
      expect(dialog, findsOneWidget);
      expect(
        find.descendant(of: dialog, matching: find.text('PhysiqueOS')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dialog, matching: find.byType(PhysiqueOSLogo)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: dialog,
          matching: find.text('Developed by Hari Praneeth'),
        ),
        findsOneWidget,
      );
      // The app it is based on is credited, once.
      expect(
        find.descendant(
          of: find.bySemanticsIdentifier('about-upstream'),
          matching: find.textContaining('OpenNutriTracker'),
        ),
        findsOneWidget,
      );
      // The exercise library's licence asks for this one.
      expect(
        find.descendant(
          of: find.bySemanticsIdentifier('about-exercises'),
          matching: find.text('Exercise data by RepDB (repdb.co)'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: dialog,
          matching: find.textContaining('OpenNutriTracker'),
        ),
        findsOneWidget,
      );
    });
  });
}
