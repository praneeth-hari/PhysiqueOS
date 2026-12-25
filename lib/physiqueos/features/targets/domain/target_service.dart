// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/data/repository/tracked_day_repository.dart';
import 'package:opennutritracker/core/data/repository/user_activity_repository.dart';
import 'package:opennutritracker/core/data/repository/user_repository.dart';
import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/domain/entity/tracked_day_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_entity.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/features/targets/data/target_repository.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_calculator.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_snapshot.dart';

/// Decides whether PhysiqueOS targets apply, for the three goal use cases it
/// replaces.
class TargetService {
  static final _log = Logger('TargetService');

  final TargetRepository _targets;
  final UserRepository _users;
  final ConfigRepository _configs;
  final UserActivityRepository _activities;
  final TrackedDayRepository _trackedDays;

  const TargetService(
    this._targets,
    this._users,
    this._configs,
    this._activities,
    this._trackedDays,
  );

  /// Runs [operation] under upstream's tracked-day lock when the active
  /// profile has targets of its own. Null means "not handled, do what
  /// upstream does": targets are off, a profile switch is under way, or
  /// [operation] returned null itself.
  ///
  /// [startedOn] is for a user's action: it must not land in another profile
  /// than the one they were looking at.
  Future<T?> whenActive<T extends Object>(
    Future<T?> Function(ActiveTargets targets) operation, {
    ProfileStamp? startedOn,
  }) => withTrackedDayLockOnProfile<T?>(() async {
    final TargetProfile? profile;
    try {
      profile = await _targets.getProfile();
    } on Object catch (e, stack) {
      // Without PhysiqueOS's storage the app still has upstream's goals.
      _log.severe('Could not read the targets', e, stack);
      return null;
    }
    if (profile == null || profile.followsUpstream) return null;
    return operation(
      ActiveTargets._(this, profile, await _configs.getConfig()),
    );
  }, startedOn: startedOn);

  /// Today and the day types to choose from, or null while the user has no
  /// targets.
  Future<TargetToday?> today() => whenActive<TargetToday>((targets) async {
    final key = targets.todayKey;
    return (
      day: DateTime.parse(key),
      types: targets.types,
      type: await targets.upstreamDay(key) == null
          ? targets.offered(await targets.dayTypeOf(key))
          : null,
    );
  });

  /// The goals a [day] to come starts with, before any activity. Null while
  /// the user has no targets.
  Future<BaseTargets?> baseOn(DateTime day) => whenActive<BaseTargets>(
    (targets) async =>
        targets.baseFor(await targets.dayTypeOf(targets.keyOf(day))),
  );

  /// The most recent [limit] days that can be given a type, newest first,
  /// today included. Null while the user has no targets.
  Future<TargetDays?> recentDays({int limit = 90}) =>
      whenActive<TargetDays>((targets) async {
        final today = targets.todayKey;
        final keys = {
          today,
          for (final row in await _trackedDays.getAllTrackedDaysDBO())
            targets.keyOf(row.day),
        }.sorted((a, b) => b.compareTo(a)).take(limit);
        final user = await _users.getUserData();
        return (
          today: DateTime.parse(today),
          base: {
            for (final type in targets.types)
              type: await targets.baseFor(type, user: user),
          },
          days: [
            for (final key in keys)
              if (!await targets.isBeforeCutOver(key)) await targets.dayOf(key),
          ],
        );
      });

  /// Where today's goal comes from, or null when it is upstream's
  /// calculation.
  Future<TodayGoal?> explainToday() => whenActive<TodayGoal>((targets) async {
    final today = targets.todayKey;
    final upstream = await targets.upstreamDay(today);
    if (upstream != null) {
      return switch (upstream.row) {
        final row? => KeptGoal(row),
        null => null,
      };
    }
    final user = await _users.getUserData();
    final type = await targets.dayTypeOf(today);
    return OwnTargetsGoal(
      dayType: type,
      targets: targets._profile.targetsFor(type),
      base: await targets.baseFor(type, user: user),
      burned: await targets.burnedOn(today),
      weightKg: user.weightKG,
    );
  });

  /// Gives every day upstream created a snapshot of its goals, once the lock
  /// is free. Safe to repeat: a day that has a snapshot keeps it.
  Future<void> captureUpstreamDays() async {
    try {
      // The lock first: only then is it certain which profile is active.
      await withTrackedDayLock(
        () => whenActive<bool>((targets) async {
          await targets.captureUpstreamDays();
          return true;
        }),
      );
    } on Object catch (e, stack) {
      _log.warning('Could not capture the days upstream created', e, stack);
    }
  }

  /// Drops the snapshot of [day], whose goals upstream has just replaced.
  Future<void> forgetSnapshot(DateTime day) async {
    final config = await _configs.getConfig();
    try {
      await _targets.deleteSnapshot(
        DayBoundaryCalc.dayKeyOf(day, config.dayStartOffsetTotalMinutes),
      );
    } on Object catch (e, stack) {
      _log.severe('Could not drop a snapshot', e, stack);
    }
  }
}

/// Null `type`: today keeps a goal that did not come from the targets.
typedef TargetToday = ({
  DateTime day,
  List<TargetDayType> types,
  TargetDayType? type,
});

/// `base` holds what each type gives before activity, from today's settings.
typedef TargetDays = ({
  DateTime today,
  Map<TargetDayType, BaseTargets> base,
  List<TargetDay> days,
});

/// Null `kcalGoal`: nothing is logged on the day yet. Null `type`: its goal
/// did not come from the targets.
typedef TargetDay = ({DateTime day, double? kcalGoal, TargetDayType? type});

/// What [TargetService.explainToday] found.
sealed class TodayGoal {
  const TodayGoal();
}

