// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_nutriments_entity.dart';
import 'package:opennutritracker/physiqueos/core/utils/physique_ids.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/data/meal_template_repository.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/meal_template.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/domain/exercise_matcher.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/domain/plan_draft.dart';
import 'package:opennutritracker/physiqueos/features/recap/domain/weekly_recap.dart';
import 'package:opennutritracker/physiqueos/features/targets/data/target_repository.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/apply_targets_today.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/exercise_library.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/training_week_loader.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_plan.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';

/// Stores an imported plan as the app's own routines, week plan, meal
/// templates and targets. The ids are the same each time, so a plan imported
/// again replaces itself.
class PlanImporter {
  static const _prefix = 'pdf-';

  /// The template of all meals of the plan's day, in the plan's order.
  static const dayTemplateId = '${_prefix}day';

  final WorkoutRepository _workouts;
  final MealTemplateRepository _templates;
  final TargetRepository _targets;

  PlanImporter()
    : _workouts = locator(),
      _templates = locator(),
      _targets = locator();

  /// The exercises to look a plan's names up in.
  Future<ExerciseMatcher> loadMatcher() async {
    final library = await ExerciseLibraryLoader.library;
    return ExerciseMatcher([
      for (final exercise in [
        ...await _workouts.getExercises(),
        ...library.exercises,
      ])
        (
          exercise: exercise,
          names: {exercise.name, ?library.guideOf(exercise)?.name},
        ),
    ]);
  }

  Future<bool> hasImported() async =>
      (await _workouts.getRoutines()).any((r) => r.id.startsWith(_prefix)) ||
      (await _templates.getAll()).any((t) => t.id.startsWith(_prefix));

  Future<void> save(
    PlanDraft plan, {
    required String wholeDay,
    required String Function(int weekday) nameOfDay,
    required bool asWeekPlan,
    required bool asGoal,
    required ProfileStamp startedOn,
  }) async {
    if (plan.workouts.isNotEmpty) {
      await _saveWorkouts(plan.workouts, nameOfDay, asWeekPlan, startedOn);
    }
    if (plan.meals.isNotEmpty) {
      await _saveMeals(plan.meals, wholeDay, startedOn);
    }
    if (plan.goal case final goal? when asGoal) {
      final saved = await _targets.saveProfile(
        TargetProfile(standard: goal),
        startedOn: startedOn,
      );
      if (!saved) throw StateError('The profile changed meanwhile');
      await applyTargetsToToday();
    }
  }

  Future<void> _saveWorkouts(
    List<WorkoutDraft> workouts,
    String Function(int weekday) nameOfDay,
    bool asWeekPlan,
    ProfileStamp startedOn,
  ) async {
    final own = {
      for (final workout in workouts)
        for (final lift in workout.lifts)
          if (lift.isNew) lift.exercise!.id: lift.exercise!,
    };
    for (final exercise in own.values) {
      await _workouts.saveExercise(exercise, startedOn: startedOn);
    }
    final ids = <int, String>{};
    for (final WorkoutDraft(plan: day, :lifts) in workouts) {
      final id = ids[day.weekday] = '$_prefix${day.weekday}';
      final name = day.focus.isEmpty ? nameOfDay(day.weekday) : day.focus;
      await _workouts.saveRoutine(
        Routine(
          id: id,
          name: name.length > 60 ? name.substring(0, 60).trim() : name,
          exercises: [for (final lift in lifts) lift.toSessionExercise()],
        ),
        startedOn: startedOn,
      );
    }
    if (!asWeekPlan) return;
    final today = await loadToday();
    await _workouts.savePlan(
      TrainingPlan(
        weekdays: ids.keys.toSet(),
        routineIds: [for (final day in ids.keys.toList()..sort()) ids[day]!],
        since: today,
      ),
      monday: mondayOf(today),
      startedOn: startedOn,
    );
    // Only now does no plan use what is left of an earlier import.
    for (final routine in await _workouts.getRoutines()) {
      if (routine.id.startsWith(_prefix) && !ids.containsValue(routine.id)) {
        await _workouts.deleteRoutine(routine.id, startedOn: startedOn);
      }
    }
  }

  Future<void> _saveMeals(
    List<MealDraft> meals,
    String wholeDay,
    ProfileStamp startedOn,
  ) async {
    final templates = [
      MealTemplate(
        id: dayTemplateId,
        name: wholeDay,
        isDay: true,
        items: [for (final meal in meals) itemOf(meal)],
      ),
      for (final (index, meal) in meals.indexed)
        MealTemplate(
          id: '${_prefix}meal-${index + 1}',
          name: meal.title,
          isDay: false,
          items: [itemOf(meal)],
        ),
    ];
    for (final template in templates) {
      await _templates.save(template, startedOn: startedOn);
    }
    final ids = {for (final template in templates) template.id};
    for (final template in await _templates.getAll()) {
      if (template.id.startsWith(_prefix) && !ids.contains(template.id)) {
        await _templates.delete(template.id, startedOn: startedOn);
      }
    }
  }

  /// The meal as one entry with the plan's own numbers: 100 % is all of it.
  static TemplateItem itemOf(MealDraft meal, {String? code}) => TemplateItem(
    meal: MealEntity(
      code:
          code ??
          physiqueId(
            'planMeal',
            [
              meal.food,
              meal.kcal,
              meal.protein,
              meal.carbs,
              meal.fat,
            ].join('|'),
          ),
      name: meal.food,
      url: null,
      mealQuantity: '100',
      mealUnit: '%',
      servingQuantity: null,
      servingUnit: '%',
      servingSize: '',
      nutriments: MealNutrimentsEntity(
        energyKcal100: meal.kcal,
        carbohydrates100: meal.carbs,
        fat100: meal.fat,
        proteins100: meal.protein,
        sugars100: null,
        saturatedFat100: null,
        fiber100: null,
      ),
      source: MealSourceEntity.custom,
    ),
    amount: 100,
    unit: 'g',
    type: meal.type,
    when: meal.when.isEmpty ? null : meal.when,
  );
}
