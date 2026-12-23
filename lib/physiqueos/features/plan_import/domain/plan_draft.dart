// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/physiqueos/core/utils/physique_ids.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/domain/exercise_matcher.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/domain/plan_reader.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';

/// What was read from a plan, for the user to check and change.
class PlanDraft {
  final List<WorkoutDraft> workouts;
  final List<MealDraft> meals;

  /// Null when the plan states no calories for a day that can be a goal.
  final DayTargets? goal;

  const PlanDraft({required this.workouts, required this.meals, this.goal});

  factory PlanDraft.of(PlanContent plan, ExerciseMatcher matcher) => PlanDraft(
    workouts: [
      for (final workout in plan.workouts) WorkoutDraft.of(workout, matcher),
    ],
    meals: [for (final meal in plan.meals) MealDraft.of(meal)],
    goal: _goalOf(plan.daily),
  );

  bool get isEmpty => workouts.isEmpty && meals.isEmpty;

  bool get isComplete =>
      workouts.every((day) => day.lifts.every((l) => l.exercise != null)) &&
      meals.every((meal) => meal.kcal != null);

  static DayTargets? _goalOf(PlanNumbers? daily) {
    final kcal = daily?.kcal;
    if (kcal == null) return null;
    final goal = DayTargets(
      kcal: FixedKcal(kcal),
      macros: switch (daily) {
        PlanNumbers(:final protein?, :final carbs?, :final fat?) => GramMacros(
          carbs: carbs,
          fat: fat,
          protein: protein,
        ),
        _ => const PercentMacros(),
      },
    );
    return goal.isValid ? goal : null;
  }
}

class WorkoutDraft {
  final PlanWorkout plan;
  final List<LiftDraft> lifts;

  WorkoutDraft(this.plan, this.lifts);

  factory WorkoutDraft.of(PlanWorkout plan, ExerciseMatcher matcher) =>
      WorkoutDraft(plan, [
        for (final lift in plan.lifts) LiftDraft.of(lift, matcher),
      ]);
}

class LiftDraft {
  final PlanLift plan;

  /// What the plan lets the user choose from, or the one exercise it means.
  final List<Exercise> choices;

  /// Null while the user has to choose.
  final Exercise? exercise;
  final int sets;
  final RepRange? goal;

  const LiftDraft({
    required this.plan,
    required this.choices,
    required this.exercise,
    required this.sets,
    required this.goal,
  });

  factory LiftDraft.of(PlanLift plan, ExerciseMatcher matcher) {
    final found = matcher.find(plan.name);
    final choices = found.isNotEmpty ? found : [?_ownOf(plan)];
    return LiftDraft(
      plan: plan,
      choices: choices,
      exercise: choices.firstOrNull,
      sets: plan.sets,
      goal: switch ((plan.from, plan.to)) {
        (final from?, final to?) => (from: from, to: to),
        _ => null,
      },
    );
  }

  /// An exercise the app does not have, under the plan's name.
  static Exercise? _ownOf(PlanLift plan) {
    final muscle = ExerciseMatcher.muscleOf(plan.name);
    if (muscle == null) return null;
    return Exercise(
      '$_ownPrefix${physiqueId('planExercise', plan.name.toLowerCase())}',
      plan.name,
      muscle,
      plan.isTimed
          ? ExerciseKind.timed
          : plan.isBodyweight || ExerciseMatcher.needsNoWeight(plan.name)
          ? ExerciseKind.bodyweight
          : ExerciseKind.weighted,
    );
  }

  static const _ownPrefix = 'plan-';

  /// Whether the exercise is stored with the plan: the app has none like it.
  bool get isNew => exercise?.id.startsWith(_ownPrefix) ?? false;

  LiftDraft copyWith({
    Exercise? exercise,
    int? sets,
    RepRange? Function()? goal,
  }) => LiftDraft(
    plan: plan,
    choices: choices,
    exercise: exercise ?? this.exercise,
    sets: sets ?? this.sets,
    goal: goal == null ? this.goal : goal(),
  );

  /// Starts at the low end; the plan raises the weight at the high end.
  SessionExercise toSessionExercise() => SessionExercise(exercise!, [
    for (var i = 0; i < sets; i++) WorkoutSet(count: goal?.from),
  ], goal: goal);
}

class MealDraft {
  final String when;
  final IntakeTypeEntity type;
  final String food;

  /// Null while the user has to enter them: they are never estimated.
  final double? kcal;
  final double? protein;
  final double? carbs;
  final double? fat;

  const MealDraft({
    required this.when,
    required this.type,
    required this.food,
    this.kcal,
    this.protein,
    this.carbs,
    this.fat,
  });

  factory MealDraft.of(PlanMeal meal) => MealDraft(
    when: meal.when,
    type: meal.type,
    food: meal.food,
    kcal: meal.numbers.kcal,
    protein: meal.numbers.protein,
    carbs: meal.numbers.carbs,
    fat: meal.numbers.fat,
  );

  /// "9:00 am · Shake"
  String get title {
    final first = food.split(RegExp(r'\s*(?:[:,;(]|\s\+\s)\s*')).first;
    return [when, first].where((part) => part.isNotEmpty).join(' · ');
  }
}
