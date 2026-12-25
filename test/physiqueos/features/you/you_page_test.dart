// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/data/data_source/user_data_source.dart';
import 'package:opennutritracker/core/data/repository/user_repository.dart';
import 'package:opennutritracker/core/domain/entity/profile_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_kcal_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_profiles_usecase.dart';
import 'package:opennutritracker/core/utils/ai_credential_storage.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/add_meal/domain/usecase/probe_ai_endpoint_usecase.dart';
import 'package:opennutritracker/features/add_meal/domain/usecase/run_ai_endpoint_probe_usecase.dart';
import 'package:opennutritracker/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:opennutritracker/features/profile/presentation/widgets/bmi_overview.dart';
import 'package:opennutritracker/features/profile/profile_page.dart';
import 'package:opennutritracker/features/settings/settings_screen.dart';
import 'package:opennutritracker/physiqueos/core/sound/app_sounds.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/data/meal_template_repository.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/music_player.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/presentation/plan_import_screen.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/targets_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_plan.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/plan_week_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/week_screen.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../helpers/hive_test_setup.dart';
import '../../../helpers/test_l10n.dart';
import '../../physique_app.dart';
import '../music/music_test.dart' show FakePhoneMusic;
import '../steps/steps_test.dart' show StepHarness;
import '../targets/goal_harness.dart';

class _Profiles extends Fake implements GetProfilesUsecase {
  @override
  ProfileEntity? getActiveProfile() => ProfileEntity(
    id: 'a',
    name: 'Hari Praneeth',
    createdAt: DateTime(2026),
    boxSuffix: '',
  );
}

class _NoKeys implements FlutterSecureStorage {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<String?>.value();
}

