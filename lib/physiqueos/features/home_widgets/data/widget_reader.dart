// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:ui' show Locale;

import 'package:collection/collection.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get_it/get_it.dart';
import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_kcal_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_macro_goal_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_user_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_water_intake_usecase.dart';
import 'package:opennutritracker/core/utils/app_locale.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/calc/unit_calc.dart';
import 'package:opennutritracker/core/utils/widget/calorie_widget_labels.dart';
import 'package:opennutritracker/physiqueos/features/add_sheet/add_water.dart';
import 'package:opennutritracker/physiqueos/features/home_widgets/domain/widget_day.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_service.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/training_week_loader.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_plan.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_week.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/recap/domain/weekly_recap.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Reads what the widgets show from the same places as the page Today, in the
/// shape `PhysiqueWidgetData.kt` reads.
class WidgetReader {
  /// Today and the days after it, so that a widget is right in the morning
  /// before the app was opened.
  static const days = 7;

  final GetIt _locator;

  const WidgetReader(this._locator);

  /// Only the words, without [numbers].
  Future<Map<String, Object?>> read({required bool numbers}) async {
    // The names of the days, which Flutter otherwise loads with the first page:
    // the first reading is before that.
    await GlobalMaterialLocalizations.delegate.load(const Locale('en'));
    final config = await _locator<GetConfigUsecase>().getConfig();
    final locale = _locale();
    final words = WidgetWords(
      s: CalorieWidgetLabels.appStrings(),
      l10n: physiqueStringsFor(locale),
      locale: locale,
      usesKilojoules: config.usesKilojoules,
    );
    final base = {
      'language': words.language,
      'offsetMinutes': config.dayStartOffsetTotalMinutes,
      'openApp': words.s.calorieWidgetOpenAppHint,
      'addFood': words.l10n.widgetAddFood,
      'foodTitle': words.s.trendsCaloriesLabel,
    };
    if (!numbers) return base;
    final user = await _locator<GetUserUsecase>().getUserData();
    return {
      ...base,
      'water': _water(words, config, user),
      'days': await _days(words, config, user),
    };
  }

  static Locale _locale() {
    final parts = AppLocale.localeName.split(RegExp('[_-]'));
    return Locale(parts.first, parts.length > 1 ? parts.last : null);
  }

  static Map<String, Object?> _water(
    WidgetWords words,
    ConfigEntity config,
    UserEntity user,
  ) {
    final isImperial = config.usesImperialFoodUnits;
    final goal = config.effectiveDailyWaterGoalMl(
      user.gender,
      caloriesProfile: user.caloriesProfile,
    );
    String amount(int ml) => waterAmount(
      ml,
      language: words.language,
      usesImperialUnits: isImperial,
    );
    return {
      'title': words.l10n.todayWater,
      'goalMl': goal,
      'goal': goal > 0 ? words.l10n.todayOfGoal(amount(goal)) : '',
      'isImperial': isImperial,
      // A glass and a bottle.
      'drinks': [
        for (final ml
            in isImperial
                ? [8.0, 16.0].map((ounces) => UnitCalc.flOzToMl(ounces).round())
                : const [250, 500])
          {'ml': ml, 'label': amount(ml)},
      ],
    };
  }

