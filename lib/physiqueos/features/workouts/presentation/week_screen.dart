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
import 'package:opennutritracker/physiqueos/features/workouts/data/training_week_loader.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_plan.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_week.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/week_planner.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/plan_week_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/week_widgets.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The week, and after a missed workout a suggestion for the rest of it.
/// Nothing moves until the user takes it.
class WeekScreen extends StatefulWidget {
  const WeekScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(
    context,
  ).push(TrainingRoute<void>(builder: (_) => const WeekScreen()));

  @override
  State<WeekScreen> createState() => _WeekScreenState();
}

class _WeekScreenState extends State<WeekScreen> {
  final _stamp = ProfileStamp.now();
  bool _busy = false;

  Future<({TrainingWeek? week})> _load() async =>
      (week: await loadTrainingWeek());

  /// Writes [change], or goes back to the plan without one. Not when the day
  /// has changed since [week] was read: it is shown again first.
  Future<void> _save(
    TrainingWeek week,
    WeekChange? change,
    Future<void> Function() reload,
  ) async {
    if (_busy) return;
    _busy = true;
    final messenger = ScaffoldMessenger.of(context);
    final message = physiqueStringsOf(context).weekSaved;
    final saved = await saveOrTell(context, () async {
      if (await loadToday() != week.today) return;
      final workouts = locator<WorkoutRepository>();
      await (change == null
          ? workouts.deleteWeekChange(week.monday, startedOn: _stamp)
          : workouts.saveWeekChange(week.monday, change, startedOn: _stamp));
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    });
    if (saved) await reload();
    _busy = false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.weekTitle),
        actions: [
          Semantics(
            identifier: 'week-edit',
            child: IconButton(
              tooltip: l10n.weekEdit,
              icon: const Icon(Icons.edit_calendar_rounded),
              onPressed: () => PlanWeekScreen.open(context),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: LoadOrRetry(
          load: _load,
          // Also loads again on the way back from the plan.
          refreshOn: locator<HiveDBProvider>(),
          builder: (context, data, reload) {
            final week = data.week;
            if (week == null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(Dimens.spacing24),
                  child: Text(l10n.weekPlanHelp, textAlign: TextAlign.center),
                ),
              );
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                Dimens.spacing16,
                Dimens.spacing8,
                Dimens.spacing16,
                Dimens.spacing24,
              ),
              children: [
                AppCard(
                  padding: const EdgeInsets.all(Dimens.spacing16),
                  child: WeekList(week: week),
                ),
                if (week.workouts.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: Dimens.spacing16),
                    child: Text(l10n.weekEmpty),
                  ),
                if (week.suggestion case final suggestion?)
                  ..._suggestion(context, week, suggestion, reload),
                if (week.isChanged) ...[
                  const SizedBox(height: Dimens.spacing16),
                  Text(l10n.weekChanged),
                  const SizedBox(height: Dimens.spacing8),
                  Semantics(
                    identifier: 'week-undo',
                    child: OutlinedButton(
                      onPressed: () => _save(week, null, reload),
                      child: Text(l10n.weekUndo),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _suggestion(
    BuildContext context,
    TrainingWeek week,
    WeekSuggestion suggestion,
    Future<void> Function() reload,
  ) {
    final l10n = physiqueStringsOf(context);
    final texts = Theme.of(context).textTheme;
    final skipped = suggestion.skipped;
    return [
      const SizedBox(height: Dimens.spacing24),
      Text(describeMissed(context, week.missed), style: texts.titleMedium),
      const SizedBox(height: Dimens.spacing8),
      if (suggestion.movesAny)
        AppCard(
          padding: const EdgeInsets.all(Dimens.spacing16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.weekSuggested, style: texts.titleSmall),
              const SizedBox(height: Dimens.spacing8),
              for (final (:day, :workout) in suggestion.workouts)
                WeekRow(
                  weekday: day.weekday,
                  title: workout.routine.name,
                  detail: day == workout.day
                      ? null
                      : l10n.weekMoved(weekdayName(context, workout.day)),
                  icon: day == workout.day ? null : Icons.swap_vert_rounded,
                  isStrong: day != workout.day,
                ),
            ],
          ),
        )
      else
        Text(l10n.weekNoRoom),
      if (skipped.isNotEmpty) ...[
        const SizedBox(height: Dimens.spacing8),
        Text(
          [
            l10n.weekLeaveOut(skipped.map((w) => w.routine.name).join(', ')),
            if (suggestion.coversSkipped) l10n.weekCovered,
          ].join(' '),
        ),
      ],
      const SizedBox(height: Dimens.spacing8),
      Text(l10n.weekNoDouble),
      const SizedBox(height: Dimens.spacing16),
      if (suggestion.movesAny) ...[
        Semantics(
          identifier: 'week-accept',
          child: FilledButton(
            onPressed: () => _save(week, week.asSuggested, reload),
            child: Text(l10n.weekAccept),
          ),
        ),
        const SizedBox(height: Dimens.spacing8),
      ],
      Semantics(
        identifier: 'week-keep',
        child: OutlinedButton(
          onPressed: () => _save(week, week.withoutMissed, reload),
          child: Text(l10n.weekKeep),
        ),
      ),
      const SizedBox(height: Dimens.spacing4),
      Text(
        l10n.weekKeepHelp,
        textAlign: TextAlign.center,
        style: texts.bodySmall,
      ),
      const SizedBox(height: Dimens.spacing16),
      Text(l10n.weekRules, style: texts.bodySmall),
    ];
  }
}
