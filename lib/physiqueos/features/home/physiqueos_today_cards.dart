// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/widgets.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/domain/meal_ideas_service.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/presentation/meal_ideas_card.dart';
import 'package:opennutritracker/physiqueos/features/progress/domain/progress_service.dart';
import 'package:opennutritracker/physiqueos/features/progress/presentation/progress_card.dart';
import 'package:opennutritracker/physiqueos/features/recap/domain/recap_service.dart';
import 'package:opennutritracker/physiqueos/features/recap/presentation/recap_card.dart';
import 'package:opennutritracker/physiqueos/features/steps/domain/step_service.dart';
import 'package:opennutritracker/physiqueos/features/steps/presentation/steps_card.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_service.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/day_type_card.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/running_workout_card.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/today_workout_card.dart';

/// Builds the PhysiqueOS cards shown on the Today page, between the calorie
/// dashboard and the meal lists. Spread into the page's `ListView` at seam S3.
///
/// Upstream's own cards all stay (plan R3). A module adds its card here only
/// once its data exists: the day type (M3), a running workout and the
/// planned one (M7a), steps (M7b), the last week (M8), on Sundays the week's
/// recap, and what is left to eat. Empty where PhysiqueOS is not registered (upstream's own tests).
List<Widget> physiqueOSTodayCards(BuildContext context) => [
  // ignore: prefer_const_constructors
  if (locator.isRegistered<RecapService>()) RecapCard(),
  // Not const: it reads today again whenever Home rebuilds.
  // ignore: prefer_const_constructors
  if (locator.isRegistered<TargetService>()) DayTypeCard(),
  // ignore: prefer_const_constructors
  if (locator.isRegistered<MealIdeasService>()) MealIdeasCard(),
  // ignore: prefer_const_constructors
  if (locator.isRegistered<WorkoutRepository>()) RunningWorkoutCard(),
  // ignore: prefer_const_constructors
  if (locator.isRegistered<WorkoutRepository>()) TodayWorkoutCard(),
  // ignore: prefer_const_constructors
  if (locator.isRegistered<StepService>()) StepsCard(),
  // ignore: prefer_const_constructors
  if (locator.isRegistered<ProgressService>()) ProgressCard(),
];
