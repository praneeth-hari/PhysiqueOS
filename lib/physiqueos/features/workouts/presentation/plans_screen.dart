// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout_plan.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_history_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_picture.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Workout plans to copy into the user's routines.
class PlansScreen extends StatefulWidget {
  const PlansScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const PlansScreen()));

  @override
  State<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends State<PlansScreen> {
  final _stamp = ProfileStamp.now();
  bool _adding = false;

  static Iterable<PlanDay> _daysOf(WorkoutPlan plan) =>
      PlanDay.values.where((day) => day.plan == plan);

  static Future<Set<String>> _routineIds() async => {
    for (final routine in await locator<WorkoutRepository>().getRoutines())
      routine.id,
  };

  /// Leaves a routine the plan made before as the user has changed it.
  Future<void> _add(WorkoutPlan plan, Future<void> Function() reload) async {
    if (_adding) return;
    _adding = true;
    final l10n = physiqueStringsOf(context);
    await saveOrTell(context, () async {
      final there = await _routineIds();
      for (final day in _daysOf(plan)) {
        if (there.contains(day.routineId)) continue;
        await locator<WorkoutRepository>().saveRoutine(
          Routine(
            id: day.routineId,
            name: day.label(l10n),
            exercises: day.exercises,
          ),
          startedOn: _stamp,
        );
      }
    });
    await reload();
    _adding = false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.gymPlans)),
      body: SafeArea(
        child: LoadOrRetry(
          load: _routineIds,
          builder: (context, routineIds, reload) => ListView(
            padding: const EdgeInsets.all(Dimens.spacing16),
            children: [
              Text(l10n.gymPlansHelp),
              for (final plan in WorkoutPlan.values)
                Padding(
                  padding: const EdgeInsets.only(top: Dimens.spacing16),
                  child: _card(context, l10n, plan, routineIds, reload),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(
    BuildContext context,
    PhysiqueStrings l10n,
    WorkoutPlan plan,
    Set<String> routineIds,
    Future<void> Function() reload,
  ) {
    final (name, help) = plan.texts(l10n);
    final added = _daysOf(
      plan,
    ).every((day) => routineIds.contains(day.routineId));
    return AppCard(
      padding: const EdgeInsets.all(Dimens.spacing12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(name, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: Dimens.spacing4),
          Text(help),
          for (final day in _daysOf(plan))
            Semantics(
              identifier: day.routineId,
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                shape: const Border(),
                title: Text(day.label(l10n)),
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
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Semantics(
              identifier: 'plan-add-${plan.name}',
              child: FilledButton.tonalIcon(
                icon: Icon(added ? Icons.check_rounded : Icons.add_rounded),
                label: Text(added ? l10n.gymPlanAdded : l10n.gymPlanAdd),
                onPressed: added ? null : () => _add(plan, reload),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _sets(PhysiqueStrings l10n, SessionExercise planned) {
    final sets = planned.sets.length;
    final count = planned.sets.first.count!;
    return planned.exercise.kind == ExerciseKind.timed
        ? l10n.gymPlanSetsTimed(sets, count)
        : l10n.gymPlanSets(sets, count);
  }
}

extension on WorkoutPlan {
  (String name, String help) texts(PhysiqueStrings l10n) => switch (this) {
    WorkoutPlan.fullBody => (l10n.gymPlanFullBody, l10n.gymPlanFullBodyHelp),
    WorkoutPlan.upperLower => (
      l10n.gymPlanUpperLower,
      l10n.gymPlanUpperLowerHelp,
    ),
    WorkoutPlan.pushPullLegs => (
      l10n.gymPlanPushPullLegs,
      l10n.gymPlanPushPullLegsHelp,
    ),
    WorkoutPlan.noEquipment => (
      l10n.gymPlanNoEquipment,
      l10n.gymPlanNoEquipmentHelp,
    ),
  };
}

extension on PlanDay {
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
    PlanDay.home => l10n.gymPlanDayHome,
  };
}
