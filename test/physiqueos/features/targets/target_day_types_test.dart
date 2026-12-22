// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/data/dbo/tracked_day_dbo.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_service.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_snapshot.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/usecase/physique_add_tracked_day_usecase.dart';

import '../../../helpers/hive_test_setup.dart';
import 'goal_harness.dart';

const _today = '2026-10-14';
const _yesterday = '2026-10-13';

const _standard = (kcal: 2200.0, carbs: 250.0, fat: 60.0, protein: 160.0);
const _training = (kcal: 2600.0, carbs: 330.0, fat: 70.0, protein: 170.0);

DayTargets _targets(Goals goals) => DayTargets(
  kcal: FixedKcal(goals.kcal),
  macros: GramMacros(
    carbs: goals.carbs,
    fat: goals.fat,
    protein: goals.protein,
  ),
);

final _profile = TargetProfile(
  standard: _targets(_standard),
  training: _targets(_training),
);

/// The user giving a day its type, on Home or in the list of days.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final today = GoalHarness.day;
  final yesterday = GoalHarness.yesterday;
  late GoalHarness h;

  setUpAll(registerHiveAdaptersOnce);
  setUp(() async {
    h = await GoalHarness.create(physiqueOS: true);
    await h.targets.recordCutOverDay(noLaterThan: DateTime(2026, 10));
    await h.targets.saveProfile(_profile);
  });
  tearDown(() => h.dispose());

  Future<bool> apply(
    DateTime day,
    TargetDayType type, {
    ProfileStamp? startedOn,
  }) => (h.addTrackedDay as PhysiqueAddTrackedDayUsecase).applyDayType(
    day,
    type,
    startedOn: startedOn,
  );

  /// Upstream's row, tracked totals included.
  Future<void> putUpstreamRow(DateTime day, {double kcal = 1900}) =>
      h.db.trackedDayBox.put(
        DayBoundaryCalc.dayKeyOf(day, 0),
        TrackedDayDBO(
          day: day,
          calorieGoal: kcal,
          caloriesTracked: 700,
          carbsGoal: 190,
          carbsTracked: 80,
          fatGoal: 60,
          fatTracked: 20,
          proteinGoal: 120,
          proteinTracked: 40,
        ),
      );

  Future<Map<String, String>> everything() async => {
    for (final row in h.db.trackedDayBox.values)
      'row ${row.day}': jsonEncode(row.toJson()),
    for (final MapEntry(:key, :value)
        in (await h.targets.getSnapshots()).entries)
      'snapshot $key': jsonEncode(value.toJson()),
  };

  Future<TargetDay> listed(DateTime day) async =>
      (await h.service.recentDays())!.days.singleWhere(
        (listed) => listed.day == day,
      );

  test('changes the goals of a started day, activity included', () async {
    await h.logActivity(100);
    expectGoals(h.stored(today), plus(_standard, bonusOf100Kcal));

    expect(await apply(today, TargetDayType.training), isTrue);

    expectGoals(h.stored(today), plus(_training, bonusOf100Kcal));
    expectGoals(await h.shownOnHome(), h.stored(today));
    final snapshot = (await h.targets.getSnapshot(_today))!;
    expect(snapshot.reason, TargetSnapshotReason.userMarked);
    expect(snapshot.dayType, TargetDayType.training);
    expect(snapshot.kcal, 2600);
    expect((await h.service.today())!.type, TargetDayType.training);

    // Later activity still adds only its bonus.
    await h.logActivity(100, externalId: 'imported');
    expectGoals(h.stored(today), plus(_training, bonusOf100Kcal, 2));
  });

  test('and back again', () async {
    await h.logMeal(today);
    await apply(today, TargetDayType.training);
    await apply(today, TargetDayType.standard);
    expectGoals(h.stored(today), _standard);
  });

  test('changes no other day', () async {
    await h.logMeal(yesterday);
    await h.logMeal(DateTime(2026, 10, 12));
    await h.logMeal(today);
    final before = await everything();

    await apply(yesterday, TargetDayType.training);

    final after = await everything();
    expect(
      {
        for (final key in after.keys)
          if (after[key] != before[key]) key,
      },
      {'row $yesterday', 'snapshot $_yesterday'},
    );
    expectGoals(h.stored(yesterday), _training);
    expectGoals(await h.shownOnHome(), _standard);
  });

  test('a day with nothing logged is not created, but remembers', () async {
    await apply(today, TargetDayType.training);

    expect(h.db.trackedDayBox.isEmpty, isTrue);
    expect(await h.targets.getSnapshot(_today), isNull);
    expectGoals(await h.shownOnHome(), _training);
    expect((await h.service.today())!.type, TargetDayType.training);

    await h.logMeal(today);
    expectGoals(h.stored(today), _training);
    expect(
      (await h.targets.getSnapshot(_today))!.dayType,
      TargetDayType.training,
    );
  });

  test('the choice beats the weekly plan', () async {
    await h.targets.saveProfile(
      TargetProfile(
        standard: _targets(_standard),
        training: _targets(_training),
        schedule: const {DateTime.wednesday: TargetDayType.training},
      ),
    );
    expect((await h.service.today())!.type, TargetDayType.training);
    await apply(today, TargetDayType.standard);
    await h.logMeal(today);
    expectGoals(h.stored(today), _standard);
  });

  test('the choice survives turning the targets off and on', () async {
    await h.logMeal(today);
    await apply(today, TargetDayType.training);
    await h.targets.saveProfile(const TargetProfile());
    await h.settingsBloc.updateTrackedDay(today);
    expect(h.stored(today).kcal, isNot(2600));

    await h.targets.saveProfile(_profile);
    await h.settingsBloc.updateTrackedDay(today);
    expectGoals(h.stored(today), _training);
  });

  test('puts the targets on a day upstream created, and only then', () async {
    await putUpstreamRow(yesterday);
    await h.service.captureUpstreamDays();
    expect(await listed(yesterday), (
      day: yesterday,
      kcalGoal: 1900.0,
      type: null,
    ));

    await h.logActivity(100, on: yesterday);
    expect(h.stored(yesterday).kcal, 2000);
    await apply(yesterday, TargetDayType.standard);

    expectGoals(h.stored(yesterday), plus(_standard, bonusOf100Kcal));
    expect(
      (await h.targets.getSnapshot(_yesterday))!.reason,
      TargetSnapshotReason.userAppliedTarget,
    );
    expect((await listed(yesterday)).type, TargetDayType.standard);
    // What was eaten is not touched.
    expect(h.db.trackedDayBox.get(_yesterday)!.caloriesTracked, 700);
  });

  test('today, created by upstream, keeps its goal until asked', () async {
    await putUpstreamRow(today);
    expect((await h.service.today())!.type, isNull);
    expect((await h.shownOnHome()).kcal, 1900);
    await apply(today, TargetDayType.training);
    expect((await h.service.today())!.type, TargetDayType.training);
    expectGoals(await h.shownOnHome(), _training);
    expectGoals(h.stored(today), _training);
  });

  test('a row a CSV import replaced: the old snapshot is not believed, and '
      'applying puts the goal right', () async {
    await h.logMeal(yesterday);
    await h.logActivity(100, on: yesterday);
    expect((await listed(yesterday)).type, TargetDayType.standard);

    await putUpstreamRow(yesterday); // the snapshot stays, as after an import
    expect(await listed(yesterday), (
      day: yesterday,
      kcalGoal: 1900.0,
      type: null,
    ));

    await apply(yesterday, TargetDayType.standard);
    expectGoals(h.stored(yesterday), plus(_standard, bonusOf100Kcal));
  });

  test('never touches a day from before PhysiqueOS', () async {
    final old = DateTime(2026, 9, 30);
    await putUpstreamRow(old);
    final before = await everything();
    expect(await apply(old, TargetDayType.training), isFalse);
    expect(await everything(), before);
    expect((await h.service.recentDays())!.days.map((day) => day.day), [today]);
  });

  test('does nothing while targets are off', () async {
    await h.targets.saveProfile(const TargetProfile());
    await h.logMeal(today);
    final before = await everything();
    expect(await apply(today, TargetDayType.training), isFalse);
    expect(await everything(), before);
    expect(await h.targets.getDayMark(_today), isNull);
    expect(await h.service.today(), isNull);
    expect(await h.service.recentDays(), isNull);
  });

  test('does not land in a profile switched to meanwhile', () async {
    final stamp = ProfileStamp.now();
    await h.switchTo('other');
    await h.targets.saveProfile(_profile);
    expect(
      await apply(today, TargetDayType.training, startedOn: stamp),
      isFalse,
    );
    expect(await h.targets.getDayMark(_today), isNull);
  });

  test('a mark belongs to one profile', () async {
    await apply(today, TargetDayType.training);
    await h.switchTo('other');
    expect(await h.targets.getDayMark(_today), isNull);
    await h.switchTo('');
    expect(await h.targets.getDayMark(_today), TargetDayType.training);
  });

  test('lists the newest days first, up to the limit', () async {
    for (final day in [11, 13, 12]) {
      await h.logMeal(DateTime(2026, 10, day));
    }
    final days = (await h.service.recentDays(limit: 3))!;
    expect(days.today, today);
    expect(days.days.map((day) => day.day.day), [14, 13, 12]);
    expect(days.days.first.kcalGoal, isNull);
    expect(days.base.keys, [TargetDayType.standard, TargetDayType.training]);
    expect(days.base[TargetDayType.training]!.kcal, 2600);
  });

  test('a type that lost its targets reads as standard', () async {
    await apply(today, TargetDayType.training);
    await h.targets.saveProfile(TargetProfile(standard: _targets(_standard)));
    final shown = (await h.service.today())!;
    expect(shown.types, [TargetDayType.standard]);
    expect(shown.type, TargetDayType.standard);
  });
}
