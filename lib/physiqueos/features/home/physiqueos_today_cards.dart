// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/widgets.dart';
import 'package:opennutritracker/core/domain/usecase/get_profiles_usecase.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/reminders/data/reminder_repository.dart';
import 'package:opennutritracker/physiqueos/features/reminders/presentation/reminders_card.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/home/name_card.dart';
import 'package:opennutritracker/physiqueos/features/home/today_top.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/domain/meal_ideas_service.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/presentation/meal_ideas_card.dart';
import 'package:opennutritracker/physiqueos/features/progress/domain/progress_service.dart';
import 'package:opennutritracker/physiqueos/features/progress/presentation/progress_card.dart';
import 'package:opennutritracker/physiqueos/features/recap/domain/recap_service.dart';
import 'package:opennutritracker/physiqueos/features/recap/presentation/recap_card.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_service.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/day_type_card.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';

/// The top of the Today page, above everything of upstream's: the greeting and
/// the day's workout, and while there is no name to greet with, a question for
/// one. Spread into the page's `ListView` at seam S3. Empty where PhysiqueOS is
/// not registered (upstream's own tests).
List<Widget> physiqueOSTodayTop(BuildContext context) => [
  // Not const: they read today again whenever Home rebuilds.
  if (locator.isRegistered<GetProfilesUsecase>()) ...[
    // ignore: prefer_const_constructors
    if (locator.isRegistered<WorkoutRepository>()) TodayTop(),
    // ignore: prefer_const_constructors
    if (locator.isRegistered<PhysiqueStore>()) NameCard(),
  ],
];

/// The PhysiqueOS cards between the calories and the meal lists, at seam S3.
///
/// Upstream's own cards all stay (plan R3). A module adds its card here only
/// once its data exists: the day type (M3), the last week (M8),
/// on Sundays the week's recap, and what is left to eat. Empty where PhysiqueOS
/// is not registered.
List<Widget> physiqueOSTodayCards(BuildContext context) => [
  // Not const, see above.
  // ignore: prefer_const_constructors
  if (locator.isRegistered<ReminderRepository>()) RemindersCard(),
  // ignore: prefer_const_constructors
  if (locator.isRegistered<RecapService>()) RecapCard(),
  // ignore: prefer_const_constructors
  if (locator.isRegistered<TargetService>()) DayTypeCard(),
  // ignore: prefer_const_constructors
  if (locator.isRegistered<MealIdeasService>()) MealIdeasCard(),
  // ignore: prefer_const_constructors
  if (locator.isRegistered<ProgressService>()) ProgressCard(),
];