  Future<List<Map<String, Object?>>> _days(
    WidgetWords words,
    ConfigEntity config,
    UserEntity user,
  ) async {
    final workouts = _locator<WorkoutRepository>();
    final plan = await workouts.getPlan();
    final sessions = await workouts.getSessions();
    final done = await loadDoneWorkouts();
    final routines = {
      for (final routine in await workouts.getRoutines()) routine.id: routine,
    };
    final running = sessions.firstWhereOrNull((session) => !session.isFinished);
    final today = await loadToday();
    final changes = {
      for (final monday in [mondayOf(today), nextMonday(today)])
        monday: await workouts.getWeekChange(monday),
    };
    TrainingWeek? weekOf(DateTime day) => plan == null
        ? null
        : TrainingWeek.of(
            plan: plan,
            change: changes[mondayOf(day)],
            routines: routines,
            done: done,
            today: day,
            // Only a suggestion for a missed workout asks for them.
            musclesOf: (_) => null,
          );
    return [
      for (var ahead = 0; ahead < days; ahead++)
        await _day(
          words,
          config,
          user,
          addDays(today, ahead),
          isToday: ahead == 0,
          workout: (day) => words.workout(
            week: weekOf(day),
            next: weekOf(nextMonday(day))?.workouts.firstOrNull,
            running: running,
            doneToday: _doneOn(day, done),
          ),
        ),
    ];
  }

  static WorkoutSession? _doneOn(DateTime day, List<DoneWorkout> done) => done
      .lastWhereOrNull(
        (workout) =>
            workout.day == day &&
            workout.session.isFinished &&
            workout.session.countingSets > 0,
      )
      ?.session;

  Future<Map<String, Object?>> _day(
    WidgetWords words,
    ConfigEntity config,
    UserEntity user,
    DateTime day, {
    required bool isToday,
    required Map<String, Object?> Function(DateTime day) workout,
  }) async {
    final water = isToday
        ? await _locator<GetWaterIntakeUsecase>().getEntriesForDay(
            day,
            dayStartOffsetTotalMinutes: config.dayStartOffsetTotalMinutes,
          )
        : const [];
    return {
      'day': DayBoundaryCalc.dayKeyOf(day, null),
      'food': words.food(await _food(config, user, day, isToday: isToday)),
      'waterMl': water.map((entry) => entry.amountMl as int).sum,
      'workout': workout(day),
    };
  }

  Future<FoodOfDay> _food(
    ConfigEntity config,
    UserEntity user,
    DateTime day, {
    required bool isToday,
  }) async {
    final intakes = _locator<GetIntakeUsecase>();
    final eaten = <IntakeEntity>[
      for (final read in [
        intakes.getBreakfastIntakeByDay,
        intakes.getLunchIntakeByDay,
        intakes.getDinnerIntakeByDay,
        intakes.getSnackIntakeByDay,
      ])
        ...await read(
          day,
          dayStartOffsetHours: config.dayStartOffsetHours,
          dayStartOffsetMinutes: config.dayStartOffsetMinutes,
        ),
    ];
    final goal = await _goal(user, day, isToday: isToday);
    return (
      kcal: (
        eaten: eaten.map((intake) => intake.totalKcal).sum,
        goal: goal.kcal,
      ),
      protein: (
        eaten: eaten.map((intake) => intake.totalProteinsGram).sum,
        goal: goal.protein,
      ),
      carbs: (
        eaten: eaten.map((intake) => intake.totalCarbsGram).sum,
        goal: goal.carbs,
      ),
      fat: (
        eaten: eaten.map((intake) => intake.totalFatsGram).sum,
        goal: goal.fat,
      ),
    );
  }

  /// A later day starts with its goal before any activity.
  Future<({double kcal, double protein, double carbs, double fat})> _goal(
    UserEntity user,
    DateTime day, {
    required bool isToday,
  }) async {
    if (!isToday) {
      if (await _locator<TargetService>().baseOn(day) case final own?) {
        return (
          kcal: own.kcal,
          protein: own.protein,
          carbs: own.carbs,
          fat: own.fat,
        );
      }
    }
    final macros = _locator<GetMacroGoalUsecase>();
    final kcal = await _locator<GetKcalGoalUsecase>().getKcalGoal(
      userEntity: user,
      totalKcalActivitiesParam: isToday ? null : 0,
    );
    return (
      kcal: kcal,
      protein: await macros.getProteinsGoal(kcal),
      carbs: await macros.getCarbsGoal(kcal),
      fat: await macros.getFatsGoal(kcal),
    );
  }
}
