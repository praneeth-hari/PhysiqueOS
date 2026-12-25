// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/data/data_source/user_data_source.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/domain/usecase/add_config_usecase.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/features/onboarding/presentation/onboarding_intro_page_body.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/domain/cloud_backup.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/domain/cloud_failure.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/presentation/cloud_backup_screen.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../helpers/hive_test_setup.dart';
import '../../fake_path_provider.dart';
import '../../physique_app.dart';
import '../targets/goal_harness.dart';
import 'cloud_harness.dart';

void main() {
  setUpAll(() {
    registerHiveAdaptersOnce();
    PackageInfo.setMockInitialValues(
      appName: 'PhysiqueOS',
      packageName: 'com.praneethhari.physiqueos',
      version: '2.7.0',
      buildNumber: '69',
      buildSignature: '',
    );
  });

  late FakeDrive drive;
  late CloudPhone phone;

  Finder id(String id) => find.bySemanticsIdentifier(id);

  /// A backup zips in an isolate, so it takes longer than storage alone.
  Future<void> settle(WidgetTester tester) async {
    await settleOnce(tester);
    while (phone.cloud.isBusy) {
      await settleOnce(tester);
    }
    await settleOnce(tester);
  }

  Future<void> tap(WidgetTester tester, String name) async {
    // A message at the bottom would be in the way.
    if (find.byType(SnackBar).evaluate().isNotEmpty) {
      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.ensureVisible(id(name));
    await tester.pump();
    await tester.tap(id(name));
    await settle(tester);
  }

  /// [before] is saved from another installation first.
  Future<void> prepare(WidgetTester tester, {bool before = false}) async {
    await tester.runAsync(() async {
      await useTemporaryAppFolder();
      drive = FakeDrive();
      if (before) {
        final old = CloudPhone(
          await GoalHarness.create(physiqueOS: true),
          drive,
        );
        await old.cloud.signIn();
        await old.cloud.backUp();
        await old.app.dispose();
      }
      phone = CloudPhone(await GoalHarness.create(physiqueOS: true), drive);
    });
    addTearDown(() => tester.runAsync(phone.app.dispose));
  }

  Future<void> show(WidgetTester tester, {double textScale = 1}) async {
    await tester.pumpWidget(
      physiqueApp(CloudBackupScreen(phone.cloud), textScale: textScale),
    );
    await settle(tester);
  }

  testWidgets('signs in, saves, restores and signs out', (tester) async {
    await prepare(tester);
    await show(tester);
    expect(find.text('Keep your data safe'), findsOneWidget);
    expect(find.text('Progress photos are never uploaded.'), findsOne);
    expect(id('cloud-back-up'), findsNothing);

    await tap(tester, 'cloud-sign-in');
    expect(find.text('Your data is saved'), findsOneWidget);
    expect(find.textContaining('me@example.com'), findsOneWidget);
    expect(drive.backups, hasLength(1));

    await tap(tester, 'cloud-back-up');
    expect(drive.uploads, 2);
    expect(find.text('Backup saved.'), findsOneWidget);

    await tap(tester, 'cloud-restore');
    expect(find.text('From this phone'), findsOneWidget);
    await tap(tester, 'cloud-backup-1');
    expect(phone.restored, 0);
    await tap(tester, 'cloud-ok');
    expect(phone.restored, 1);
    expect(find.text('Your data is back.'), findsOneWidget);

    await tap(tester, 'cloud-meal-pictures');
    expect(phone.cloud.withMealPictures, isTrue);

    await tap(tester, 'cloud-sign-out');
    await tap(tester, 'cloud-ok');
    expect(phone.cloud.isSignedIn, isFalse);
    expect(id('cloud-sign-in'), findsOneWidget);
    expect(drive.backups, hasLength(1));
  });

  testWidgets('offers the data of an earlier installation first', (
    tester,
  ) async {
    await prepare(tester, before: true);
    await show(tester);
    await tap(tester, 'cloud-sign-in');
    expect(find.text('We found your backup'), findsOneWidget);
    // Nothing is saved before the user has chosen.
    expect(drive.backups, hasLength(1));
    await tap(tester, 'cloud-backup-1');
    expect(phone.restored, 1);
    expect(drive.backups, hasLength(2));
    expect(find.text('Your data is saved'), findsOneWidget);
  });

  testWidgets('says why it did not work', (tester) async {
    await prepare(tester);
    await show(tester);
    phone.access.failure = const CloudFailure(CloudProblem.notSetUp);
    await tap(tester, 'cloud-sign-in');
    expect(find.textContaining('Google does not know this app'), findsOne);
    expect(phone.cloud.isSignedIn, isFalse);

    phone.access.failure = const CloudFailure(CloudProblem.cancelled);
    await tap(tester, 'cloud-sign-in');
    expect(find.textContaining('was not finished'), findsOneWidget);

    phone.access.failure = null;
    await tap(tester, 'cloud-sign-in');
    drive.valid.clear();
    await tap(tester, 'cloud-back-up');
    expect(find.text('The last backup did not work'), findsOneWidget);
    // The way out is right there.
    drive.valid.add('token-3');
    phone.access.next = 'token-3';
    await tap(tester, 'cloud-sign-in');
    expect(find.text('Your data is saved'), findsOneWidget);
  });

  testWidgets('the row on You tells how things stand', (tester) async {
    await prepare(tester);
    await tester.pumpWidget(
      physiqueApp(Scaffold(body: CloudBackupTile(phone.cloud))),
    );
    expect(find.text('Off. Sign in to keep your data safe'), findsOneWidget);
    await tester.runAsync(phone.cloud.signIn);
    await tester.pump();
    expect(find.text('Not saved yet'), findsOneWidget);
    await tester.runAsync(phone.cloud.backUp);
    await tester.pump();
    expect(find.textContaining('Last backup: '), findsOneWidget);
    await tap(tester, 'you-cloud');
    expect(find.byType(CloudBackupScreen), findsOneWidget);
  });

  testWidgets('fits a narrow phone with large text', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await prepare(tester, before: true);
    await show(tester, textScale: 2);
    expect(tester.takeException(), isNull);
    await tap(tester, 'cloud-sign-in');
    expect(tester.takeException(), isNull);
    await tap(tester, 'cloud-backup-1');
    await tester.scrollUntilVisible(id('cloud-sign-out'), 200);
    expect(tester.takeException(), isNull);
  });

  group('on the first page of the setup', () {
    Future<void> showSetup(WidgetTester tester, {bool registers = true}) async {
      if (registers) {
        locator
          ..registerSingleton<CloudBackup>(phone.cloud)
          ..registerSingleton<UserDataSource>(phone.users)
          ..registerSingleton<AddConfigUsecase>(phone.app.addConfig);
      }
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: S.supportedLocales,
          routes: {
            NavigationOptions.mainRoute: (_) => const Text('The app itself'),
          },
          home: Scaffold(
            body: OnboardingIntroPageBody(setPageContent: (_, _) {}),
          ),
        ),
      );
      await settle(tester);
    }

    testWidgets('brings everything back and skips the questions', (
      tester,
    ) async {
      await prepare(tester, before: true);
      await tester.runAsync(phone.app.db.userBox.clear);
      await showSetup(tester);

      // Not before the privacy policy.
      await tap(tester, 'onboarding-restore');
      expect(phone.access.asked, 0);
      expect(find.text('Accept the privacy policy to continue'), findsOne);

      await tap(tester, 'onboarding-checkbox-privacy');
      await tap(tester, 'onboarding-restore');
      await tap(tester, 'cloud-backup-1');
      expect(find.text('The app itself'), findsOneWidget);
      await tester.runAsync(() async {
        expect(await phone.users.hasUserData(), isTrue);
        final config = await ConfigRepository(
          phone.app.configDataSource,
        ).getConfig();
        expect(config.hasAcceptedPolicy, isTrue);
      });
    });

    testWidgets('says when there is no backup', (tester) async {
      await prepare(tester);
      await showSetup(tester);
      await tap(tester, 'onboarding-checkbox-privacy');
      await tap(tester, 'onboarding-restore');
      expect(find.textContaining('There is no backup'), findsOneWidget);
      expect(find.byType(OnboardingIntroPageBody), findsOneWidget);
    });

    testWidgets('is not there without Google sign-in', (tester) async {
      await prepare(tester);
      await showSetup(tester, registers: false);
      expect(id('onboarding-restore'), findsNothing);
      expect(id('onboarding-try-demo'), findsOneWidget);
    });
  });
}

/// Real time for storage, then a frame. Not `pumpAndSettle`: a spinner turns
/// for as long as the work takes.
Future<void> settleOnce(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
    await tester.pump(const Duration(milliseconds: 200));
  }
}
