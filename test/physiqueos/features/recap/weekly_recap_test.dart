// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/physiqueos/features/recap/domain/weekly_recap.dart';
import 'package:opennutritracker/physiqueos/features/steps/domain/daily_steps.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';

import '../../../helpers/hive_test_setup.dart';
import 'recap_harness.dart';

DateTime october(int day, [int hour = 0, int minute = 0]) =>
    DateTime(2026, 10, day, hour, minute);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late RecapHarness r;

  setUpAll(registerHiveAdaptersOnce);
  setUp(() async => r = await RecapHarness.create());
  tearDown(() => r.h.dispose());

  Future<WeeklyRecap> week([DateTime? day]) =>
      r.recaps.weekOf(day ?? RecapHarness.monday);

  test('a week is Monday to Sunday, also over a month, a year and a clock '
      'change', () {
    for (var day = 12; day <= 18; day++) {
      expect(mondayOf(october(day, 23, 59)), october(12), reason: '$day');
    }
    expect(mondayOf(october(19)), october(19));
    expect(mondayOf(DateTime(2027, 1, 3)), DateTime(2026, 12, 28));
    // Europe's clocks change on Sunday 25 October, which `just test_dst` runs.
    expect(mondayOf(october(26)), october(26));
    expect(mondayOf(october(25)), october(19));
  });

  test('counts what is in the week, and nothing around it', () async {
    for (final day in [11, 12, 18, 19]) {
      await r.eat(october(day), 1000.0 + day);
      await r.train('$day', october(day, 10));
      await r.drink(october(day, 10), 100 * day);
    }
    final recap = await week();
    expect((recap.monday, recap.sunday), (october(12), october(18)));
    expect(recap.report.food!.kcal, 1015);
    expect(recap.workouts, 2);
    expect(recap.averageWaterMl, 1500);
    expect(
      [for (final day in recap.days) day.kcal],
      [1012, null, null, null, null, null, 1018],
    );
  });

  test('a past week, and the same week again after a correction', () async {
    await r.eat(october(6), 1800);
    expect((await week(october(8))).report.food!.kcal, 1800);
    await r.eat(october(6), 2000);
    final again = await week(october(11));
    expect((again.monday, again.report.food!.kcal), (october(5), 2000));
  });

  test('a night workout counts for the day before, by the user\'s start of '
      'the day', () async {
    await r.h.configDataSource.setConfigDayStartOffsetHours(4);
    await r.train('night', october(19, 1));
    expect((await week()).days.last.workouts, 1);
    expect((await week(october(19))).workouts, 0);
  });

  test('averages are over the days with food; goals within 10%, protein '
      'from 90%', () async {
    await r.eat(october(12), 2200, protein: 135);
    await r.eat(october(13), 2201, protein: 134);
    await r.eat(october(14), 0);
    final recap = await week();
    final food = recap.report.food!;
    expect((food.days, food.kcal, food.onTarget), (2, 2200.5, 1));
    expect(recap.days.map((day) => day.onKcalGoal).take(3), [
      true,
      false,
      false,
    ]);
    expect(recap.protein, (reached: 1, days: 2));
  });

  group('workouts', () {
    // 80 kg for an hour at 6 MET.
    const hourKcal = 480.0;

    test('gym workouts and other activities, each once', () async {
      await r.train('linked', october(12, 18), link: ActivityLink.pending);
      await r.train('not in the diary', october(13, 18));
      await r.logActivity('ride', october(13, 9), 200);
      final recap = await week();
      expect(r.h.db.userActivityBox, hasLength(2));
      expect(recap.workouts, 3);
      expect(recap.activeDays, 2);
      expect(recap.workoutMinutes, 150);
      expect(recap.days[1].workoutMinutes, 90);
      expect(recap.burnedKcal, 2 * hourKcal + 200);
    });

    test('one a watch recorded too counts once, with the calories the watch '
        'reported', () async {
      await r.train('a', october(12, 18), link: ActivityLink.pending);
      await r.logActivity(
        'watch',
        october(12, 18, 5),
        150,
        isImported: true,
        reportedKcal: 300,
      );
      // Not at the same time, so another workout.
      await r.logActivity('run', october(12, 7), 100, isImported: true);
      final recap = await week();
      expect(recap.workouts, 2);
      expect(recap.workoutMinutes, 90);
      expect(recap.burnedKcal, 400);
    });

    test('a running one does not count yet', () async {
      await r.workouts.saveSession(
        WorkoutSession(id: 'x', name: 'Push', start: october(12, 9)),
      );
      expect((await week()).isEmpty, isTrue);
    });
  });

  test('weight: from the first to the last of the week', () async {
    await r.weigh(october(9), 90);
    await r.weigh(october(12), 80.4);
    expect((await week()).report.weightKg!.count, 1);
    await r.weigh(october(17), 80);
    final weight = (await week()).report.weightKg!;
    expect((weight.first, weight.last), (80.4, 80));
  });

  test('what was not logged is missing, not zero', () async {
    final nothing = await week();
    expect(nothing.isEmpty, isTrue);
    await r.steps.set('2026-10-13', StepSource.manual, 8000);
    final recap = await week();
    expect(recap.isEmpty, isFalse);
    expect(recap.report.averageSteps, 8000);
    expect([
      recap.report.food,
      recap.report.weightKg,
      recap.burnedKcal,
      recap.protein,
      recap.averageWaterMl,
    ], everyElement(isNull));
  });

  test('is ready on Sunday, once there is something in it', () async {
    await r.eat(october(13), 2000);
    for (final (now, isReady) in [
      (october(17, 23), false),
      (october(18, 0, 1), true),
      (october(18, 23), true),
      (october(19, 0, 1), false),
      (october(25, 12), false),
    ]) {
      RecapHarness.setNow(now);
      final recap = await r.recaps.ready();
      expect(recap?.monday, isReady ? october(12) : null, reason: '$now');
    }
  });
}
