// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/data/repository/user_activity_repository.dart';
import 'package:opennutritracker/core/data/repository/user_repository.dart';
import 'package:opennutritracker/core/domain/entity/app_theme_entity.dart';
import 'package:opennutritracker/core/domain/entity/calories_profile_entity.dart';
import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_gender_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_pal_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_weight_goal_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_kcal_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_macro_goal_usecase.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_calculator.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';

import '../../../fixture/user_entity_fixtures.dart';

class _FakeUserRepository extends Fake implements UserRepository {}

class _FakeActivityRepository extends Fake implements UserActivityRepository {}

class _FakeConfigRepository extends Fake implements ConfigRepository {
  final ConfigEntity config;

  _FakeConfigRepository(this.config);

  @override
  Future<ConfigEntity> getConfig() async => config;
}

const _defaults = ConfigEntity(false, false, false, AppThemeEntity.system);
const _custom = ConfigEntity(
  false,
  false,
  false,
  AppThemeEntity.system,
  userKcalAdjustment: -137.5,
  userCarbGoalPct: 0.37,
  userProteinGoalPct: 0.33,
  userFatGoalPct: 0.3,
);

/// 25 years, 180 cm, 80 kg.
final _user = UserEntityFixtures.youngSedentaryMaleWantingToMaintainWeight;

final _tapered = UserEntity(
  birthday: _user.birthday,
  heightCM: 172.5,
  weightKG: 74.3,
  gender: UserGenderEntity.nonBinary,
  goal: UserWeightGoalEntity.loseWeight,
  pal: UserPALEntity.lowActive,
  weeklyWeightGoalKg: -0.35,
  caloriesProfile: CaloriesProfileEntity.averaged,
  targetWeightKg: 71,
  caloriesTaperEnabled: true,
);

BaseTargets _base(
  DayTargets targets, {
  UserEntity? user,
  ConfigEntity config = _defaults,
}) =>
    TargetCalculator.baseTargets(targets, user: user ?? _user, config: config);

BaseTargets _bodyWeight(
  double kcal,
  double proteinPerKg,
  FatTarget fat, {
  UserEntity? user,
}) => _base(
  DayTargets(
    kcal: FixedKcal(kcal),
    macros: BodyWeightMacros(proteinPerKg: proteinPerKg, fat: fat),
  ),
  user: user,
);

