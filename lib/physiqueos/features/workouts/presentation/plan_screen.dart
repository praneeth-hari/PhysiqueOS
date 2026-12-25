// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_look.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout_plan.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_history_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_picture.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/start_workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/body_figure.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/muscle_map.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The three workout splits, by experience, at the top of the Gym tab.
class WorkoutSplits extends StatelessWidget {
  const WorkoutSplits({super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, space) {
      final isWide =
          space.maxWidth >= 300 &&
          MediaQuery.textScalerOf(context).scale(10) <= 11.5;
      final cards = [
        for (final plan in WorkoutPlan.splits)
          _SplitCard(plan: plan, isTall: isWide),
      ];
      return isWide
          ? IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: Dimens.spacing8,
                children: [for (final card in cards) Expanded(child: card)],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Dimens.spacing8,
              children: cards,
            );
    },
  );
}

/// A split with a body, which is dark on every page. The lit muscles tell the
/// three apart: all of the body, the upper days, and the back.
class _SplitCard extends StatelessWidget {
  final WorkoutPlan plan;
  final bool isTall;

  const _SplitCard({required this.plan, required this.isTall});

  static const _bodyHeight = 132.0;

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final texts = Theme.of(
      context,
    ).textTheme.apply(bodyColor: Colors.white, displayColor: Colors.white);
    final align = isTall ? TextAlign.center : TextAlign.start;
    return Semantics(
      identifier: 'gym-split-${plan.name}',
      button: true,
      child: Material(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: PhysiqueOSColors.training.withValues(alpha: 0.25),
          ),
        ),
        child: Ink(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF2A1608), Color(0xFF121011)],
            ),
          ),
          child: InkWell(
            onTap: () => PlanScreen.open(context, plan),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 2,
                children: [
                  if (isTall)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Center(child: _body()),
                    ),
                  Text(
                    plan.label(l10n),
                    textAlign: align,
                    style: texts.titleSmall?.copyWith(height: 1.2),
                  ),
                  Text(
                    plan.level(l10n)!,
                    textAlign: align,
                    style: texts.bodySmall?.copyWith(
                      color: const Color(0xFFCFC9C4),
                    ),
                  ),
                  Text(
                    plan.days(l10n),
                    textAlign: align,
                    style: texts.bodySmall?.copyWith(
                      color: PhysiqueOSColors.training,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body() {
    final days = plan == WorkoutPlan.upperLower
        ? const [PlanDay.upperA, PlanDay.upperB]
        : plan.workouts;
    return ExcludeSemantics(
      child: SizedBox(
        height: _bodyHeight,
        width: _bodyHeight * BodyFigure.size.aspectRatio,
        child: BodyView(
          plan == WorkoutPlan.pushPullLegs ? BodyFigure.back : BodyFigure.front,
          {
            for (final day in days)
              for (final (id, _, _) in day.content)
                for (final muscle in builtInMuscles[id]!.main)
                  muscle: PhysiqueOSColors.training,
          },
        ),
      ),
    );
  }
}

/// A ready-made plan: start one of its workouts, or copy them all into the
/// user's routines.
class PlanScreen extends StatefulWidget {
  final WorkoutPlan plan;

  const PlanScreen({super.key, required this.plan});

  static Future<void> open(BuildContext context, WorkoutPlan plan) =>
      Navigator.of(
        context,
      ).push(TrainingRoute<void>(builder: (_) => PlanScreen(plan: plan)));

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  final _stamp = ProfileStamp.now();
  final _starter = WorkoutStarter();
  bool _adding = false;

  late final _days = widget.plan.workouts;

  static Future<Set<String>> _routineIds() async => {
    for (final routine in await locator<WorkoutRepository>().getRoutines())
      routine.id,
  };

  static Future<({Set<String> routineIds, bool running})> _load() async => (
    routineIds: await _routineIds(),
    running: (await locator<WorkoutRepository>().getSessions()).any(
      (session) => !session.isFinished,
    ),
  );

  Future<void> _add(Future<void> Function() reload) async {
    if (_adding) return;
    _adding = true;
    final l10n = physiqueStringsOf(context);
    await saveOrTell(context, () async {
      await addPlanRoutines(l10n, widget.plan, startedOn: _stamp);
    });
    await reload();
    _adding = false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final theme = Theme.of(context);
    final plan = widget.plan;
    return Scaffold(
      appBar: AppBar(title: Text(plan.label(l10n))),
      body: SafeArea(
        child: LoadOrRetry(
          load: _load,
          // Also loads again on the way back from a workout.
          refreshOn: locator<HiveDBProvider>(),
          builder: (context, data, reload) {
            final added = _days.every(
              (day) => data.routineIds.contains(day.routineId),
            );
            return ListView(
              padding: const EdgeInsets.all(Dimens.spacing16),
              children: [
                Text(
                  [?plan.level(l10n), plan.days(l10n)].join(' · '),
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: Dimens.spacing4),
                Text(plan.help(l10n)),
                const SizedBox(height: Dimens.spacing8),
                Text(
                  plan.week(l10n),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (data.running) ...[
                  const SizedBox(height: Dimens.spacing8),
                  Text(l10n.gymPlanRunning),
                ],
                for (final day in _days)
                  Padding(
                    padding: const EdgeInsets.only(top: Dimens.spacing12),
                    child: _day(context, l10n, day, canStart: !data.running),
                  ),
                const SizedBox(height: Dimens.spacing16),
                Semantics(
                  identifier: 'plan-add-${plan.name}',
                  child: OutlinedButton.icon(
                    icon: Icon(added ? Icons.check_rounded : Icons.add_rounded),
                    label: Text(added ? l10n.gymPlanAdded : l10n.gymPlanAdd),
                    onPressed: added ? null : () => _add(reload),
                  ),
                ),
                const SizedBox(height: Dimens.spacing8),
                Text(
                  l10n.gymPlanAddHelp,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _day(
    BuildContext context,
    PhysiqueStrings l10n,
    PlanDay day, {
    required bool canStart,
  }) => AppCard(
    padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          identifier: day.routineId,
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            shape: const Border(),
            title: Text(
              day.label(l10n),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            subtitle: Text(
              day.exercises.map((e) => e.exercise.name).join(', '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            children: [
              for (final planned in day.exercises)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: ExerciseThumbnail(
                    planned.exercise,
                    otherwise: const Icon(Icons.fitness_center_rounded),
                  ),
                  title: Text(planned.exercise.name),
                  subtitle: Text(_sets(l10n, planned)),
                  onTap: () =>
                      ExerciseHistoryScreen.open(context, planned.exercise),
                ),
            ],
          ),
        ),
        if (canStart)
          Padding(
            padding: const EdgeInsets.only(bottom: Dimens.spacing12),
            child: Semantics(
              identifier: 'plan-start-${day.name}',
              child: FilledButton.icon(
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(l10n.gymRoutineStart),
                onPressed: () => _starter.start(
                  context,
                  name: day.label(l10n),
                  exercises: day.exercises,
                  routineId: day.routineId,
                ),
              ),
            ),
          ),
      ],
    ),
  );

  static String _sets(PhysiqueStrings l10n, SessionExercise planned) {
    final sets = planned.sets.length;
    final count = planned.sets.first.count!;
    return planned.exercise.kind == ExerciseKind.timed
        ? l10n.gymPlanSetsTimed(sets, count)
        : l10n.gymPlanSets(sets, count);
  }
}

/// Copies the plan's workouts into the user's routines. Leaves one it made
/// before as the user has changed it.
Future<void> addPlanRoutines(
  PhysiqueStrings l10n,
  WorkoutPlan plan, {
  ProfileStamp? startedOn,
}) async {
  final workouts = locator<WorkoutRepository>();
  final there = {
    for (final routine in await workouts.getRoutines()) routine.id,
  };
  for (final day in plan.workouts) {
    if (there.contains(day.routineId)) continue;
    await workouts.saveRoutine(
      Routine(
        id: day.routineId,
        name: day.label(l10n),
        exercises: day.exercises,
      ),
      startedOn: startedOn,
    );
  }
}

extension WorkoutPlanLabels on WorkoutPlan {
  String label(PhysiqueStrings l10n) => switch (this) {
    WorkoutPlan.fullBody => l10n.gymPlanFullBody,
    WorkoutPlan.upperLower => l10n.gymPlanUpperLower,
    WorkoutPlan.pushPullLegs => l10n.gymPlanPushPullLegs,
    WorkoutPlan.noEquipment => l10n.gymPlanNoEquipment,
  };

  String? level(PhysiqueStrings l10n) => switch (this) {
    WorkoutPlan.fullBody => l10n.gymLevelBeginner,
    WorkoutPlan.upperLower => l10n.gymLevelIntermediate,
    WorkoutPlan.pushPullLegs => l10n.gymLevelAdvanced,
    WorkoutPlan.noEquipment => null,
  };

  String days(PhysiqueStrings l10n) => l10n.gymPlanDays(weekdays.length);

  String help(PhysiqueStrings l10n) => switch (this) {
    WorkoutPlan.fullBody => l10n.gymPlanFullBodyHelp,
    WorkoutPlan.upperLower => l10n.gymPlanUpperLowerHelp,
    WorkoutPlan.pushPullLegs => l10n.gymPlanPushPullLegsHelp,
    WorkoutPlan.noEquipment => l10n.gymPlanNoEquipmentHelp,
  };

  String week(PhysiqueStrings l10n) => switch (this) {
    WorkoutPlan.fullBody => l10n.gymPlanFullBodyWeek,
    WorkoutPlan.upperLower => l10n.gymPlanUpperLowerWeek,
    WorkoutPlan.pushPullLegs => l10n.gymPlanPushPullLegsWeek,
    WorkoutPlan.noEquipment => l10n.gymPlanNoEquipmentWeek,
  };
}

extension PlanDayLabel on PlanDay {
  String label(PhysiqueStrings l10n) => switch (this) {
    PlanDay.fullBodyA => l10n.gymPlanDayFullBodyA,
    PlanDay.fullBodyB => l10n.gymPlanDayFullBodyB,
    PlanDay.upperA => l10n.gymPlanDayUpperA,
    PlanDay.lowerA => l10n.gymPlanDayLowerA,
    PlanDay.upperB => l10n.gymPlanDayUpperB,
    PlanDay.lowerB => l10n.gymPlanDayLowerB,
    PlanDay.push => l10n.gymPlanDayPush,
    PlanDay.pull => l10n.gymPlanDayPull,
    PlanDay.legs => l10n.gymPlanDayLegs,
    PlanDay.pushB => l10n.gymPlanDayPushB,
    PlanDay.pullB => l10n.gymPlanDayPullB,
    PlanDay.legsB => l10n.gymPlanDayLegsB,
    PlanDay.home => l10n.gymPlanDayHome,
  };
}
