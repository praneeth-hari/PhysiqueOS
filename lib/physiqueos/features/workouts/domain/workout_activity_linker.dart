// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/data/repository/user_activity_repository.dart';
import 'package:opennutritracker/core/domain/entity/physical_activity_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_activity_entity.dart';
import 'package:opennutritracker/core/domain/usecase/add_tracked_day_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_user_activity_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_physical_activity_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_user_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/log_user_activity_usecase.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/calc/macro_calc.dart';
import 'package:opennutritracker/core/utils/calc/met_calc.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/utils/physique_ids.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';

/// Which of two entries for the same workout stays.
enum KeepActivity { workout, imported }

/// Writes a finished workout into upstream's diary as an activity, at most
/// once (plan AD-9).
///
/// The activity's id is made from the session's, and it is looked up and
/// written inside one region of upstream's lock, because upstream's own write
/// always appends. Its `externalId` stays null: upstream takes that field to
/// mean "imported from a health store".
class WorkoutActivityLinker {
  static final _log = Logger('WorkoutActivityLinker');

  final WorkoutRepository _workouts;
  final UserActivityRepository _activities;
  final LogUserActivityUsecase _logActivity;
  final DeleteUserActivityUsecase _deleteActivity;
  final AddTrackedDayUsecase _addTrackedDay;
  final GetPhysicalActivityUsecase _getPhysicalActivity;
  final GetUserUsecase _getUser;
  final GetConfigUsecase _getConfig;

  const WorkoutActivityLinker(
    this._workouts,
    this._activities,
    this._logActivity,
    this._deleteActivity,
    this._addTrackedDay,
    this._getPhysicalActivity,
    this._getUser,
    this._getConfig,
  );

  static String activityIdOf(String sessionId) =>
      physiqueId('activity', sessionId);

  /// The activity [effort] stands for: resistance training, or its vigorous
  /// form from 8 of 10 on.
  Future<PhysicalActivityEntity> _activityFor(int? effort) async {
    final code = (effort ?? 0) >= 8 ? '02055' : '02050';
    return (await _getPhysicalActivity.getAllPhysicalActivities()).firstWhere(
      (activity) => activity.code == code,
    );
  }

  /// What upstream's formula gives for a workout of [minutes].
  Future<double> estimateKcal(double minutes, int? effort) async =>
      METCalc.getTotalBurnedKcal(
        await _getUser.getUserData(),
        await _activityFor(effort),
        minutes,
      );

  /// Brings every session's link up to date: writes the ones still pending,
  /// and notes the ones the user removed. Returns whether the diary changed.
  Future<bool> reconcile() async =>
      await withTrackedDayLockOnProfile(() async {
        var changed = false;
        for (final session in await _workouts.getSessions()) {
          if (session.isFinished) changed = await _update(session) || changed;
        }
        return changed;
      }) ??
      false;

  /// [reconcile] for one session, right after it was finished.
  Future<bool> link(String sessionId, {ProfileStamp? startedOn}) async =>
      await withTrackedDayLockOnProfile(() async {
        final session = await _workouts.getSession(sessionId);
        return session != null && await _update(session);
      }, startedOn: startedOn) ??
      false;

  /// Stores [session], a finished workout the user corrected. Its activity
  /// follows, unless the user changed or removed that in the diary.
  Future<void> correct(
    WorkoutSession session, {
    ProfileStamp? startedOn,
  }) async {
    final done = await withTrackedDayLockOnProfile(() async {
      final before = await _workouts.getSession(session.id);
      final now = session.copyWith(link: before?.link);
      final activity = before == null || before.link != ActivityLink.linked
          ? null
          : await _find(activityIdOf(session.id));
      final isSame =
          before != null &&
          before.start == now.start &&
          before.end == now.end &&
          (await _activityFor(before.effort)).code ==
              (await _activityFor(now.effort)).code;
      if (activity == null ||
          isSame ||
          activity.duration != before!.minutes ||
          activity.date != before.start) {
        await _workouts.saveSession(now);
        return true;
      }
      // Pending until it is written, for [reconcile] to make up for a crash.
      await _workouts.saveSession(now.copyWith(link: ActivityLink.pending));
      await _remove(activity);
      await _write(now);
      await _setLink(now, ActivityLink.linked);
      return true;
    }, startedOn: startedOn);
    if (done == null) throw StateError('The profile changed meanwhile');
  }

