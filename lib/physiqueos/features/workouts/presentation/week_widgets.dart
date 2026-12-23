// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_plan.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_week.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

extension WorkoutStateLabel on WorkoutState {
  String label(PhysiqueStrings l10n) => switch (this) {
    WorkoutState.done => l10n.weekDone,
    WorkoutState.missed => l10n.weekMissed,
    WorkoutState.skipped => l10n.weekSkipped,
    WorkoutState.planned => l10n.weekPlanned,
  };

  IconData get icon => switch (this) {
    WorkoutState.done => Icons.check_circle_rounded,
    WorkoutState.missed => Icons.error_outline_rounded,
    WorkoutState.skipped => Icons.remove_circle_outline_rounded,
    WorkoutState.planned => Icons.circle_outlined,
  };
}

/// "Wednesday"
String weekdayName(BuildContext context, DateTime day) => DateFormat.EEEE(
  Localizations.localeOf(context).toLanguageTag(),
).format(day);

/// "Wed" of 1 for Monday
String weekdayShort(BuildContext context, int weekday) => DateFormat.E(
  Localizations.localeOf(context).toLanguageTag(),
).format(DateTime(2024, 1, weekday));

/// "You missed Push A on Monday."
String describeMissed(BuildContext context, List<WeekWorkout> missed) {
  final l10n = physiqueStringsOf(context);
  return missed.length == 1
      ? l10n.weekMissedOne(
          missed.single.routine.name,
          weekdayName(context, missed.single.day),
        )
      : l10n.weekMissedMany(missed.length);
}

/// A day of a week and what is on it.
class WeekRow extends StatelessWidget {
  final int weekday;
  final String title;
  final String? detail;
  final IconData? icon;
  final bool isStrong;
  final Widget? trailing;

  const WeekRow({
    super.key,
    required this.weekday,
    required this.title,
    this.detail,
    this.icon,
    this.isStrong = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final weight = isStrong ? FontWeight.w700 : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Dimens.spacing4),
      child: Row(
        spacing: Dimens.spacing8,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              weekdayShort(context, weekday),
              style: TextStyle(color: muted, fontWeight: weight),
            ),
          ),
          Expanded(
            flex: 9,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: weight)),
                if (detail case final detail?)
                  Text(
                    detail,
                    style: theme.textTheme.bodySmall?.copyWith(color: muted),
                  ),
              ],
            ),
          ),
          ?trailing,
          // Also without one, so all rows line up.
          SizedBox.square(
            dimension: 20,
            child: icon == null
                ? null
                : Icon(
                    icon,
                    size: 20,
                    color: isStrong ? theme.colorScheme.onSurface : muted,
                  ),
          ),
        ],
      ),
    );
  }
}

/// The week from Monday to Sunday, rest days too.
class WeekList extends StatelessWidget {
  final TrainingWeek week;

  /// Starts today's workout. Null while one is running.
  final ValueChanged<WeekWorkout>? onStart;

  const WeekList({super.key, required this.week, this.onStart});

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Column(
      children: [
        for (var weekday = 1; weekday <= 7; weekday++)
          ..._day(context, l10n, addDays(week.monday, weekday - 1)),
      ],
    );
  }

  List<Widget> _day(BuildContext context, PhysiqueStrings l10n, DateTime day) {
    final isToday = day == week.today;
    final workouts = [
      for (final workout in week.workouts)
        if (workout.day == day) workout,
    ];
    if (workouts.isEmpty) {
      return [
        WeekRow(
          weekday: day.weekday,
          title: l10n.weekRest,
          detail: isToday ? l10n.weekToday : null,
        ),
      ];
    }
    return [
      for (final workout in workouts)
        WeekRow(
          weekday: day.weekday,
          title: workout.routine.name,
          detail: isToday && workout.state == WorkoutState.planned
              ? l10n.weekToday
              : workout.state.label(l10n),
          icon: workout.state.icon,
          isStrong: isToday || workout.state == WorkoutState.missed,
          trailing: onStart == null || workout != week.dueToday
              ? null
              : Semantics(
                  identifier: 'week-start',
                  child: IconButton.filled(
                    tooltip: l10n.gymRoutineStart,
                    icon: const Icon(Icons.play_arrow_rounded),
                    onPressed: () => onStart!(workout),
                  ),
                ),
        ),
    ];
  }
}
