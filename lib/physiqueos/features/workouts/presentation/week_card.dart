// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_week.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/plan_week_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/week_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/week_widgets.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The week on the Gym tab, or the way to plan one.
class WeekCard extends StatelessWidget {
  final TrainingWeek? week;
  final ValueChanged<Routine>? onStart;

  const WeekCard({super.key, required this.week, required this.onStart});

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final week = this.week;
    if (week == null) {
      return AppCard(
        child: Semantics(
          identifier: 'week-plan',
          child: ListTile(
            leading: const Icon(Icons.calendar_month_rounded),
            title: Text(l10n.weekPlan),
            subtitle: Text(l10n.weekPlanHelp),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => PlanWeekScreen.open(context),
          ),
        ),
      );
    }
    final missed = week.missed;
    return Semantics(
      identifier: 'week-open',
      child: AppCard(
        padding: const EdgeInsets.all(Dimens.spacing16),
        onTap: () => WeekScreen.open(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WeekList(
              week: week,
              onStart: onStart == null
                  ? null
                  : (workout) => onStart!(workout.routine),
            ),
            if (missed.isNotEmpty) ...[
              const SizedBox(height: Dimens.spacing8),
              Text(describeMissed(context, missed)),
              const SizedBox(height: Dimens.spacing8),
              Semantics(
                identifier: 'week-see',
                child: FilledButton(
                  onPressed: () => WeekScreen.open(context),
                  child: Text(l10n.weekSee),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
