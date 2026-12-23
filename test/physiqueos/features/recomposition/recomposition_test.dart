// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/profile_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_gender_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_pal_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_weight_goal_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_profiles_usecase.dart';
import 'package:opennutritracker/core/utils/calc/calorie_goal_calc.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/onboarding/domain/entity/user_goal_selection_entity.dart';
import 'package:opennutritracker/features/onboarding/presentation/widgets/onboarding_goal_page_body.dart';
import 'package:opennutritracker/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:opennutritracker/features/profile/profile_page.dart';
import 'package:opennutritracker/physiqueos/features/recomposition/recomposition.dart';
import 'package:opennutritracker/physiqueos/features/recomposition/recomposition_screen.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

import '../../../helpers/hive_test_setup.dart';
import '../../../helpers/test_l10n.dart';
import '../../physique_app.dart';
import '../targets/goal_harness.dart';

final _l10n = physiqueStringsFor(const Locale('en'));

UserEntity _user({
  double weightKg = 80,
  UserWeightGoalEntity goal = UserWeightGoalEntity.loseWeight,
}) => UserEntity(
  birthday: DateTime(2001, 1, 1),
  heightCM: 180,
  weightKG: weightKg,
  gender: UserGenderEntity.male,
  goal: goal,
  pal: UserPALEntity.active,
  weeklyWeightGoalKg: -0.5,
);

const _own = TargetProfile(
  standard: DayTargets(kcal: FixedKcal(2500), macros: PercentMacros()),
);

class _OneProfile extends Fake implements GetProfilesUsecase {
  final _profile = ProfileEntity(
    id: 'p1',
    name: 'Me',
    createdAt: DateTime(2026),
    boxSuffix: '',
  );

  @override
  List<ProfileEntity> getProfiles() => [_profile];

  @override
  String get activeProfileId => 'p1';

  @override
  ProfileEntity? getActiveProfile() => _profile;
}

