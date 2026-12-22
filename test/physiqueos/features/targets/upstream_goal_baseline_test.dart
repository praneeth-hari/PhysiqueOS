// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/utils/calc/calorie_goal_calc.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/tracked_day_reconciler.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';

import '../../../helpers/hive_test_setup.dart';
import 'goal_harness.dart';

/// Pins how upstream computes and stores goals (M3.0). The same tests run
/// against PhysiqueOS's replacements with targets off, which must change
/// nothing. They use upstream's real use cases and blocs over real boxes, so
/// an upstream sync that changes a rule fails here first.
///
/// Some pin upstream quirks rather than wishes; those say "quirk".
void main() {
  setUpAll(registerHiveAdaptersOnce);

  group('upstream:', () => _baseline(physiqueOS: false));
  group('PhysiqueOS, no targets saved:', () => _baseline(physiqueOS: true));
  group(
    'PhysiqueOS, targets that follow upstream:',
    () => _baseline(
      physiqueOS: true,
      prepare: (h) => h.targets.saveProfile(
        const TargetProfile(schedule: {DateTime.monday: TargetDayType.rest}),
      ),
    ),
  );
  group(
    'PhysiqueOS, storage unavailable:',
    () => _baseline(
      physiqueOS: true,
      prepare: (h) async => h.storageBroken = true,
    ),
  );
}

void _baseline({
  required bool physiqueOS,
  Future<void> Function(GoalHarness h)? prepare,
}) {
  final day = GoalHarness.day;
  final yesterday = GoalHarness.yesterday;
  late GoalHarness h;

  setUp(() async {
    h = await GoalHarness.create(physiqueOS: physiqueOS);
    await prepare?.call(h);
  });

  tearDown(() => h.dispose());

  double baseKcal() => CalorieGoalCalc.getTotalKcalGoal(GoalHarness.user, 0);
  Goals defaultBase() => split(baseKcal(), 0.6, 0.25, 0.15);
  Goals customBase() => split(baseKcal(), 0.4, 0.3, 0.3);

  group('base goals', () {
    test('use the default 60/25/15 split when none is set', () async {
      expectGoals(await h.shownOnHome(), defaultBase());
    });

    test("use the user's split and kcal adjustment when set", () async {
      await h.useCustomSplit();
      await h.addConfig.setConfigKcalAdjustment(150);

      expectGoals(
        await h.shownOnHome(),
        split(baseKcal() + 150, 0.4, 0.3, 0.3),
      );
    });
  });

  group('activity bonus (R2)', () {
    // Upstream stores the activity before it creates the day, so a day
    // created from "today's goal" would count the activity twice.
    for (final (name, log) in <(String, Future<void> Function())>[
      ('LogUserActivityUsecase', () => h.logActivity(100)),
      ('an imported workout', () => h.logActivity(100, externalId: 'hc-1')),
      ('the activity screen', () => h.logOnActivityScreen(100)),
    ]) {
      test('$name creates the day from the base and counts once', () async {
        await log();

        expect(h.db.userActivityBox.length, 1);
        expectGoals(h.stored(day), plus(defaultBase(), bonusOf100Kcal));
      });

      test("$name splits the bonus 60/25/15 whatever the user's "
          'split', () async {
        await h.useCustomSplit();

        await log();

        expectGoals(h.stored(day), plus(customBase(), bonusOf100Kcal));
      });
    }

    test('adds to a day that exists already', () async {
      await h.settingsBloc.updateTrackedDay(day);

      await h.logActivity(100);

      expectGoals(h.stored(day), plus(defaultBase(), bonusOf100Kcal));
    });

    test('follows an edit and is given back on delete', () async {
      await h.useCustomSplit();
      await h.logActivity(100, externalId: 'hc-1');

      // An imported workout scales with its duration: 60 → 90 → 30 minutes.
      await h.homeBloc.updateUserActivityItem(h.onlyActivity, 90);
      expectGoals(h.stored(day), plus(customBase(), bonusOf100Kcal, 1.5));

      await h.homeBloc.updateUserActivityItem(h.onlyActivity, 30);
      expectGoals(h.stored(day), plus(customBase(), bonusOf100Kcal, 0.5));

      await h.homeBloc.deleteUserActivityItem(h.onlyActivity);
      expect(h.db.userActivityBox, isEmpty);
      expectGoals(h.stored(day), customBase());
    });

    test('moves with the day boundary, past the goal use cases', () async {
      await h.useCustomSplit();
      await h.logActivity(100);

      // The 09:00 activity is on the day before under a 10:00 boundary.
      await moveDayBoundary(h.db, h.configDataSource, 10, 0);

      expectGoals(h.stored(day), customBase());
      expectGoals(h.stored(yesterday), plus(customBase(), bonusOf100Kcal));
    });
  });

  group('Home and the stored day', () {
    test('agree with the default split', () async {
      await h.logActivity(100);

      expectGoals(await h.shownOnHome(), h.stored(day));
    });

    test('quirk: disagree on macros, not kcal, with a custom split and an '
        'activity', () async {
      await h.useCustomSplit();
      await h.logActivity(100);

      final home = await h.shownOnHome();
      expectGoals(home, split(baseKcal() + 100, 0.4, 0.3, 0.3));
      expect(home.kcal, closeTo(h.stored(day).kcal, 1e-6));
      // 100 kcal of carbs: 10 g by the user's split, 15 g in the row.
      expect(h.stored(day).carbs - home.carbs, closeTo(5, 1e-6));
    });

    test("quirk: saving settings re-splits the bonus by the user's split, so "
        'deleting the activity leaves the base macros off', () async {
      await h.useCustomSplit();
      await h.logActivity(100);

      await h.settingsBloc.updateTrackedDay(day);
      expectGoals(h.stored(day), split(baseKcal() + 100, 0.4, 0.3, 0.3));

      await h.homeBloc.deleteUserActivityItem(h.onlyActivity);
      expect(h.stored(day).kcal, closeTo(baseKcal(), 1e-6));
      expect(h.stored(day).carbs, closeTo(customBase().carbs - 5, 1e-6));
    });
  });

  group('other days', () {
    test('keep their goals when settings change', () async {
      await h.settingsBloc.updateTrackedDay(yesterday);

      await h.useCustomSplit();
      await h.settingsBloc.updateTrackedDay(day);

      expectGoals(h.stored(yesterday), defaultBase());
      expectGoals(h.stored(day), customBase());
    });

    test("quirk: a past day created by a meal takes today's activity "
        'energy', () async {
      await h.logActivity(100);

      await h.logMeal(yesterday);

      expect(h.stored(yesterday).kcal, closeTo(baseKcal() + 100, 1e-6));
    });
  });

  test("quirk: a weight change updates today's kcal but not its "
      'macros', () async {
    // ProfileBloc reads the real clock, so this test does too.
    DayBoundaryCalc.clock = DateTime.now;
    final today = DateTime.now();
    await h.settingsBloc.updateTrackedDay(today);
    final before = h.db.trackedDayBox.values.single;
    final (kcal, carbs) = (before.calorieGoal, before.carbsGoal);

    final heavier = await h.getUser.getUserData()
      ..weightKG = 90;
    await h.profileBloc.updateUser(heavier);

    final after = h.db.trackedDayBox.values.single;
    expect(
      after.calorieGoal,
      closeTo(CalorieGoalCalc.getTotalKcalGoal(heavier, 0), 1e-6),
    );
    expect(after.calorieGoal, greaterThan(kcal + 1));
    expect(after.carbsGoal, carbs);
  });
}
