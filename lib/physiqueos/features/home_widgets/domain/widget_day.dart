// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:math' as math;
import 'dart:ui' show Locale;

import 'package:collection/collection.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/core/utils/calc/unit_calc.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/features/recap/domain/weekly_recap.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_plan.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_week.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Eaten, of the day's goal.
typedef OfGoal = ({double eaten, double goal});

typedef FoodOfDay = ({OfGoal kcal, OfGoal protein, OfGoal carbs, OfGoal fat});

/// Words and numbers for the widgets, in the app's language. Android draws
/// them as they are, so a widget says the same as the app.
class WidgetWords {
  final S s;
  final PhysiqueStrings l10n;
  final String language;
  final bool usesKilojoules;

  WidgetWords({
    required this.s,
    required this.l10n,
    required Locale locale,
    this.usesKilojoules = false,
  }) : language = DateFormat.localeExists(locale.toLanguageTag())
           ? locale.toLanguageTag()
           : 'en';

  /// The numbers and names of the card on Today.
  Map<String, Object?> food(FoodOfDay food) {
    final (:eaten, :goal) = food.kcal;
    final left = goal - eaten;
    final isOver = left < 0;
    final number = NumberFormat.decimalPattern(language);
    String energy(double kcal) => number.format(
      (usesKilojoules ? UnitCalc.kcalToKj(kcal) : kcal).round(),
    );
    return {
      'left': energy(isOver ? -left : math.min(left, goal)),
      'label': switch ((usesKilojoules, isOver)) {
        (true, true) => '${s.kjLabel} ${s.energyTooMuchLabel}',
        (true, false) => '${s.kjLabel} ${s.energyLeftLabel}',
        (false, true) => s.kcalTooMuchLabel,
        (false, false) => s.kcalLeftLabel,
      },
      'eaten': l10n.todayEaten(
        energy(eaten),
        '${energy(goal)} ${usesKilojoules ? s.kjLabel : s.kcalLabel}',
      ),
      'share': _share(food.kcal),
      'isOver': isOver,
      'macros': [
        for (final (name, macro) in [
          (s.proteinLabel, food.protein),
          (s.carbsLabel, food.carbs),
          (s.fatLabel, food.fat),
        ])
          {
            'name': name,
            'amount': l10n.todayMacro(
              '${macro.eaten.toInt()}',
              '${macro.goal.toInt()}',
            ),
            'share': _share(macro),
          },
      ],
    };
  }

  static double _share(OfGoal of) =>
      of.goal <= 0 ? 0 : (of.eaten / of.goal * 1000).round() / 1000;

  /// What to train on the day of [week], as the top of Today has it.
  /// [next] is the first workout after this week's last one.
  Map<String, Object?> workout({
    required TrainingWeek? week,
    WeekWorkout? next,
    WorkoutSession? running,
    WorkoutSession? doneToday,
  }) {
    final days = week == null ? const <Object?>[] : _daysOf(week);
    if (running != null) {
      final sets = [
        for (final exercise in running.exercises)
          ...exercise.sets.where((set) => !set.isWarmUp),
      ];
      return {
        'label': l10n.gymRunning(DateFormat.jm(language).format(running.start)),
        'title': running.name,
        'detail': sets.isEmpty
            ? ''
            : l10n.todaySetsDone(
                sets.where((set) => set.isDone).length,
                sets.length,
              ),
        'button': l10n.todayResume,
        'canStart': true,
        'week': days,
      };
    }
    if (week == null) {
      return {
        'label': doneToday == null ? l10n.gymWorkout : l10n.weekDone,
        'title': doneToday?.name ?? l10n.weekPlan,
        'detail': '',
        'isDone': doneToday != null,
        'button': l10n.todayPlan,
      };
    }
    if (week.dueToday case final due?) {
      final exercises = due.routine.exercises;
      final sets = exercises.expand((exercise) => exercise.sets).length;
      return {
        'label': l10n.weekToday,
        'title': due.routine.name,
        'detail': [
          '${exercises.length} ${l10n.todayExercisesLabel(exercises.length)}',
          if (sets > 0) l10n.gymSets(sets),
        ].join(', '),
        'button': l10n.todayStart,
        'canStart': true,
        'week': days,
      };
    }
    final done = week.workouts.firstWhereOrNull(
      (workout) =>
          workout.state == WorkoutState.done && workout.day == week.today,
    );
    final after =
        week.workouts.firstWhereOrNull(
          (workout) =>
              workout.state == WorkoutState.planned &&
              workout.day.isAfter(week.today),
        ) ??
        next;
    return {
      'label': done == null ? l10n.weekToday : l10n.weekDone,
      'title': done?.routine.name ?? l10n.weekRest,
      'detail': after == null
          ? ''
          : l10n.todayNext(
              DateFormat.E(language).format(after.day),
              after.routine.name,
            ),
      'isDone': done != null,
      'week': days,
    };
  }

  /// Monday to Sunday, each with the first letter of its name.
  List<Map<String, Object?>> _daysOf(TrainingWeek week) => [
    for (var index = 0; index < 7; index++)
      _dayOf(week, addDays(week.monday, index)),
  ];

  Map<String, Object?> _dayOf(TrainingWeek week, DateTime day) {
    final states = {
      for (final workout in week.workouts)
        if (workout.day == day) workout.state,
    };
    return {
      'letter': DateFormat('EEEEE', language).format(day),
      'state': switch (states) {
        _ when states.contains(WorkoutState.done) => 'done',
        _ when states.contains(WorkoutState.planned) => 'planned',
        _ when states.contains(WorkoutState.missed) => 'missed',
        _ => 'rest',
      },
      'isToday': day == week.today,
    };
  }
}

/// The Monday after [day].
DateTime nextMonday(DateTime day) => addDays(mondayOf(day), 7);