class _Prober extends Fake implements AiEndpointProber {}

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

  late GoalHarness h;
  late StepHarness steps;
  late WorkoutRepository workouts;

  Future<void> show(
    WidgetTester tester, {
    double textScale = 1,
    Future<void> Function()? prepare,
  }) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('physiqueos/sounds'),
          (_) async => null,
        );
    await tester.runAsync(() async {
      h = await GoalHarness.create(physiqueOS: true);
      h.registerForScreens();
      workouts = WorkoutRepository(h.store);
      steps = StepHarness();
      final keys = AiCredentialStorage(_NoKeys());
      locator
        ..registerSingleton(workouts)
        ..registerSingleton(MealTemplateRepository(h.store))
        ..registerSingleton<HiveDBProvider>(h.db)
        ..registerSingleton<PhysiqueStore>(h.store)
        ..registerSingleton<ProfileBloc>(h.profileBloc)
        ..registerSingleton<GetKcalGoalUsecase>(h.getKcalGoal)
        ..registerSingleton<GetProfilesUsecase>(_Profiles())
        ..registerSingleton(AppSounds(h.store))
        ..registerSingleton(MusicPlayer(FakePhoneMusic(), h.store))
        ..registerSingleton(steps.steps)
        ..registerSingleton(steps.service)
        ..registerSingleton(keys)
        ..registerSingleton(AiEndpointProbeRunner(keys, _Prober()));
      final user = await h.getUser.getUserData();
      user.targetWeightKg = 75;
      await UserRepository(UserDataSource(h.db)).updateUserData(user);
      await prepare?.call();
    });
    addTearDown(() => tester.runAsync(h.dispose));
    await tester.pumpWidget(
      physiqueApp(const Scaffold(body: ProfilePage()), textScale: textScale),
    );
    await settleStorage(tester);
  }

  Finder id(String id) => find.bySemanticsIdentifier(id);

  Future<void> openRow(WidgetTester tester, String row) async {
    await tester.scrollUntilVisible(
      id(row),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tapId(row);
    await settleStorage(tester);
  }

  testWidgets(
    'shows the user, their goal and their plans',
    (tester) async {
      await show(tester);
      expect(find.text('Hari Praneeth'), findsOneWidget);
      expect(find.text('80 kg, goal 75 kg'), findsOneWidget);
      expect(find.textContaining(RegExp(r'^\d,\d{3} kcal$')), findsOneWidget);
      expect(find.text('Not set'), findsOneWidget);
      expect(find.text('Added'), findsNothing);

      await openRow(tester, 'you-goal');
      expect(find.byType(TargetsScreen), findsOneWidget);
      await tester.pageBack();
      await settleStorage(tester);
      await openRow(tester, 'you-workout-plan');
      expect(find.byType(PlanWeekScreen), findsOneWidget);
      await tester.pageBack();
      await settleStorage(tester);
      await openRow(tester, 'you-plan-pdf');
      expect(find.byType(PlanImportScreen), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'counts the training days of a plan and opens its week',
    (tester) async {
      await show(
        tester,
        prepare: () async {
          final routine = (await workouts.getRoutines()).firstOrNull;
          await workouts.savePlan(
            TrainingPlan(
              weekdays: const {1, 3, 5},
              routineIds: [routine?.id ?? 'a'],
              since: DateTime(2026, 10, 12),
            ),
            monday: DateTime(2026, 10, 12),
          );
        },
      );
      expect(find.text('3 days'), findsOneWidget);
      await openRow(tester, 'you-workout-plan');
      expect(find.byType(WeekScreen), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'the profile row opens every fact of upstream\'s page',
    (tester) async {
      await show(tester);
      await openRow(tester, 'you-profile');
      expect(find.byType(BMIOverview), findsOneWidget);
      for (final row in [
        'profile-switcher',
        'profile-activity',
        'profile-goal',
        'profile-weight',
        'profile-target-weight',
        'profile-water-goal',
        'profile-height',
      ]) {
        await tester.scrollUntilVisible(
          id(row),
          200,
          scrollable: find
              .descendant(
                of: find.byType(ListView).last,
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(id(row), findsOneWidget, reason: row);
      }
      expect(find.byType(SettingsScreen), findsNothing);

      // The name is one tap away.
      await tester.tapId('you-edit-profile');
      expect(find.widgetWithText(TextField, 'Hari Praneeth'), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'has no fasting timer (seam S19)',
    (tester) async {
      await show(tester);
      // Rows are built as they come near the screen: look on the way down.
      Future<void> expectNoneDownTo(String last) async {
        final page = find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first;
        for (var i = 0; i < 40 && !tester.any(id(last)); i++) {
          expect(find.text(l10nEn.profileFastingEntry), findsNothing);
          await tester.drag(page, const Offset(0, -100));
          await tester.pumpAndSettle();
        }
        expect(id(last), findsOneWidget);
        expect(find.text(l10nEn.profileFastingEntry), findsNothing);
      }

      await openRow(tester, 'you-profile');
      await expectNoneDownTo('profile-height');
      await tester.pageBack();
      await settleStorage(tester);
      await expectNoneDownTo('you-settings');
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'its switches do what they say',
    (tester) async {
      await show(tester);
      await openRow(tester, 'you-steps');
      expect(await tester.runAsync(steps.steps.countsWithPhone), isTrue);
      await openRow(tester, 'you-steps');
      expect(await tester.runAsync(steps.steps.countsWithPhone), isFalse);

      await openRow(tester, 'you-sounds');
      expect(locator<AppSounds>().enabled.value, isFalse);

      await openRow(tester, 'you-music');
      expect(locator<MusicPlayer>().showsInWorkout.value, isFalse);
      final next = MusicPlayer(FakePhoneMusic(), h.store);
      await tester.runAsync(next.loadSetting);
      expect(next.showsInWorkout.value, isFalse);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'says why steps cannot be counted',
    (tester) async {
      await show(tester);
      steps.phone
        ..allowed = false
        ..allowsWhenAsked = false;
      await openRow(tester, 'you-steps');
      expect(find.textContaining('Android did not allow it'), findsOneWidget);
      expect(await tester.runAsync(steps.steps.countsWithPhone), isFalse);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'opens only the settings a row names',
    (tester) async {
      await show(tester);
      await openRow(tester, 'you-units');
      expect(id('settings-energy-unit'), findsOneWidget);
      expect(find.text('Export / Import App Data'), findsNothing);
      await tester.pageBack();
      await settleStorage(tester);
      await openRow(tester, 'you-backup');
      expect(find.text('Export / Import App Data'), findsOneWidget);
      expect(find.text('Privacy Settings'), findsOneWidget);
      expect(id('settings-energy-unit'), findsNothing);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'hides what only Android has elsewhere',
    (tester) async {
      await show(tester);
      expect(id('you-sounds'), findsNothing);
      expect(id('you-music'), findsNothing);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'fits a narrow phone with large text',
    (tester) async {
      tester.view
        ..physicalSize = const Size(320, 640)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await show(tester, textScale: 2);
      await tester.scrollUntilVisible(
        id('you-settings'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );
}
