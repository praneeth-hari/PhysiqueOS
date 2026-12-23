// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_kcal_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_macro_goal_usecase.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/meal_type_suggester.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/physiqueos/features/diet/domain/dairy_check.dart';
import 'package:opennutritracker/physiqueos/features/diet/domain/diet_service.dart';
import 'package:opennutritracker/physiqueos/features/indian_food/data/offline_catalog_food_data_source.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/data/meal_ideas_repository.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/domain/idea_foods.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/domain/meal_ideas.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/domain/nutrition.dart';

/// Today, and what is needed to suggest something for it.
class MealIdeasToday {
  /// The day's label, by the user's start of the day.
  final DateTime day;
  final DayNutrition nutrition;

  /// The user's meals and the percentage of the day each gets.
  final Map<IntakeTypeEntity, int> shares;
  final Set<IntakeTypeEntity> logged;

  /// The meal for this time of day.
  final IntakeTypeEntity suggested;
  final MealIdeaPreferences preferences;
  final Map<int, MealEntity> foods;
  final bool Function(MealEntity meal) isAvoided;

  const MealIdeasToday({
    required this.day,
    required this.nutrition,
    required this.shares,
    required this.logged,
    required this.suggested,
    required this.preferences,
    required this.foods,
    required this.isAvoided,
  });

  /// None before the user said what they eat.
  List<MealIdea> ideasFor(IntakeTypeEntity meal) => switch (preferences.eats) {
    null => const [],
    final eats => mealIdeas(
      meal: meal,
      budget: budgetFor(meal, nutrition, shares: shares, logged: logged),
      left: nutrition.left,
      goal: nutrition.goal,
      catalog: foods,
      eats: eats,
      pantry: preferences.pantry,
      isAvoided: isAvoided,
    ),
  };
}

class MealIdeasService {
  final GetConfigUsecase _getConfig;
  final GetIntakeUsecase _getIntake;
  final GetKcalGoalUsecase _getKcalGoal;
  final GetMacroGoalUsecase _getMacroGoal;
  final MealIdeasRepository _repository;
  final DietService _diet;
  final Future<OfflineCatalog> Function() _catalog;
  final DateTime Function() _now;

  const MealIdeasService(
    this._getConfig,
    this._getIntake,
    this._getKcalGoal,
    this._getMacroGoal,
    this._repository,
    this._diet,
    this._catalog, {
    DateTime Function() now = DateTime.now,
  }) : _now = now;

  /// The same goal and the same foods as Home's dashboard shows.
  Future<DayNutrition> nutrition() async {
    final eaten = await _eaten();
    return DayNutrition(
      goal: await _goal(),
      eaten: _sum(eaten.values.expand((intakes) => intakes)),
    );
  }

  Future<MealIdeasToday> today() async {
    final config = await _getConfig.getConfig();
    final eaten = await _eaten();
    final catalog = await _catalog();
    final wanted = {for (final food in ideaFoods) food.id};
    final shares = {
      for (final (type, key) in const [
        (IntakeTypeEntity.breakfast, ConfigEntity.mealKeyBreakfast),
        (IntakeTypeEntity.lunch, ConfigEntity.mealKeyLunch),
        (IntakeTypeEntity.snack, ConfigEntity.mealKeySnack),
        (IntakeTypeEntity.dinner, ConfigEntity.mealKeyDinner),
      ])
        type: config.mealKcalSharesPct[key] ?? 0,
    };
    // Home hides a meal without a share, so food put there would not show.
    final used = {...shares}..removeWhere((_, share) => share <= 0);
    return MealIdeasToday(
      day: DayBoundaryCalc.currentLogicalDayLabel(
        config.dayStartOffsetHours,
        config.dayStartOffsetMinutes,
      ),
      nutrition: DayNutrition(
        goal: await _goal(),
        eaten: _sum(eaten.values.expand((intakes) => intakes)),
      ),
      shares: used.isEmpty ? shares : used,
      logged: {
        for (final MapEntry(:key, :value) in eaten.entries)
          if (value.isNotEmpty) key,
      },
      suggested: MealTypeSuggester.suggestFromTime(
        _now(),
        mealSharesPct: config.mealKcalSharesPct,
      ),
      preferences: await _repository.get(),
      foods: {
        for (final food in catalog.foods)
          if (food.foodId case final id? when wanted.contains(id))
            id: MealEntity.fromSpFood(food),
      },
      isAvoided: (meal) {
        if (!_diet.avoidsDairy) return false;
        final check = _diet.check(meal);
        // The catalog's answer, even where another food source is searched.
        if (check.source != DairySource.user &&
            catalog.dairy[int.tryParse(meal.code ?? '')] == true) {
          return true;
        }
        return check.status == DairyStatus.contains ||
            check.status == DairyStatus.mayContain;
      },
    );
  }

  Future<Nutrition> _goal() async {
    final kcal = await _getKcalGoal.getKcalGoal();
    return Nutrition(
      kcal: kcal,
      protein: await _getMacroGoal.getProteinsGoal(kcal),
      carbs: await _getMacroGoal.getCarbsGoal(kcal),
      fat: await _getMacroGoal.getFatsGoal(kcal),
    );
  }

  Future<Map<IntakeTypeEntity, List<IntakeEntity>>> _eaten() async {
    final config = await _getConfig.getConfig();
    final hours = config.dayStartOffsetHours;
    final minutes = config.dayStartOffsetMinutes;
    return {
      IntakeTypeEntity.breakfast: await _getIntake.getTodayBreakfastIntake(
        dayStartOffsetHours: hours,
        dayStartOffsetMinutes: minutes,
      ),
      IntakeTypeEntity.lunch: await _getIntake.getTodayLunchIntake(
        dayStartOffsetHours: hours,
        dayStartOffsetMinutes: minutes,
      ),
      IntakeTypeEntity.snack: await _getIntake.getTodaySnackIntake(
        dayStartOffsetHours: hours,
        dayStartOffsetMinutes: minutes,
      ),
      IntakeTypeEntity.dinner: await _getIntake.getTodayDinnerIntake(
        dayStartOffsetHours: hours,
        dayStartOffsetMinutes: minutes,
      ),
    };
  }

  static Nutrition _sum(Iterable<IntakeEntity> intakes) => intakes.fold(
    Nutrition.zero,
    (sum, intake) =>
        sum +
        Nutrition(
          kcal: _finite(intake.totalKcal),
          protein: _finite(intake.totalProteinsGram),
          carbs: _finite(intake.totalCarbsGram),
          fat: _finite(intake.totalFatsGram),
        ),
  );

  static double _finite(double value) => value.isFinite ? value : 0;
}