/// Today's goal is the user's own target plus [burned].
class OwnTargetsGoal extends TodayGoal {
  final TargetDayType dayType;
  final DayTargets targets;
  final BaseTargets base;
  final double burned;
  final double weightKg;

  const OwnTargetsGoal({
    required this.dayType,
    required this.targets,
    required this.base,
    required this.burned,
    required this.weightKg,
  });
}

/// The user has targets, but [day] was started without them and keeps the
/// goal it was given.
class KeptGoal extends TodayGoal {
  final TrackedDayEntity day;

  const KeptGoal(this.day);
}

/// The active profile's targets. Only valid inside [TargetService.whenActive].
///
/// Days are named by the key of their upstream row, `yyyy-MM-dd`.
class ActiveTargets {
  final TargetService _service;
  final TargetProfile _profile;
  final ConfigEntity _config;

  const ActiveTargets._(this._service, this._profile, this._config);

  String keyOf(DateTime day) =>
      DayBoundaryCalc.dayKeyOf(day, _config.dayStartOffsetTotalMinutes);

  String get todayKey => keyOf(
    DayBoundaryCalc.currentLogicalDayLabel(
      _config.dayStartOffsetHours,
      _config.dayStartOffsetMinutes,
    ),
  );

  /// True for a day PhysiqueOS never touches: before it was first run.
  Future<bool> isBeforeCutOver(String key) async {
    final targets = _service._targets;
    var cutOver = await targets.getCutOverDay();
    if (cutOver == null) {
      // Startup could not record it.
      await targets.recordCutOverDay();
      cutOver = await targets.getCutOverDay();
    }
    return cutOver == null || DateTime.parse(key).isBefore(cutOver);
  }

  /// Null when PhysiqueOS sets the goals of [key]. Otherwise they are
  /// upstream's: the day is out of reach, or its row exists and PhysiqueOS did
  /// not set it. `row` is that row, if there is one.
  Future<({TrackedDayEntity? row})?> upstreamDay(String key) async {
    final snapshot = await _service._targets.getSnapshot(key);
    if (snapshot != null && snapshot.baseKnown) return null;
    final row = await _service._trackedDays.getTrackedDay(DateTime.parse(key));
    if (row == null && !await isBeforeCutOver(key)) return null;
    return (row: row);
  }

  /// The types that have targets of their own.
  List<TargetDayType> get types => [
    TargetDayType.standard,
    if (_profile.training != null) TargetDayType.training,
    if (_profile.rest != null) TargetDayType.rest,
  ];

  /// A type without targets of its own uses the standard ones.
  TargetDayType offered(TargetDayType type) =>
      types.contains(type) ? type : TargetDayType.standard;

  /// What the list of days shows for [key]: its goal as stored.
  Future<TargetDay> dayOf(String key) async {
    final day = DateTime.parse(key);
    final row = await _service._trackedDays.getTrackedDay(day);
    if (row == null) {
      return (day: day, kcalGoal: null, type: offered(await dayTypeOf(key)));
    }
    final snapshot = await _service._targets.getSnapshot(key);
    // A CSV import replaces the row and leaves the snapshot, which then says
    // nothing about the goal the day has now.
    final matches =
        snapshot != null &&
        snapshot.baseKnown &&
        (row.calorieGoal - await burnedOn(key) - snapshot.kcal).abs() < 1;
    return (
      day: day,
      kcalGoal: row.calorieGoal,
      type: matches ? snapshot.dayType : null,
    );
  }

  Future<void> markDay(String key, TargetDayType type) =>
      _service._targets.saveDayMark(key, type);

  /// The type [key] was given when it was created, else the one the user
  /// marked it with, else its scheduled one.
  Future<TargetDayType> dayTypeOf(String key) async =>
      (await _service._targets.getSnapshot(key))?.dayType ??
      await _service._targets.getDayMark(key) ??
      _profile.scheduledTypeOf(DateTime.parse(key));

  /// The goals of a day of [type] before activity, from today's settings and
  /// weight.
  Future<BaseTargets> baseFor(TargetDayType type, {UserEntity? user}) async =>
      TargetCalculator.baseTargets(
        _profile.targetsFor(type),
        user: user ?? await _service._users.getUserData(),
        config: _config,
      );

  /// The energy burned by the activities listed on [key].
  Future<double> burnedOn(String key) async =>
      (await _service._activities.getAllUserActivityByDate(
        DateTime.parse(key),
        dayStartOffsetHours: _config.dayStartOffsetHours,
        dayStartOffsetMinutes: _config.dayStartOffsetMinutes,
      )).map((activity) => activity.burnedKcal).sum;

  Future<void> saveSnapshot(String key, TargetSnapshot snapshot) =>
      _service._targets.saveSnapshot(key, snapshot);

  /// Copies the goals of a day upstream created, before something changes
  /// them. Does nothing for a day without a row, with a snapshot, or before
  /// the cut-over. Never modifies the row.
  Future<void> captureUpstreamDay(String key) async {
    if (await isBeforeCutOver(key)) return;
    if (await _service._targets.getSnapshot(key) != null) return;
    final row = await _service._trackedDays.getTrackedDay(DateTime.parse(key));
    if (row != null) await saveSnapshot(key, TargetSnapshot.ofUpstream(row));
  }

  /// [captureUpstreamDay] for every day there is.
  Future<void> captureUpstreamDays() async {
    final captured = await _service._targets.getSnapshots();
    for (final row in await _service._trackedDays.getAllTrackedDaysDBO()) {
      final key = keyOf(row.day);
      if (!captured.containsKey(key)) await captureUpstreamDay(key);
    }
  }
}
