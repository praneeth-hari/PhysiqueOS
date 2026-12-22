// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:opennutritracker/core/domain/entity/app_theme_entity.dart';
import 'package:opennutritracker/core/utils/ai_credential_storage.dart';
import 'package:opennutritracker/core/utils/app_const.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/features/add_meal/domain/usecase/probe_ai_endpoint_usecase.dart';
import 'package:opennutritracker/features/add_meal/domain/usecase/run_ai_endpoint_probe_usecase.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/calendar_day_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/diary_bloc.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:opennutritracker/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:opennutritracker/features/settings/settings_screen.dart';
import 'package:opennutritracker/features/trends/presentation/bloc/trends_bloc.dart';
import 'package:opennutritracker/generated/l10n.dart';

import '../../../helpers/test_l10n.dart';

/// Seam B5: Settings > About > Report Error opens the fork's issue tracker,
/// not a `mailto:` link to upstream's maintainer.
///
/// Mocks url_launcher's method channel, as the onboarding test does, so the
/// real `tryLaunchExternalUrl` and `openUrlOrShowError` run.
const _channel = MethodChannel('plugins.flutter.io/url_launcher');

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
  final launched = <String>[];
  var launchResult = true;

  setUp(() {
    launched.clear();
    launchResult = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
          switch (call.method) {
            case 'canLaunch':
              return launchResult;
            case 'launch':
              launched.add(
                (call.arguments as Map<Object?, Object?>)['url'] as String,
              );
              return launchResult;
          }
          return null;
        });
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
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
    await locator.reset();
  });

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

  Future<void> confirmReportError(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    final row = find.text(l10nEn.settingsReportErrorLabel);
    await tester.scrollUntilVisible(row, 300);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();

    expect(find.text(l10nEn.reportErrorDialogText), findsOneWidget);
    await tester.tap(find.text(l10nEn.dialogOKLabel));
    await tester.pumpAndSettle();
  }

  testWidgets('Report Error opens the issue tracker, not a mailto link', (
    tester,
  ) async {
    await confirmReportError(tester);

    expect(launched, [AppConst.newIssueUrl]);
    expect(launched.single, startsWith('https://github.com/praneeth-hari/'));
    expect(launched.any((u) => u.startsWith('mailto:')), isFalse);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('when nothing can open the link it says so in a snackbar', (
    tester,
  ) async {
    launchResult = false;
    await confirmReportError(tester);

    expect(launched, [AppConst.newIssueUrl]);
    expect(find.text(l10nEn.errorOpeningBrowser), findsOneWidget);
  });

  testWidgets('cancelling the dialog opens nothing', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    final row = find.text(l10nEn.settingsReportErrorLabel);
    await tester.scrollUntilVisible(row, 300);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10nEn.dialogCancelLabel));
    await tester.pumpAndSettle();

    expect(launched, isEmpty);
  });
}
