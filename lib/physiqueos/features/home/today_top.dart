// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/usecase/get_profiles_usecase.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/profile/presentation/widgets/profile_avatar.dart';
import 'package:opennutritracker/physiqueos/features/home/today_hero.dart';
import 'package:opennutritracker/physiqueos/features/shell/physique_shell.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/training_week_loader.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_week.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/plan_week_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/start_workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/week_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/week_widgets.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/week_card.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

typedef _Training = ({
  DateTime today,
  TrainingWeek? week,
  WorkoutSession? running,
  TrainedMuscles? Function(Exercise) musclesOf,
});

/// The top of Today (seam S3): the greeting and the day's workout, or the one
/// that is running. Below them what was missed this week.
class TodayTop extends StatefulWidget {
  const TodayTop({super.key});

  @override
  State<TodayTop> createState() => _TodayTopState();
}

class _TodayTopState extends State<TodayTop>
    with AutomaticKeepAliveClientMixin {
  static final _log = Logger('TodayTop');

  final _starter = WorkoutStarter();
  _Training? _training;
  int _reads = 0;

  // Built anew on scrolling back, it would grow and make the page jump.
  @override
  bool get wantKeepAlive => true;

  // Workouts and the week change on screens above Home, so they are read again
  // when Home is on top again.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.isCurrentOf(context) ?? true) _read();
  }

  // Home rebuilds after each of its reloads.
  @override
  void didUpdateWidget(TodayTop oldWidget) {
    super.didUpdateWidget(oldWidget);
    _read();
  }

  Future<void> _read() async {
    final read = ++_reads;
    _Training? training;
    try {
      training = (
        today: await loadToday(),
        week: await loadTrainingWeek(),
        running: (await locator<WorkoutRepository>().getSessions())
            .firstWhereOrNull((session) => !session.isFinished),
        musclesOf: await loadKnownMuscles(),
      );
    } on Object catch (e, stack) {
      _log.warning("Could not read today's training", e, stack);
    }
    if (mounted && read == _reads) setState(() => _training = training);
  }

  void _start(Routine routine) => unawaited(
    _starter.start(
      context,
      name: routine.name,
      exercises: routine.exercises,
      routineId: routine.id,
    ),
  );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = physiqueStringsOf(context);
    final texts = Theme.of(context).textTheme;
    final training = _training;
    final profile = locator<GetProfilesUsecase>().getActiveProfile();
    final name = profile?.name.trim() ?? '';
    final (line, hero) = training == null
        ? (null, null)
        : _heroOf(context, l10n, training);
    final missed = training?.week?.missed ?? const [];
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Dimens.spacing16,
        Dimens.spacing12,
        Dimens.spacing16,
        Dimens.spacing8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Dimens.spacing12,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: Dimens.spacing4,
                  children: [
                    Text(
                      training == null
                          ? ''
                          : DateFormat.MMMMEEEEd(
                              Localizations.localeOf(context).toLanguageTag(),
                            ).format(training.today),
                      style: texts.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Semantics(
                      header: true,
                      child: Text.rich(
                        TextSpan(
                          text: name.isEmpty
                              ? l10n.todayHiThere
                              : l10n.todayHi(name),
                          children: [
                            if (line != null)
                              TextSpan(
                                text: '\n$line',
                                style: TextStyle(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                        // Large as it is, a name would break at more.
                        textScaler: MediaQuery.textScalerOf(
                          context,
                        ).clamp(maxScaleFactor: 1.5),
                        style: texts.headlineLarge?.copyWith(height: 1.13),
                      ),
                    ),
                  ],
                ),
              ),
              if (profile != null)
                Semantics(
                  identifier: 'home-profile',
                  button: true,
                  label: l10n.todayProfile,
                  excludeSemantics: true,
                  onTap: () => PhysiqueShell.open(context, 'nav-you'),
                  child: GestureDetector(
                    onTap: () => PhysiqueShell.open(context, 'nav-you'),
                    child: ProfileAvatar(profile: profile, radius: 24),
                  ),
                ),
            ],
          ),
          if (hero != null) ...[const SizedBox(height: Dimens.spacing16), hero],
          if (missed.isNotEmpty) ...[
            const SizedBox(height: Dimens.spacing8),
            AppCard(
              child: Semantics(
                identifier: 'home-missed',
                child: ListTile(
                  leading: const Icon(Icons.calendar_month_rounded),
                  title: Text(describeMissed(context, missed)),
                  subtitle: Text(l10n.weekSee),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => WeekScreen.open(context),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Null for a workout without a set yet.
  static String? _setsDone(PhysiqueStrings l10n, WorkoutSession session) {
    final sets = [
      for (final exercise in session.exercises)
        ...exercise.sets.where((set) => !set.isWarmUp),
    ];
    if (sets.isEmpty) return null;
    return l10n.todaySetsDone(
      sets.where((set) => set.isDone).length,
      sets.length,
    );
  }

  /// What to say about the day, and the card that says more.
  (String, Widget) _heroOf(
    BuildContext context,
    PhysiqueStrings l10n,
    _Training training,
  ) {
    final (:today, :week, :running, :musclesOf) = training;
    void openWeek() => WeekScreen.open(context);
    if (running != null) {
      void resume() => WorkoutScreen.open(context, running);
      return (
        l10n.todayRunning,
        TodayHero(
          id: 'home-workout-resume',
          title: running.name,
          detail: [
            l10n.gymRunning(
              TimeOfDay.fromDateTime(running.start).format(context),
            ),
            _setsDone(l10n, running),
          ].nonNulls.join('\n'),
          muscles: setsPerMuscle(running.exercises, musclesOf),
          onTap: resume,
          onStart: resume,
          startLabel: l10n.todayResume,
        ),
      );
    }
    if (week == null) {
      return (
        l10n.todayReady,
        TodayHero(
          id: 'home-week-plan',
          title: l10n.weekPlan,
          detail: l10n.weekPlanHelp,
          onTap: () => PlanWeekScreen.open(context),
          onStart: () => PlanWeekScreen.open(context),
          startLabel: l10n.todayPlan,
        ),
      );
    }
    if (week.dueToday case final due?) {
      return (
        l10n.todayReady,
        TodayHero(
          id: 'home-week',
          title: due.routine.name,
          exercises: due.routine.exercises,
          muscles: setsPerMuscle(due.routine.exercises, musclesOf),
          onTap: openWeek,
          onStart: () => _start(due.routine),
          startLabel: l10n.todayStart,
        ),
      );
    }
    final next = week.workouts.firstWhereOrNull(
      (workout) =>
          workout.state == WorkoutState.planned && workout.day.isAfter(today),
    );
    final afterwards = next == null
        ? l10n.todayWeekOver
        : l10n.todayNext(weekdayName(context, next.day), next.routine.name);
    final done = week.workouts.firstWhereOrNull(
      (workout) => workout.state == WorkoutState.done && workout.day == today,
    );
    return (
      done == null ? l10n.todayRest : l10n.todayDone,
      TodayHero(
        id: 'home-week',
        title: done?.routine.name ?? l10n.weekRest,
        detail: afterwards,
        muscles: done == null
            ? const {}
            : setsPerMuscle(done.routine.exercises, musclesOf),
        isDone: done != null,
        onTap: openWeek,
      ),
    );
  }
}
