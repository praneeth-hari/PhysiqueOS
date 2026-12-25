// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/data/data_source/physical_activity_data_source.dart';
import 'package:opennutritracker/core/data/data_source/user_activity_data_source.dart';
import 'package:opennutritracker/core/data/data_source/user_activity_dbo.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/data/repository/physical_activity_repository.dart';
import 'package:opennutritracker/core/data/repository/user_activity_repository.dart';
import 'package:opennutritracker/core/domain/entity/user_activity_entity.dart';
import 'package:opennutritracker/core/domain/usecase/add_user_activity_usercase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_user_activity_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_physical_activity_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/log_user_activity_usecase.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/core/utils/tracked_day_reconciler.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout_activity_linker.dart';

import '../../../helpers/hive_test_setup.dart';
import '../../fake_path_provider.dart';
import '../targets/goal_harness.dart';
import 'workout_test.dart' show bench, done, session;

WorkoutActivityLinker linkerFor(GoalHarness h, WorkoutRepository workouts) {
  final activities = UserActivityRepository(UserActivityDataSource(h.db));
  final config = ConfigRepository(h.configDataSource);
  return WorkoutActivityLinker(
    workouts,
    activities,
    LogUserActivityUsecase(
      AddUserActivityUsecase(activities),
      h.addTrackedDay,
      h.getKcalGoal,
      h.getMacroGoal,
    ),
    DeleteUserActivityUsecase(activities, config),
    h.addTrackedDay,
    GetPhysicalActivityUsecase(
      PhysicalActivityRepository(PhysicalActivityDataSource()),
    ),
    h.getUser,
    GetConfigUsecase(config),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late GoalHarness h;
  late WorkoutRepository workouts;
  late WorkoutActivityLinker linker;

  setUpAll(registerHiveAdaptersOnce);
  setUp(() async {
    h = await GoalHarness.create(physiqueOS: true);
    await h.targets.recordCutOverDay(noLaterThan: DateTime(2026, 10));
    workouts = WorkoutRepository(h.store);
    linker = linkerFor(h, workouts);
  });
  tearDown(() => h.dispose());

  WorkoutSession finished(String id, {int effort = 7, DateTime? start}) =>
      session(
        id,
        {
          bench: [done(60, 8)],
        },
        start: start,
        effort: effort,
        link: ActivityLink.pending,
      );

  Future<ActivityLink> linkOf(String id) async =>
      (await workouts.getSession(id))!.link;

  // 80 kg for an hour at 6 MET.
  const hourKcal = 480.0;

  test('a finished workout becomes one activity, and the goal goes up by '
      'what it burned', () async {
    final before = await h.shownOnHome();
    await workouts.saveSession(finished('a'));
    expect(await linker.link('a'), isTrue);

    final activity = h.onlyActivity;
    expect(activity.id, WorkoutActivityLinker.activityIdOf('a'));
    expect(activity.externalId, isNull);
    expect(activity.userKcal, isNull);
    expect(activity.physicalActivityEntity.code, '02050');
    expect(activity.duration, 60);
    expect(activity.burnedKcal, hourKcal);
    expect(await linkOf('a'), ActivityLink.linked);
    expectGoals(
      h.stored(GoalHarness.day),
      plus(before, bonusOf100Kcal, hourKcal / 100),
    );
    expect(await reconcileTrackedDays(h.db, offsetMinutes: 0), 0);
  });

  test('a hard one is the vigorous kind', () async {
    await workouts.saveSession(finished('a', effort: 8));
    await linker.link('a');
    expect(h.onlyActivity.physicalActivityEntity.code, '02055');
  });

  test('at most one, however often and at once it is tried', () async {
    await workouts.saveSession(finished('a'));
    await Future.wait([
      linker.link('a'),
      linker.reconcile(),
      linker.link('a'),
      linker.reconcile(),
    ]);
    expect(h.db.userActivityBox, hasLength(1));
  });

  test('a crash before writing is made up for at the next start', () async {
    await workouts.saveSession(finished('a'));
    expect(await linker.reconcile(), isTrue);
    expect(h.db.userActivityBox, hasLength(1));
    expect(await linkOf('a'), ActivityLink.linked);
  });

  test('a crash after writing does not write again', () async {
    await workouts.saveSession(finished('a'));
    await linker.link('a');
    await workouts.saveSession(finished('a'));
    expect(await linker.reconcile(), isFalse);
    expect(h.db.userActivityBox, hasLength(1));
    expect(await linkOf('a'), ActivityLink.linked);
  });

  test('removed in the diary: noted, and never written again', () async {
    await workouts.saveSession(finished('a'));
    await linker.link('a');
    await h.homeBloc.deleteUserActivityItem(h.onlyActivity);
    expect(await linker.reconcile(), isFalse);
    expect(await linkOf('a'), ActivityLink.unlinkedByUser);
    await linker.reconcile();
    await linker.link('a');
    expect(h.db.userActivityBox, isEmpty);
  });

  test('changed in the diary: still the same activity', () async {
    await workouts.saveSession(finished('a'));
    await linker.link('a');
    await h.homeBloc.updateUserActivityItem(h.onlyActivity, 30);
    await linker.reconcile();
    expect(h.onlyActivity.duration, 30);
    expect(await linkOf('a'), ActivityLink.linked);
  });

  group('a corrected workout', () {
    Future<WorkoutSession> linked({int effort = 7}) async {
      await workouts.saveSession(finished('a', effort: effort));
      await linker.link('a');
      return (await workouts.getSession('a'))!;
    }

    test('takes its activity and the goal along', () async {
      final before = await h.shownOnHome();
      final session = await linked();
      await linker.correct(
        session.copyWith(
          end: session.start.add(const Duration(minutes: 30)),
          name: 'Chest',
        ),
      );
      expect(h.onlyActivity.duration, 30);
      expect(h.onlyActivity.burnedKcal, hourKcal / 2);
      expect((await workouts.getSession('a'))!.name, 'Chest');
      expect(await linkOf('a'), ActivityLink.linked);
      expectGoals(
        h.stored(GoalHarness.day),
        plus(before, bonusOf100Kcal, hourKcal / 200),
      );
      expect(await reconcileTrackedDays(h.db, offsetMinutes: 0), 0);
      expect(await linker.reconcile(), isFalse);
    });

    test('moves it to another day, and to the harder kind', () async {
      final session = await linked();
      final start = session.start.subtract(const Duration(days: 1));
      await linker.correct(
        session.copyWith(
          start: start,
          end: start.add(const Duration(minutes: 60)),
          effort: 9,
        ),
      );
      expect(h.onlyActivity.date, start);
      expect(h.onlyActivity.physicalActivityEntity.code, '02055');
      expect(await reconcileTrackedDays(h.db, offsetMinutes: 0), 0);
    });

    test('leaves what the user changed or removed in the diary', () async {
      var session = await linked();
      WorkoutSession longer() =>
          session.copyWith(end: session.end!.add(const Duration(minutes: 5)));
      await h.homeBloc.updateUserActivityItem(h.onlyActivity, 20);
      await linker.correct(session = longer());
      expect(h.onlyActivity.duration, 20);
      await h.homeBloc.deleteUserActivityItem(h.onlyActivity);
      await linker.correct(session = longer());
      expect(h.db.userActivityBox, isEmpty);
      expect((await workouts.getSession('a'))!.minutes, 70);
    });

    test('is not written into another profile', () async {
      final session = await linked();
      final stamp = ProfileStamp.now();
      await h.switchTo('_b');
      await expectLater(
        linker.correct(session, startedOn: stamp),
        throwsStateError,
      );
      await expectLater(
        linker.deleteBoth('a', startedOn: stamp),
        throwsStateError,
      );
      expect(await workouts.getSessions(), isEmpty);
    });

    test('is deleted with its activity, and the goal goes back', () async {
      final before = await h.shownOnHome();
      await linked();
      await linker.deleteBoth('a');
      expect(await workouts.getSessions(), isEmpty);
      expect(h.db.userActivityBox, isEmpty);
      expectGoals(h.stored(GoalHarness.day), before);
    });
  });

  test('a running workout, or one not to be counted, writes nothing', () async {
    await workouts.saveSession(session('a', {}, minutes: null));
    await workouts.saveSession(session('b', {}));
    expect(await linker.reconcile(), isFalse);
    expect(h.db.userActivityBox, isEmpty);
    expect(await linkOf('b'), ActivityLink.none);
  });

  test('after midnight it counts for the day before, if that has not '
      'ended', () async {
    await h.configDataSource.setConfigDayStartOffsetHours(3);
    await workouts.saveSession(
      finished('a', start: DateTime(2026, 10, 14, 0, 30)),
    );
    await linker.link('a');
    expect(h.db.trackedDayBox.keys, ['2026-10-13']);
    expect(await reconcileTrackedDays(h.db, offsetMinutes: 180), 0);
  });

  test('nothing is written into another profile', () async {
    await workouts.saveSession(finished('a'));
    final stamp = ProfileStamp.now();
    await h.switchTo('_b');
    expect(await linker.link('a', startedOn: stamp), isFalse);
    expect(h.db.userActivityBox, isEmpty);
  });

  test('importing a backup again changes nothing', () async {
    h.contributors.add(workouts.backup);
    final dir = await useTemporaryAppFolder();
    await workouts.saveSession(finished('a'));
    await linker.link('a');
    final archive = await h.exportBackup();
    final goal = h.stored(GoalHarness.day);

    await h.importBackup(archive, dir);
    await linker.reconcile();
    await h.importBackup(archive, dir);
    await linker.reconcile();
    expect(h.db.userActivityBox, hasLength(1));
    expect(await linkOf('a'), ActivityLink.linked);
    expectGoals(h.stored(GoalHarness.day), goal);
  });

  group('the same workout from a health app', () {
    // logActivity files it at 9:00 for an hour, as the session is.
    late WorkoutSession linked;
    late Goals without;

    setUp(() async {
      without = await h.shownOnHome();
      await workouts.saveSession(finished('a'));
      await linker.link('a');
      await h.logActivity(300, externalId: 'health-1');
      linked = (await workouts.getSession('a'))!;
    });

    Iterable<UserActivityEntity> activities() => h.db.userActivityBox.values
        .cast<UserActivityDBO>()
        .map(UserActivityEntity.fromUserActivityDBO);

    test('is noticed and left alone', () async {
      expect((await linker.importedTwin(linked))!.externalId, 'health-1');
      await linker.reconcile();
      expect(h.db.userActivityBox, hasLength(2));
    });

    test('keeping the workout removes the import for good', () async {
      final twin = (await linker.importedTwin(linked))!;
      await linker.resolveTwin(linked, twin, KeepActivity.workout);
      expect(activities().single.externalId, isNull);
      expect(
        (await h.configDataSource.getConfig()).healthDeletedWorkouts?.keys,
        contains('health-1'),
      );
      expectGoals(
        h.stored(GoalHarness.day),
        plus(without, bonusOf100Kcal, hourKcal / 100),
      );
      expect(await linker.importedTwin(linked), isNull);
    });

    test('keeping the import removes the workout\'s activity for good, not '
        'the workout', () async {
      final twin = (await linker.importedTwin(linked))!;
      await linker.resolveTwin(linked, twin, KeepActivity.imported);
      await linker.reconcile();
      expect(activities().single.externalId, 'health-1');
      expect(await linkOf('a'), ActivityLink.unlinkedByUser);
      expectGoals(h.stored(GoalHarness.day), plus(without, bonusOf100Kcal, 3));
    });
  });

  test('a health app workout at another time is not the same', () async {
    await workouts.saveSession(
      finished('a', start: DateTime(2026, 10, 14, 10)),
    );
    await linker.link('a');
    await h.logActivity(300, externalId: 'health-1');
    expect(
      await linker.importedTwin((await workouts.getSession('a'))!),
      isNull,
    );
  });
}