void main() {
  group('calculated kcal and percent macros equal upstream exactly', () {
    for (final (userName, user) in [
      ('maintaining', _user),
      (
        'losing weight',
        UserEntityFixtures.middleAgedActiveFemaleWantingToLoseWeight,
      ),
      ('tapering', _tapered),
    ]) {
      for (final (configName, config) in [
        ('default split', _defaults),
        ('custom split and adjustment', _custom),
      ]) {
        test('$userName, $configName', () async {
          final configRepository = _FakeConfigRepository(config);
          final upstreamMacros = GetMacroGoalUsecase(configRepository);
          final upstreamKcal = await GetKcalGoalUsecase(
            _FakeUserRepository(),
            configRepository,
            _FakeActivityRepository(),
          ).getKcalGoal(userEntity: user, totalKcalActivitiesParam: 0);

          final base = _base(DayTargets.upstream, user: user, config: config);

          // Exact, not closeTo: turning Targets on must not move a goal.
          expect(base.kcal, upstreamKcal);
          expect(base.carbs, await upstreamMacros.getCarbsGoal(upstreamKcal));
          expect(base.fat, await upstreamMacros.getFatsGoal(upstreamKcal));
          expect(
            base.protein,
            await upstreamMacros.getProteinsGoal(upstreamKcal),
          );
        });
      }
    }
  });

  group('fixed kcal', () {
    const fixed = DayTargets(kcal: FixedKcal(2000), macros: PercentMacros());

    test("ignores the profile and upstream's adjustment", () {
      expect(_base(fixed).kcal, 2000);
      expect(_base(fixed, user: _tapered, config: _custom).kcal, 2000);
    });

    test('is split by the saved percentages', () {
      final base = _base(fixed, config: _custom);

      expect(base.carbs, closeTo(185, 1e-9)); // 2000 × 0.37 / 4
      expect(base.fat, closeTo(66.6666666667, 1e-9)); // 2000 × 0.3 / 9
      expect(base.protein, closeTo(165, 1e-9)); // 2000 × 0.33 / 4
    });
  });

  test('gram macros are used as typed, and their energy is reported', () {
    final base = _base(
      const DayTargets(
        kcal: FixedKcal(2000),
        macros: GramMacros(carbs: 250, fat: 60, protein: 160),
      ),
    );

    expect((base.carbs, base.fat, base.protein), (250.0, 60.0, 160.0));
    expect(base.kcal, 2000);
    expect(base.macroKcal, 2180); // 1000 + 540 + 640
    expect(base.macrosExceedKcal, isFalse);
  });

  group('body-weight macros', () {
    test('fat per kg, carbs take the rest', () {
      // 80 kg: 160 g protein (640 kcal), 80 g fat (720 kcal), 640 left.
      final base = _bodyWeight(2000, 2, const FatPerKg(1));

      expect((base.protein, base.fat, base.carbs), (160.0, 80.0, 160.0));
      expect(base.macroKcal, 2000);
      expect(base.macrosExceedKcal, isFalse);
    });

    test('fat as a percentage of the calories', () {
      // 27% of 2000 is 540 kcal, 60 g; 2000 - 640 - 540 = 820 kcal left.
      final base = _bodyWeight(2000, 2, const FatPercent(0.27));

      expect(base.fat, closeTo(60, 1e-9));
      expect(base.carbs, closeTo(205, 1e-9));
    });

    test('follow the latest weight', () {
      final lighter = UserEntity(
        birthday: _user.birthday,
        heightCM: _user.heightCM,
        weightKG: 70,
        gender: _user.gender,
        goal: _user.goal,
        pal: _user.pal,
      );

      final base = _bodyWeight(2000, 2, const FatPerKg(1), user: lighter);

      expect((base.protein, base.fat), (140.0, 70.0));
      expect(base.carbs, closeTo(202.5, 1e-9)); // 2000 - 560 - 630 = 810
    });

    test('carbs stop at zero, and the overshoot is flagged', () {
      // 240 g protein and 80 g fat need 1680 kcal.
      final base = _bodyWeight(1500, 3, const FatPerKg(1));

      expect(base.carbs, 0);
      expect((base.protein, base.fat), (240.0, 80.0));
      expect(base.macrosExceedKcal, isTrue);
      expect(base.macroKcal, 1680);
      expect(base.kcal, 1500);
    });

    test('an exact fit is not an overshoot', () {
      final base = _bodyWeight(1680, 3, const FatPerKg(1));

      expect(base.carbs, 0);
      expect(base.macrosExceedKcal, isFalse);
    });

    test('carbs are never negative anywhere in the allowed range', () {
      for (final kcal in [FixedKcal.min, 1200.0, 2500.0, FixedKcal.max]) {
        for (final protein in [0.0, 1.6, BodyWeightMacros.maxProteinPerKg]) {
          for (final fat in const <FatTarget>[
            FatPerKg(0),
            FatPerKg(FatPerKg.max),
            FatPercent(0),
            FatPercent(1),
          ]) {
            final base = _bodyWeight(kcal, protein, fat);
            expect(base.carbs, greaterThanOrEqualTo(0));
            expect(base.carbs.isNegative, isFalse, reason: 'no -0.0');
          }
        }
      }
    });
  });

  group('low-calorie warning uses the upstream floor', () {
    BaseTargets fixed(double kcal, UserEntity user) => _base(
      DayTargets(kcal: FixedKcal(kcal), macros: const PercentMacros()),
      user: user,
    );

    test('male: 1500', () {
      expect(fixed(1499, _user).belowRecommendedKcal, isTrue);
      expect(fixed(1499, _user).kcal, 1499, reason: 'never raised');
      expect(fixed(1500, _user).belowRecommendedKcal, isFalse);
    });

    test('female: 1200', () {
      final female =
          UserEntityFixtures.middleAgedActiveFemaleWantingToLoseWeight;
      expect(fixed(1199, female).belowRecommendedKcal, isTrue);
      expect(fixed(1200, female).belowRecommendedKcal, isFalse);
    });
  });
}