  /// Deletes a workout and takes its activity out of the diary.
  Future<void> deleteBoth(String sessionId, {ProfileStamp? startedOn}) async {
    final done = await withTrackedDayLockOnProfile(() async {
      final activity = await _find(activityIdOf(sessionId));
      await _workouts.deleteSession(sessionId);
      if (activity != null) await _remove(activity);
      return true;
    }, startedOn: startedOn);
    if (done == null) throw StateError('The profile changed meanwhile');
  }

  /// Only inside the lock.
  Future<bool> _update(WorkoutSession session) async {
    if (session.link != ActivityLink.pending &&
        session.link != ActivityLink.linked) {
      return false;
    }
    final exists = await _find(activityIdOf(session.id)) != null;
    if (session.link == ActivityLink.linked) {
      if (!exists) await _setLink(session, ActivityLink.unlinkedByUser);
      return false;
    }
    if (!exists) await _write(session);
    await _setLink(session, ActivityLink.linked);
    return !exists;
  }

  Future<void> _write(WorkoutSession session) async {
    final config = await _getConfig.getConfig();
    final activity = await _activityFor(session.effort);
    await _logActivity.logActivity(
      UserActivityEntity(
        activityIdOf(session.id),
        session.minutes,
        METCalc.getTotalBurnedKcal(
          await _getUser.getUserData(),
          activity,
          session.minutes,
        ),
        session.start,
        activity,
      ),
      day: DateTime.parse(
        DayBoundaryCalc.dayKeyOf(
          session.start,
          config.dayStartOffsetTotalMinutes,
        ),
      ),
    );
  }

  Future<void> _setLink(WorkoutSession session, ActivityLink link) =>
      _workouts.saveSession(session.copyWith(link: link));

  Future<UserActivityEntity?> _find(String id) async {
    final dbo = (await _activities.getAllUserActivityDBO()).firstWhereOrNull(
      (activity) => activity.id == id,
    );
    return dbo == null ? null : UserActivityEntity.fromUserActivityDBO(dbo);
  }

  /// The activity imported from a health store that is probably the same
  /// workout as [session], while both are in the diary.
  Future<UserActivityEntity?> importedTwin(WorkoutSession session) async =>
      await withTrackedDayLockOnProfile<UserActivityEntity?>(() async {
        final end = session.end;
        if (end == null || session.link != ActivityLink.linked) return null;
        if (await _find(activityIdOf(session.id)) == null) return null;
        for (final dbo in await _activities.getAllUserActivityDBO()) {
          if (dbo.externalId == null) continue;
          final importedEnd = dbo.date.add(
            Duration(seconds: (dbo.duration * 60).round()),
          );
          if (dbo.date.isBefore(end) && importedEnd.isAfter(session.start)) {
            return UserActivityEntity.fromUserActivityDBO(dbo);
          }
        }
        return null;
      });

  /// Takes one of two entries for the same workout out of the diary, because
  /// the user chose so. The session itself always stays.
  Future<bool> resolveTwin(
    WorkoutSession session,
    UserActivityEntity imported,
    KeepActivity keep, {
    ProfileStamp? startedOn,
  }) async =>
      await withTrackedDayLockOnProfile(() async {
        final remove = switch (keep) {
          KeepActivity.workout => await _find(imported.id),
          KeepActivity.imported => await _find(activityIdOf(session.id)),
        };
        if (keep == KeepActivity.imported) {
          await _setLink(session, ActivityLink.unlinkedByUser);
        }
        if (remove == null) return false;
        await _remove(remove);
        return true;
      }, startedOn: startedOn) ??
      false;

  /// The same steps as upstream's Diary, for the day the activity is on.
  Future<void> _remove(UserActivityEntity activity) async {
    final config = await _getConfig.getConfig();
    final day = DateTime.parse(
      DayBoundaryCalc.dayKeyOf(
        activity.date,
        config.dayStartOffsetTotalMinutes,
        clockReading: activity.externalId != null,
      ),
    );
    final kcal = activity.burnedKcal;
    await _deleteActivity.deleteUserActivity(activity);
    if (!await _addTrackedDay.hasTrackedDay(day)) {
      _log.warning('An activity without a day was removed');
      return;
    }
    await _addTrackedDay.reduceDayCalorieGoal(day, kcal);
    await _addTrackedDay.reduceDayMacroGoals(
      day,
      carbsAmount: MacroCalc.getTotalCarbsGoal(kcal),
      fatAmount: MacroCalc.getTotalFatsGoal(kcal),
      proteinAmount: MacroCalc.getTotalProteinsGoal(kcal),
    );
  }
}
