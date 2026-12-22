// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/data/dbo/tracked_day_dbo.dart';
import 'package:opennutritracker/core/utils/calc/calorie_goal_calc.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/core/utils/tracked_day_reconciler.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_snapshot.dart';

import '../../../helpers/hive_test_setup.dart';
import 'goal_harness.dart';

/// The goals with the user's own targets on, through upstream's real blocs.
void main() {
  final today = GoalHarness.day; // a Wednesday
  final yesterday = GoalHarness.yesterday;
  const todayKey = '2026-10-14';
  const yesterdayKey = '2026-10-13';
  late GoalHarness h;

  setUpAll(registerHiveAdaptersOnce);

  setUp(() async {
    h = await GoalHarness.create(physiqueOS: true);
    // PhysiqueOS was first run on the 1st.
    final clock = DayBoundaryCalc.clock;
    DayBoundaryCalc.clock = () => DateTime(2026, 10, 1, 9);
    await h.targets.recordCutOverDay();
    DayBoundaryCalc.clock = clock;
  });

  tearDown(() => h.dispose());

  Future<void> use(TargetProfile profile) => h.targets.saveProfile(profile);

  Future<String> snapshotJson(String key) async =>
      '${(await h.targets.getSnapshot(key))!.toJson()}';

  TrackedDayDBO upstreamRow(DateTime day) => TrackedDayDBO(
    day: day,
    calorieGoal: 1900,
    caloriesTracked: 0,
    carbsGoal: 190,
    carbsTracked: 0,
    fatGoal: 60,
    fatTracked: 0,
    proteinGoal: 120,
    proteinTracked: 0,
  );

  final calculatedKcal = CalorieGoalCalc.getTotalKcalGoal(GoalHarness.user, 0);

  // The user weighs 80 kg.
  final modes = <String, (DayTargets, Goals)>{
    'fixed kcal, percent': (
      const DayTargets(kcal: FixedKcal(2200), macros: PercentMacros()),
      split(2200, 0.4, 0.3, 0.3),
    ),
    'fixed kcal, grams': (_grams(2200), _gramGoals(2200)),
    'calculated kcal, grams': (
      const DayTargets(kcal: CalculatedKcal(), macros: _gramMacros),
      _gramGoals(calculatedKcal),
    ),
    'fixed kcal, body weight': (
      const DayTargets(
        kcal: FixedKcal(2200),
        macros: BodyWeightMacros(proteinPerKg: 2, fat: FatPerKg(1)),
      ),
      (kcal: 2200, carbs: 210, fat: 80, protein: 160),
    ),
  };

  for (final MapEntry(key: name, value: (targets, base)) in modes.entries) {
    group('$name:', () {
      setUp(() async {
        await h.useCustomSplit();
        await use(TargetProfile(standard: targets));
      });

      test('a meal creates the day from the base, with a snapshot', () async {
        await h.logMeal(today);

        expectGoals(h.stored(today), base);
        expectGoals(await h.shownOnHome(), base);
        final snapshot = (await h.targets.getSnapshot(todayKey))!;
        expect(snapshot.reason, TargetSnapshotReason.created);
        expect(snapshot.dayType, TargetDayType.standard);
        expect(snapshot.kcal, base.kcal);
        expect(snapshot.carbs, closeTo(base.carbs, 1e-9));
      });

      for (final (path, log) in <(String, Future<void> Function())>[
        ('a logged activity', () => h.logActivity(100)),
        ('an imported workout', () => h.logActivity(100, externalId: 'hc')),
        ('the activity screen', () => h.logOnActivityScreen(100)),
      ]) {
        test('$path counts once, and Home equals the Diary', () async {
          await log();

          final expected = plus(base, bonusOf100Kcal);
          expectGoals(h.stored(today), expected);
          expectGoals(await h.shownOnHome(), expected);
          expect((await h.targets.getSnapshot(todayKey))!.kcal, base.kcal);
        });
      }

      test('editing and deleting an activity comes back to the '
          'base', () async {
        await h.logActivity(100, externalId: 'hc');
        await h.homeBloc.updateUserActivityItem(h.onlyActivity, 90);
        expectGoals(h.stored(today), plus(base, bonusOf100Kcal, 1.5));
        expectGoals(await h.shownOnHome(), h.stored(today));

        await h.homeBloc.deleteUserActivityItem(h.onlyActivity);
        expectGoals(h.stored(today), base);
        expectGoals(await h.shownOnHome(), base);
      });

      test('saving settings in between does not leave the macros '
          'off', () async {
        await h.logActivity(100);
        await h.settingsBloc.updateTrackedDay(today);
        expectGoals(h.stored(today), plus(base, bonusOf100Kcal));

        await h.homeBloc.deleteUserActivityItem(h.onlyActivity);
        expectGoals(h.stored(today), base);
      });
    });
  }

  group('day types', () {
    final profile = TargetProfile(
      standard: _grams(2200),
      training: _grams(2600),
      rest: _grams(1900),
      schedule: const {
        DateTime.tuesday: TargetDayType.training,
        DateTime.wednesday: TargetDayType.rest,
      },
    );

    test("a new day uses its own weekday's type, also in the past", () async {
      await use(profile);
      await h.logMeal(today);
      await h.logMeal(yesterday);
      await h.logMeal(DateTime(2026, 10, 12));

      expect(h.stored(today).kcal, 1900);
      expect(h.stored(yesterday).kcal, 2600);
      expect(h.stored(DateTime(2026, 10, 12)).kcal, 2200);
      expect((await h.shownOnHome()).kcal, 1900);
    });

    test('stay as they were when the schedule changes', () async {
      await use(profile);
      await h.logMeal(today);

      await use(TargetProfile(standard: _grams(2200), rest: _grams(1950)));
      await h.settingsBloc.updateTrackedDay(today);

      // Still a rest day, at the new rest target.
      expect(h.stored(today).kcal, 1950);
      expect((await h.shownOnHome()).kcal, 1950);
    });
  });

  group('history', () {
    test('a target change rewrites today only', () async {
      await use(TargetProfile(standard: _grams(2200)));
      await h.logMeal(yesterday);
      await h.logMeal(today);
      final before = await snapshotJson(yesterdayKey);

      await use(TargetProfile(standard: _grams(2500)));
      expect(h.stored(today).kcal, 2200, reason: 'saving alone writes no day');
      await h.settingsBloc.updateTrackedDay(today);

      expectGoals(h.stored(yesterday), _gramGoals(2200));
      expect(await snapshotJson(yesterdayKey), before);
      expectGoals(h.stored(today), _gramGoals(2500));
      final snapshot = (await h.targets.getSnapshot(todayKey))!;
      expect(snapshot.reason, TargetSnapshotReason.settingsChange);
      expect(snapshot.kcal, 2500);
    });

    test('a workout imported into a past day only adds its bonus', () async {
      await use(TargetProfile(standard: _grams(2200)));
      await h.logMeal(yesterday);
      final before = await snapshotJson(yesterdayKey);
      await use(TargetProfile(standard: _grams(2500)));

      await h.logActivity(100, externalId: 'hc', on: yesterday);

      expectGoals(h.stored(yesterday), plus(_gramGoals(2200), bonusOf100Kcal));
      expect(await snapshotJson(yesterdayKey), before);
    });

    test("a past day created by a meal does not take today's "
        'activity', () async {
      await use(TargetProfile(standard: _grams(2200)));
      await h.logActivity(100);

      await h.logMeal(yesterday);

      expectGoals(h.stored(yesterday), _gramGoals(2200));
    });

    test('days before the cut-over keep their goals and get no '
        'snapshot', () async {
      final old = DateTime(2026, 9, 30);
      await h.db.trackedDayBox.put('2026-09-30', upstreamRow(old));
      await use(TargetProfile(standard: _grams(2200)));

      await h.logMeal(old);
      expect(h.stored(old).kcal, 1900);
      await h.logActivity(100, externalId: 'hc', on: old);
      expect(h.stored(old).kcal, 2000);
      await h.logMeal(DateTime(2026, 9, 29));

      expect(await h.targets.getSnapshot('2026-09-30'), isNull);
      expect(await h.targets.getSnapshot('2026-09-29'), isNull);
    });
  });

  group('a day upstream created', () {
    setUp(() async {
      await h.db.trackedDayBox.put(todayKey, upstreamRow(today));
      await use(TargetProfile(standard: _grams(2200)));
    });

    test('keeps its goals, and Home shows them', () async {
      await h.logMeal(today);

      expect(h.stored(today).kcal, 1900);
      expect(await h.targets.getSnapshot(todayKey), isNull);
      expectGoals(await h.shownOnHome(), h.stored(today));

      await h.logActivity(100);
      expect(h.stored(today).kcal, 2000);
      expectGoals(await h.shownOnHome(), h.stored(today));
    });

    test('is copied before its first change, once', () async {
      await h.logActivity(100);
      final copy = (await h.targets.getSnapshot(todayKey))!;

      expect(
        (copy.kcal, copy.carbs, copy.fat, copy.protein),
        (1900.0, 190.0, 60.0, 120.0),
      );
      expect(copy.reason, TargetSnapshotReason.upstreamCreated);
      expect(copy.dayType, isNull);
      expect(copy.baseKnown, isFalse);
      expect(h.stored(today).kcal, 2000);

      await h.homeBloc.deleteUserActivityItem(h.onlyActivity);
      expect(h.stored(today).kcal, 1900);
      expect(await snapshotJson(todayKey), '${copy.toJson()}');
    });

    test('takes the targets when the user saves a setting', () async {
      await h.logActivity(100);
      await h.settingsBloc.updateTrackedDay(today);

      expectGoals(h.stored(today), plus(_gramGoals(2200), bonusOf100Kcal));
      expectGoals(await h.shownOnHome(), h.stored(today));
    });
  });

  test('turning targets off gives today back to upstream', () async {
    await use(TargetProfile(standard: _grams(2200)));
    await h.logActivity(100);

    await use(const TargetProfile());
    await h.settingsBloc.updateTrackedDay(today);

    expect(h.stored(today).kcal, closeTo(calculatedKcal + 100, 1e-6));
    expectGoals(await h.shownOnHome(), h.stored(today));
    expect(await h.targets.getSnapshot(todayKey), isNull);
  });

  test('a moved day boundary keeps the base and moves the bonus', () async {
    await use(TargetProfile(standard: _grams(2200)));
    await h.logActivity(100);

    // The 09:00 activity is on the day before under a 10:00 boundary.
    await moveDayBoundary(h.db, h.configDataSource, 10, 0);

    expectGoals(h.stored(today), _gramGoals(2200));
    expectGoals(await h.shownOnHome(), _gramGoals(2200));
  });

  test('before the day boundary, a new day is the logical one', () async {
    await moveDayBoundary(h.db, h.configDataSource, 4, 0);
    await use(
      TargetProfile(
        standard: _grams(2200),
        training: _grams(2600),
        schedule: const {DateTime.tuesday: TargetDayType.training},
      ),
    );
    DayBoundaryCalc.clock = () => DateTime(2026, 10, 14, 2);

    await h.logMeal(DateTime(2026, 10, 14, 2));

    expect(h.db.trackedDayBox.keys, [yesterdayKey]);
    expect(h.stored(yesterday).kcal, 2600);
    expect((await h.shownOnHome()).kcal, 2600);
    expect(
      (await h.targets.getSnapshot(yesterdayKey))!.dayType,
      TargetDayType.training,
    );
  });

  test('a weight change updates body-weight macros', () async {
    // ProfileBloc reads the real clock, so this test does too.
    DayBoundaryCalc.clock = DateTime.now;
    await use(TargetProfile(standard: modes['fixed kcal, body weight']!.$1));
    await h.settingsBloc.updateTrackedDay(DateTime.now());

    final heavier = await h.getUser.getUserData()
      ..weightKG = 90;
    await h.profileBloc.updateUser(heavier);

    final row = h.db.trackedDayBox.values.single;
    // 180 g protein, 90 g fat, 2200 - 720 - 810 = 670 kcal left.
    expect((row.proteinGoal, row.fatGoal, row.carbsGoal), (180, 90, 167.5));
    expectGoals(await h.shownOnHome(), h.stored(row.day));
  });

  test("during a profile switch, upstream's goal is used", () async {
    await use(TargetProfile(standard: _grams(2200)));

    final goal = await withProfileSwitchLock(
      () => h.getKcalGoal.getKcalGoal(totalKcalActivitiesParam: 0),
    );

    expect(goal, closeTo(calculatedKcal, 1e-6));
  });

  test('a day whose snapshot cannot be read counts as upstream', () async {
    await use(TargetProfile(standard: _grams(2200)));
    await h.logMeal(today);
    final box = await h.db.openScopedBox<String>('PhysiqueOSProfileBox', '');
    await box.put('targetSnapshot:$todayKey', '{"reason":"created"}');

    expect(await h.targets.getSnapshot(todayKey), isNull);
    expect(h.stored(today).kcal, 2200);
    expectGoals(await h.shownOnHome(), h.stored(today));
  });
}

const _gramMacros = GramMacros(carbs: 250, fat: 60, protein: 160);

DayTargets _grams(double kcal) =>
    DayTargets(kcal: FixedKcal(kcal), macros: _gramMacros);

Goals _gramGoals(double kcal) =>
    (kcal: kcal, carbs: 250, fat: 60, protein: 160);