void main() {
  late GoalHarness h;
  late Recomposition recomposition;

  setUpAll(registerHiveAdaptersOnce);

  Future<void> start() async {
    h = await GoalHarness.create(physiqueOS: true);
    await h.targets.recordCutOverDay();
    recomposition = Recomposition(h.store, h.targets);
    locator.registerSingleton<Recomposition>(recomposition);
  }

  test('protein follows the weight, up to a body mass index of 30', () {
    BodyWeightMacros macros(double kg) =>
        Recomposition.targetsFor(_user(weightKg: kg)).macros
            as BodyWeightMacros;
    expect(macros(80).proteinPerKg, 1.8);
    // 30 × 1.8² is 97.2 kg: 1.8 g for each of them.
    expect(macros(130).proteinPerKg, 1.3);
    expect(macros(80).fat, const FatPercent(0.25));
  });

  test('the preview is maintenance, whatever the goal was before', () {
    final user = _user();
    final day = Recomposition.previewFor(user);
    expect(day.kcal, CalorieGoalCalc.getTdee(user));
    expect(day.protein, 144);
    expect(day.macroKcal, closeTo(day.kcal, 1e-6));
  });

  group('the choice', () {
    setUp(() async {
      await start();
      addTearDown(h.dispose);
    });

    test('brings targets, and takes them back', () async {
      await recomposition.choose(_user());
      expect(recomposition.isChosen.value, isTrue);
      expect(
        (await h.targets.getProfile())!.standard,
        Recomposition.targetsFor(_user()),
      );
      expect(await recomposition.hasOwnTargets(), isFalse);

      await recomposition.leave();
      expect(recomposition.isChosen.value, isFalse);
      expect(await h.targets.getProfile(), isNull);
    });

    test('leaves the user\'s own targets alone', () async {
      await h.targets.saveProfile(_own);
      expect(await recomposition.hasOwnTargets(), isTrue);
      await recomposition.choose(_user());
      expect((await h.targets.getProfile())!.standard, _own.standard);
      await recomposition.leave();
      expect((await h.targets.getProfile())!.standard, _own.standard);
    });

    test('keeps targets changed after it, and the weekly plan', () async {
      await h.targets.saveProfile(
        const TargetProfile(schedule: {1: TargetDayType.training}),
      );
      await recomposition.choose(_user());
      expect((await h.targets.getProfile())!.schedule, hasLength(1));
      await recomposition.leave();
      final after = (await h.targets.getProfile())!;
      expect(after.followsUpstream, isTrue);
      expect(after.schedule, hasLength(1));

      await recomposition.choose(_user());
      await h.targets.saveProfile(_own);
      await recomposition.leave();
      expect((await h.targets.getProfile())!.standard, _own.standard);
    });

    test('chosen again, it follows the new weight', () async {
      await recomposition.choose(_user());
      await recomposition.choose(_user(weightKg: 130));
      expect(
        (await h.targets.getProfile())!.standard,
        Recomposition.targetsFor(_user(weightKg: 130)),
      );
    });

    test('belongs to one profile, and is read after a restart', () async {
      await recomposition.choose(_user());
      await h.db.switchProfile('p2', 'p2');
      await recomposition.load();
      expect(recomposition.isChosen.value, isFalse);
      await h.db.switchProfile('', '');
      final next = Recomposition(h.store, h.targets);
      await next.load();
      expect(next.isChosen.value, isTrue);
    });

    test('made in onboarding counts once its last page is done', () async {
      recomposition.pickedInOnboarding.value = true;
      expect(recomposition.onboardingPreview(_user())!.protein, 144);
      expect(recomposition.isChosen.value, isFalse);
      await recomposition.finishOnboarding(_user());
      expect(recomposition.isChosen.value, isTrue);
      // Onboarding again, with another goal.
      expect(recomposition.onboardingPreview(_user()), isNull);
      await recomposition.finishOnboarding(_user());
      expect(recomposition.isChosen.value, isFalse);
      expect(await h.targets.getProfile(), isNull);
    });
  });

  group('on the profile', () {
    Future<void> show(
      WidgetTester tester, {
      Size size = const Size(420, 2400),
      double textScale = 1,
      Widget home = const Scaffold(body: ProfilePage()),
    }) async {
      PackageInfo.setMockInitialValues(
        appName: 'PhysiqueOS',
        packageName: 'test',
        version: '1.0.0',
        buildNumber: '1',
        buildSignature: '',
      );
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(() async {
        await start();
        h.registerForScreens();
        locator
          ..registerSingleton<ProfileBloc>(h.profileBloc)
          ..registerSingleton<GetProfilesUsecase>(_OneProfile());
        final user = await h.getUser.getUserData();
        user
          ..goal = UserWeightGoalEntity.loseWeight
          ..weeklyWeightGoalKg = -0.5;
        await h.profileBloc.updateUser(user);
        await h.logMeal(GoalHarness.day);
      });
      addTearDown(() => tester.runAsync(h.dispose));
      await tester.pumpWidget(physiqueApp(home, textScale: textScale));
      await settleStorage(tester);
    }

    Future<UserEntity> user(WidgetTester tester) async =>
        (await tester.runAsync(h.getUser.getUserData))!;

    testWidgets('it can be chosen, and left again', (tester) async {
      await show(tester);
      expect(find.text(l10nEn.goalLoseWeight), findsOneWidget);
      await tester.tapId('profile-goal');
      await tester.tapId('goal-recomposition');
      expect(find.text(_l10n.recompositionIntro), findsOneWidget);
      expect(
        find.text(_l10n.recompositionProtein('1.8', '144')),
        findsOneWidget,
      );
      // Looking changes nothing.
      expect((await user(tester)).goal, UserWeightGoalEntity.loseWeight);

      await tester.tapId('recomposition-choose');
      expect(find.byType(RecompositionScreen), findsNothing);
      expect(find.text(_l10n.recompositionName), findsOneWidget);
      final chosen = await user(tester);
      expect(chosen.goal, UserWeightGoalEntity.maintainWeight);
      expect(chosen.weeklyWeightGoalKg, isNull);
      final kcal = await tester.runAsync(h.getKcalGoal.getKcalGoal);
      expect(kcal, closeTo(CalorieGoalCalc.getTdee(chosen), 1e-6));
      expect(
        await tester.runAsync(() => h.getMacroGoal.getProteinsGoal(kcal!)),
        closeTo(144, 1e-6),
      );
      // Today was started with the old goal, and follows.
      final [today] = h.db.trackedDayBox.values.toList();
      expect(today.calorieGoal, closeTo(kcal!, 1e-6));
      expect(today.proteinGoal, closeTo(144, 1e-6));

      // Chosen already, so there is no button.
      await tester.tapId('profile-goal');
      await tester.tapId('goal-recomposition');
      expect(find.bySemanticsIdentifier('recomposition-choose'), findsNothing);
      await tester.pageBack();
      await settleStorage(tester);

      await tester.tapId('profile-goal');
      await tester.tap(find.text(l10nEn.goalMaintainWeight).last);
      await settleStorage(tester);
      expect(find.text(_l10n.recompositionName), findsNothing);
      expect(find.text(l10nEn.goalMaintainWeight), findsOneWidget);
      expect(await tester.runAsync(h.targets.getProfile), isNull);
    });

    testWidgets('own targets are named, not replaced', (tester) async {
      await show(tester, home: const SizedBox());
      await tester.runAsync(() => h.targets.saveProfile(_own));
      await tester.pumpWidget(physiqueApp(const RecompositionScreen()));
      await settleStorage(tester);
      expect(find.text(_l10n.recompositionOwnTargets), findsOneWidget);
    });

    testWidgets('the page fits a narrow phone with twice the text size', (
      tester,
    ) async {
      await show(
        tester,
        size: const Size(320, 640),
        textScale: 2,
        home: const RecompositionScreen(),
      );
      expect(
        find.bySemanticsIdentifier('recomposition-choose'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('in onboarding one of the four goals is ticked', (tester) async {
    await tester.runAsync(start);
    addTearDown(() => tester.runAsync(h.dispose));
    UserGoalSelectionEntity? selected;
    await tester.pumpWidget(
      physiqueApp(
        Scaffold(
          body: OnboardingGoalPageBody(
            setButtonContent: (_, goal) => selected = goal,
            recompositionUser: _user,
          ),
        ),
      ),
    );
    List<String> ticked() => [
      for (final chip in tester.widgetList<ChoiceChip>(find.byType(ChoiceChip)))
        if (chip.selected) (chip.label as Text).data!,
    ];
    expect(ticked(), isEmpty);
    await tester.tapId('onboarding-goal-recomposition');
    expect(ticked(), [_l10n.recompositionName]);
    expect(selected, UserGoalSelectionEntity.maintainWeight);
    await tester.tapId('onboarding-goal-maintain');
    expect(ticked(), [l10nEn.goalMaintainWeight]);
    expect(recomposition.pickedInOnboarding.value, isFalse);

    await tester.tapId('onboarding-goal-recomposition-info');
    await tester.tapId('recomposition-choose');
    expect(ticked(), [_l10n.recompositionName]);
    expect(recomposition.pickedInOnboarding.value, isTrue);
  });
}
