// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.
// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'physiqueos_strings.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class PhysiqueStringsEn extends PhysiqueStrings {
  PhysiqueStringsEn([String locale = 'en']) : super(locale);

  @override
  String get recompositionName => 'Body recomposition';

  @override
  String get recompositionShort =>
      'Lose fat and gain muscle at a steady weight';

  @override
  String get recompositionWhat => 'What is this?';

  @override
  String get recompositionIntro =>
      'Body recomposition means losing fat and gaining muscle at the same time. Your weight may hardly change, while your body gets leaner and stronger.';

  @override
  String get recompositionYourDay => 'What the app sets for you';

  @override
  String recompositionCalories(String energy) {
    return '$energy a day: about what you burn, so your weight stays steady.';
  }

  @override
  String recompositionProtein(String perKg, String grams) {
    return '$grams g of protein a day, or $perKg g per kg of body weight.';
  }

  @override
  String recompositionRest(String fat, String carbs) {
    return '$fat g of fat and $carbs g of carbs make up the rest.';
  }

  @override
  String get recompositionChange =>
      'You can change these in Settings > Goals > Targets.';

  @override
  String get recompositionOwnTargets =>
      'You have set your own targets. They stay as they are.';

  @override
  String recompositionProteinIdea(String grams) {
    return 'For this goal, about $grams g of protein a day is a good aim. Check it in Settings > Goals > Targets.';
  }

  @override
  String get recompositionHow => 'How it works';

  @override
  String get recompositionHowTrain =>
      'Lift weights or do bodyweight strength training 2 to 4 times a week, and slowly make it harder. Without this it does not work.';

  @override
  String get recompositionHowEat =>
      'Eat about as much as you burn. A big calorie cut makes it hard to build muscle. For a little faster fat loss, a cut of 100 to 200 kcal a day is enough.';

  @override
  String get recompositionHowProtein =>
      'Eat enough protein, 1.6 to 2.2 g per kg of body weight a day, spread over your meals.';

  @override
  String get recompositionHowMeasure =>
      'Be patient: it takes months, not weeks. The scale shows little, so follow your waist, photos and how much you lift.';

  @override
  String get recompositionWho => 'Who it suits';

  @override
  String get recompositionWhoGood =>
      'It works best if you are new to strength training, are coming back after a break, or have more fat to lose.';

  @override
  String get recompositionWhoHard =>
      'It is slower if you are already lean and have trained for years. Then losing or gaining weight in turns is often easier.';

  @override
  String get recompositionCareful => 'Ask a doctor first';

  @override
  String get recompositionCarefulText =>
      'If you have kidney disease, are pregnant or breastfeeding, are under 18, or have had an eating disorder, talk to a doctor or dietitian before you choose this goal.';

  @override
  String get recompositionChoose => 'Choose this goal';

  @override
  String todayHi(String name) {
    return 'Hi $name,';
  }

  @override
  String get todayHiThere => 'Hi there,';

  @override
  String get todayReady => 'ready to train?';

  @override
  String get todayRunning => 'keep going!';

  @override
  String get todayDone => 'well done today!';

  @override
  String get todayRest => 'today is a rest day.';

  @override
  String todaySetsLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'sets',
      one: 'set',
    );
    return '$_temp0';
  }

  @override
  String todayExercisesLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'exercises',
      one: 'exercise',
    );
    return '$_temp0';
  }

  @override
  String get todayStart => 'Start';

  @override
  String get todayResume => 'Continue';

  @override
  String get todayPlan => 'Plan';

  @override
  String get todayWater => 'Water';

  @override
  String get widgetAddFood => 'Add food';

  @override
  String todayMacro(String eaten, String goal) {
    return '$eaten of $goal g';
  }

  @override
  String todayOfGoal(String goal) {
    return 'of $goal';
  }

  @override
  String todayNext(String weekday, String workout) {
    return 'Next: $weekday, $workout';
  }

  @override
  String get todayWeekOver => 'You are through with this week’s plan.';

  @override
  String get todayProfile => 'Your profile';

  @override
  String todayEaten(String eaten, String goal) {
    return '$eaten of $goal eaten';
  }

  @override
  String todayBurned(String amount) {
    return '$amount burned';
  }

  @override
  String nameHi(String name) {
    return 'Hi $name!';
  }

  @override
  String get nameAsk => 'What should we call you?';

  @override
  String get nameAskHelp =>
      'The app greets you by name when it opens. Your name stays on this phone.';

  @override
  String get nameNotNow => 'Not now';

  @override
  String creditDeveloper(String name) {
    return 'Developed by $name';
  }

  @override
  String creditUpstream(String name) {
    return 'Based on $name, a free and open-source app';
  }

  @override
  String get settingsAppSounds => 'App sounds';

  @override
  String get settingsAppSoundsHint =>
      'Quiet sounds for taps and finished sets. Silent when your phone is.';

  @override
  String get undo => 'Undo';

  @override
  String removed(String name) {
    return '$name removed';
  }

  @override
  String get changeOrder => 'Change order';

  @override
  String activityDeleteAsk(String name) {
    return 'Delete “$name” from your saved activities? What you logged with it stays.';
  }

  @override
  String get backupCsvNote =>
      'CSV also leaves out your targets, diet, templates, workouts, steps, water, weight log and own foods. Use JSON to back up or to move to another phone.';

  @override
  String get targetsTitle => 'Targets';

  @override
  String get targetsTileCalculated => 'Calculated for you';

  @override
  String get targetsTileCustom => 'Your own targets';

  @override
  String get targetsTileUsed => 'Set in Targets';

  @override
  String get targetsIntro =>
      'Set your own daily calories and macros, or let the app calculate them from your profile.';

  @override
  String get targetsStandardDay => 'Standard day';

  @override
  String get targetsTrainingDay => 'Training day';

  @override
  String get targetsRestDay => 'Rest day';

  @override
  String get targetsStandard => 'Standard';

  @override
  String get targetsTraining => 'Training';

  @override
  String get targetsRest => 'Rest';

  @override
  String get targetsTrainingDayDescription =>
      'Use different targets on training days';

  @override
  String get targetsRestDayDescription => 'Use different targets on rest days';

  @override
  String get targetsCalories => 'Calories';

  @override
  String get targetsCaloriesCalculated => 'Calculated';

  @override
  String get targetsCaloriesFixed => 'Fixed';

  @override
  String get targetsCaloriesCalculatedHelp =>
      'From your profile, weight goal and daily adjustment.';

  @override
  String get targetsCaloriesField => 'Daily calories';

  @override
  String get targetsMacros => 'Macros';

  @override
  String get targetsMacrosPercent => 'Split';

  @override
  String get targetsMacrosGrams => 'Grams';

  @override
  String get targetsMacrosBodyWeight => 'Body weight';

  @override
  String targetsMacrosPercentHelp(int carbs, int fat, int protein) {
    return 'Uses the macro split from Settings: $carbs% carbs, $fat% fat, $protein% protein.';
  }

  @override
  String get targetsMacrosBodyWeightHelp =>
      'Protein and fat follow your weight. Carbs take the calories that are left.';

  @override
  String get targetsCarbs => 'Carbs';

  @override
  String get targetsFat => 'Fat';

  @override
  String get targetsProtein => 'Protein';

  @override
  String get targetsProteinPerKg => 'Protein per kg of body weight';

  @override
  String get targetsFatAs => 'Set fat by';

  @override
  String get targetsFatAsBodyWeight => 'Body weight';

  @override
  String get targetsFatAsPercent => '% of calories';

  @override
  String get targetsFatPerKg => 'Fat per kg of body weight';

  @override
  String get targetsFatPercent => 'Fat, share of calories';

  @override
  String get targetsUnitGramsPerKg => 'g/kg';

  @override
  String targetsRangeError(String min, String max) {
    return 'Enter a number from $min to $max';
  }

  @override
  String get targetsBeforeActivity => 'Before activity';

  @override
  String targetsGrams(int grams) {
    return '$grams g';
  }

  @override
  String get targetsWarnMacrosExceed =>
      'Protein and fat alone need more than this calorie target, so there is no room for carbs.';

  @override
  String targetsWarnMacrosDiffer(String macroEnergy, String energy) {
    return 'These macros add up to $macroEnergy, but the calorie target is $energy.';
  }

  @override
  String get targetsWeek => 'Weekly plan';

  @override
  String get targetsWeekHelp =>
      'A day that has already started keeps its type. Changes here apply from the next day. To change today, use the day type card on Home.';

  @override
  String get targetsHowItWorks => 'How targets work';

  @override
  String get targetsHelpActivity =>
      'Logged activity is added on top of these targets. Its calories are split 60% carbs, 25% fat and 15% protein.';

  @override
  String get targetsHelpHistory =>
      'Saving updates today and the days after it. Past days keep the goals they had, unless you change one yourself.';

  @override
  String get targetsSaveError =>
      'Your targets could not be saved. Please try again.';

  @override
  String get targetsLoadError => 'Your targets could not be loaded.';

  @override
  String get targetsRetry => 'Try again';

  @override
  String get targetsGoalIntro => 'Today\'s goal comes from your own targets.';

  @override
  String get targetsGoalDayType => 'Day type';

  @override
  String get targetsGoalStep1 => 'Step 1 · Calorie target';

  @override
  String get targetsGoalStep2 => 'Step 2 · Today\'s activity';

  @override
  String get targetsGoalStep3 => 'Step 3 · Macros';

  @override
  String get targetsGoalFixed => 'Fixed target';

  @override
  String get targetsGoalTdee => 'Maintenance energy (TDEE)';

  @override
  String get targetsGoalWeightGoal => 'Weight goal';

  @override
  String get targetsGoalManual => 'Daily adjustment';

  @override
  String get targetsGoalBase => 'Target before activity';

  @override
  String get targetsGoalActivityBurned => 'Burned';

  @override
  String get targetsGoalActivityHelp =>
      'Logged activity is added on top of your target, so you can eat back what you burned.';

  @override
  String get targetsGoalTotal => 'Today\'s goal';

  @override
  String get targetsGoalMacroPercentHelp =>
      'Your macro split from Settings, plus the activity share.';

  @override
  String get targetsGoalMacroGramsHelp =>
      'The grams you set, plus the activity share.';

  @override
  String targetsGoalMacroBodyWeightHelp(String weight) {
    return 'Set from your body weight of $weight kg, plus the activity share.';
  }

  @override
  String get targetsGoalMacroActivityHelp =>
      'Activity calories are split 60% carbs, 25% fat and 15% protein.';

  @override
  String targetsGoalMacroSum(int base, int activity, int total) {
    return '$base g + $activity g = $total g';
  }

  @override
  String get targetsGoalKeptIntro =>
      'Today does not use your targets yet. The day was started without them, for example by a meal copied from another profile, so it keeps the goal it was given.';

  @override
  String get targetsGoalKeptHint =>
      'To use your targets today, open Targets and save.';

  @override
  String get targetsOpen => 'Open Targets';

  @override
  String get targetsReset => 'Go back to calculated targets';

  @override
  String get targetsTodayTitle => 'Today\'s day type';

  @override
  String get targetsTodayKept =>
      'Today keeps a goal that did not come from your targets.';

  @override
  String get targetsTodayKeptChoose => 'Choose a day type to use them.';

  @override
  String get targetsUseMine => 'Use my targets';

  @override
  String get targetsDays => 'Single days';

  @override
  String get targetsDaysHelp =>
      'Change the day type of one day, or use your targets on a day that has another goal.';

  @override
  String get targetsDaysOpen => 'Change a day';

  @override
  String get targetsDaysSaveFirst => 'Save your changes first.';

  @override
  String get targetsDaysKept => 'Not from your targets';

  @override
  String get targetsDaysToday => 'Today';

  @override
  String get targetsDaysApplyHelp =>
      'The day gets your targets and weight as they are now, plus its logged activity. Only this day changes.';

  @override
  String targetsDaysBase(String energy) {
    return '$energy before activity';
  }

  @override
  String get targetsDayError =>
      'The day could not be changed. Please try again.';

  @override
  String get dietTitle => 'Diet';

  @override
  String get dietTileSubtitle => 'Mark or hide foods with dairy';

  @override
  String get dietAvoidDairy => 'I avoid dairy';

  @override
  String get dietAvoidDairyHelp =>
      'Foods show whether they have dairy, as far as the app knows.';

  @override
  String get dietHideDairy => 'Hide foods with dairy';

  @override
  String get dietHideDairyHelp => 'Leaves them out when you add food.';

  @override
  String get dietHideDairyChip => 'Hide dairy';

  @override
  String get dietHiddenNote =>
      'Foods with dairy are hidden. Foods with no information still show.';

  @override
  String get dietNoGuarantee =>
      'This is a help, not a guarantee. The information can be missing or wrong. If you have an allergy, always read the label.';

  @override
  String get dietHowTitle => 'Where it comes from';

  @override
  String get dietHow =>
      'Your own answer comes first. After that the app uses the food catalog, Open Food Facts, and the words in the food\'s name. When you open a packaged product, the app asks Open Food Facts about its ingredients.';

  @override
  String get dietContains => 'Contains dairy';

  @override
  String get dietMayContain => 'May contain dairy';

  @override
  String get dietLikelyFree => 'Probably no dairy';

  @override
  String get dietUnknown => 'Dairy: not known';

  @override
  String get dietFromUser => 'Your own answer';

  @override
  String get dietFromCatalog => 'From the food catalog';

  @override
  String get dietFromOff => 'From Open Food Facts';

  @override
  String get dietFromName => 'From the food\'s name';

  @override
  String get dietFromNone => 'The app has no information about this food.';

  @override
  String get dietCorrect => 'Is this wrong?';

  @override
  String get dietCorrectContains => 'Has dairy';

  @override
  String get dietCorrectFree => 'No dairy';

  @override
  String get dietCorrectAuto => 'Let the app decide';

  @override
  String get physiqueSaveError => 'That could not be saved. Please try again.';

  @override
  String get physiqueLoadError => 'This could not be loaded.';

  @override
  String get templatesTitle => 'Meal templates';

  @override
  String get templatesAddSheetHelp => 'Log a saved meal or day at once';

  @override
  String get templatesEmpty =>
      'Save foods you eat together, then log them all at once.';

  @override
  String get templatesNew => 'New from logged food';

  @override
  String get templatesNewWhat => 'What to save';

  @override
  String get templatesNewDay => 'Whole day';

  @override
  String get templatesNewEmpty => 'Nothing is logged there yet.';

  @override
  String get templatesName => 'Template name';

  @override
  String templatesFoods(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count foods',
      one: '1 food',
    );
    return '$_temp0';
  }

  @override
  String get templatesRename => 'Rename';

  @override
  String get templatesDelete => 'Delete template';

  @override
  String templatesDeleteAsk(String name) {
    return 'Delete “$name”? Food you already logged with it stays.';
  }

  @override
  String get templatesAmount => 'Amount';

  @override
  String get templatesRemoveFood => 'Remove from template';

  @override
  String get templatesLogAs => 'Log as';

  @override
  String templatesLogFor(String day) {
    return 'Log for $day';
  }

  @override
  String get templatesCopyHelp =>
      'A template keeps its own copy of each food. Later changes to a food do not change it.';

  @override
  String get templatesLogError =>
      'The food could not be logged. Nothing was added. Please try again.';

  @override
  String todaySetsDone(int done, int total) {
    return '$done of $total sets done';
  }

  @override
  String get reminders => 'Reminders';

  @override
  String get remindersHelp => 'What to remember every day';

  @override
  String get reminderAdd => 'Add a reminder';

  @override
  String get reminderEdit => 'Edit reminder';

  @override
  String get reminderHint => 'Soak chia seeds';

  @override
  String get reminderDelete => 'Delete reminder';

  @override
  String get reminderBody => 'Tick it off in PhysiqueOS when it is done.';

  @override
  String get reminderNotAllowed =>
      'Notifications are off for PhysiqueOS, so it only shows on Today.';

  @override
  String get gymTab => 'Gym';

  @override
  String get mealsTab => 'Meals';

  @override
  String get gymStartEmpty => 'Start empty workout';

  @override
  String get gymResume => 'Resume workout';

  @override
  String gymRunning(String time) {
    return 'Running since $time';
  }

  @override
  String get gymRoutines => 'Routines';

  @override
  String get gymRoutinesAll => 'All routines';

  @override
  String get gymRoutinesOfDay => 'Only the day’s workout';

  @override
  String get gymRoutineNew => 'New routine';

  @override
  String get gymRoutineName => 'Routine name';

  @override
  String get gymRoutineHelp =>
      'A routine is a list of exercises to start a workout from.';

  @override
  String get gymRoutineStart => 'Start workout';

  @override
  String gymRoutineDeleteAsk(String name) {
    return 'Delete the routine “$name”? Your workouts stay.';
  }

  @override
  String get gymHistory => 'History';

  @override
  String get gymHistoryEmpty => 'Your finished workouts appear here.';

  @override
  String get gymWorkout => 'Workout';

  @override
  String gymSets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sets',
      one: '1 set',
    );
    return '$_temp0';
  }

  @override
  String gymMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get gymAddExercise => 'Add exercise';

  @override
  String get gymAddSet => 'Add set';

  @override
  String get gymRemoveExercise => 'Remove exercise';

  @override
  String get gymRemoveSet => 'Remove set';

  @override
  String get gymSwapExercise => 'Swap exercise';

  @override
  String gymSwapTitle(String name) {
    return 'Instead of $name';
  }

  @override
  String get gymSwapAll => 'All exercises';

  @override
  String gymSwapped(String name) {
    return 'Swapped to $name';
  }

  @override
  String get gymSetRemoved => 'Set removed';

  @override
  String get gymWarmUp => 'Warm-up';

  @override
  String get gymWarmUpToggle => 'Warm-up set on or off';

  @override
  String get routineWarmUp => 'Warm up';

  @override
  String get routineRelax => 'Relax: hold each 30 seconds a side';

  @override
  String routineDone(int done, int total) {
    return '$done of $total done';
  }

  @override
  String get routineVideo => 'Watch how';

  @override
  String routineMove(String move) {
    String _temp0 = intl.Intl.selectLogic(move, {
      'cardio': '5 minutes of light cardio',
      'armCircles': 'Arm circles, 10 each way',
      'bandPullAparts': 'Band pull-aparts, 15',
      'bandRotations': 'Band shoulder rotations, 10 each side',
      'inclinePushUps': 'Incline push-ups, 10',
      'wallSlides': 'Wall slides, 10',
      'catCow': 'Cat-cow, 10',
      'birdDog': 'Bird-dog, 8 each side',
      'shoulderShrugs': 'Hanging shoulder shrugs, 8',
      'legSwings': 'Leg swings, 10 each leg',
      'bodyweightSquats': 'Bodyweight squats, 15',
      'gluteBridges': 'Glute bridges, 15',
      'ankleCircles': 'Ankle circles, 10 each way',
      'lighterSets': '2 or 3 lighter sets of your first exercise',
      'chestStretch': 'Doorway chest stretch',
      'shoulderStretch': 'Cross-body shoulder stretch',
      'bicepsStretch': 'Biceps wall stretch',
      'tricepsStretch': 'Overhead triceps stretch',
      'wristStretch': 'Wrist stretch',
      'neckStretch': 'Side neck stretch',
      'latStretch': 'Lat stretch',
      'childsPose': 'Child’s pose',
      'thighStretch': 'Front thigh stretch',
      'hipStretch': 'Hip stretch',
      'hamstringStretch': 'Hamstring stretch',
      'calfStretch': 'Calf stretch',
      'other': '$move',
    });
    return '$_temp0';
  }

  @override
  String get gymSetDone => 'Set done';

  @override
  String get gymReps => 'Reps';

  @override
  String get gymSeconds => 'Seconds';

  @override
  String gymAddedWeight(String unit) {
    return '+ $unit';
  }

  @override
  String get gymFinish => 'Finish';

  @override
  String get gymDiscard => 'Discard workout';

  @override
  String get gymDiscardAsk => 'Discard this workout? What you entered is lost.';

  @override
  String get gymNothingDone => 'Tick at least one set you did first.';

  @override
  String get gymDuration => 'Duration in minutes';

  @override
  String gymEffort(int effort) {
    return 'How hard was it? $effort of 10';
  }

  @override
  String get gymCount => 'Count it in my diary';

  @override
  String gymCountHelp(String energy) {
    return 'Adds about $energy as an activity, so today\'s goal goes up.';
  }

  @override
  String get gymVolume => 'Volume';

  @override
  String get gymDurationLabel => 'Duration';

  @override
  String get gymSetsLabel => 'Sets';

  @override
  String get gymRecords => 'New records';

  @override
  String get gymBest => 'Best so far';

  @override
  String get gymNoBest => 'No finished sets yet.';

  @override
  String get gymRecordWeight => 'Heaviest set';

  @override
  String get gymRecordOneRep => 'Estimated one-rep max';

  @override
  String get gymRecordReps => 'Most reps';

  @override
  String get gymRecordTime => 'Longest set';

  @override
  String get gymDelete => 'Delete workout';

  @override
  String get gymDeleteAsk => 'Delete this workout? It cannot be brought back.';

  @override
  String get gymDeleteActivity => 'Remove it from my diary too';

  @override
  String get gymSaveRoutine => 'Save as routine';

  @override
  String get gymEdit => 'Edit workout';

  @override
  String get gymName => 'Workout name';

  @override
  String get gymStarted => 'Started';

  @override
  String get gymStartFuture => 'This is still to come.';

  @override
  String get gymRoutineSaved => 'Routine saved.';

  @override
  String get gymLinked => 'Counted in your diary as an activity.';

  @override
  String get gymUnlinked =>
      'Not counted in your diary: the activity was removed there.';

  @override
  String get gymPending => 'Will be counted in your diary shortly.';

  @override
  String get gymNotLinked => 'Not counted in your diary.';

  @override
  String get gymTwinTitle => 'Counted twice?';

  @override
  String gymTwinHelp(String name) {
    return 'Your diary also has “$name” from your health app at the same time. If it is the same workout, keep one.';
  }

  @override
  String get gymTwinKeepWorkout => 'Keep this workout';

  @override
  String get gymTwinKeepImported => 'Keep the health app\'s';

  @override
  String get gymTraining => 'Use your training day targets for today?';

  @override
  String get gymTrainingUse => 'Use training targets';

  @override
  String get gymPickExercise => 'Choose an exercise';

  @override
  String get gymOwnExercise => 'New exercise';

  @override
  String get gymExerciseName => 'Exercise name';

  @override
  String get gymExerciseEdit => 'Edit exercise';

  @override
  String gymExerciseDeleteAsk(String name) {
    return 'Delete “$name” from your list? Workouts and routines with it stay as they are.';
  }

  @override
  String get gymMuscle => 'Muscle group';

  @override
  String get gymKind => 'What to record';

  @override
  String get gymKindWeighted => 'Weight and reps';

  @override
  String get gymKindBodyweight => 'Reps, with or without added weight';

  @override
  String get gymKindTimed => 'Time';

  @override
  String get gymMuscleChest => 'Chest';

  @override
  String get gymMuscleBack => 'Back';

  @override
  String get gymMuscleLegs => 'Legs';

  @override
  String get gymMuscleShoulders => 'Shoulders';

  @override
  String get gymMuscleArms => 'Arms';

  @override
  String get gymMuscleCore => 'Core';

  @override
  String get gymExercises => 'Exercises';

  @override
  String get gymExercisesHelp => 'Look up how an exercise is done.';

  @override
  String get gymExerciseMore => 'More exercises';

  @override
  String gymExerciseShow(String name) {
    return 'How to do $name';
  }

  @override
  String get gymExerciseSteps => 'How to do it';

  @override
  String get gymExerciseTips => 'Tips';

  @override
  String gymExerciseCredit(String source) {
    return 'Exercise data by $source';
  }

  @override
  String gymPictureOf(String name) {
    return 'Pictures of $name. Tap to pause or play.';
  }

  @override
  String get gymSplits => 'Workout splits';

  @override
  String get gymPlanChange => 'Change plan';

  @override
  String get gymPlanKeep => 'Keep my plan';

  @override
  String get gymLevelBeginner => 'Beginner';

  @override
  String get gymLevelIntermediate => 'Intermediate';

  @override
  String get gymLevelAdvanced => 'Advanced';

  @override
  String gymPlanDays(int count) {
    return '$count days a week';
  }

  @override
  String get gymPlanRunning =>
      'Finish the running workout before you start another.';

  @override
  String get gymPlanAddHelp => 'Then you can change the exercises to suit you.';

  @override
  String get gymPlanAdd => 'Add to my routines';

  @override
  String get gymPlanAdded => 'In your routines';

  @override
  String get gymPlanFullBody => 'Full body';

  @override
  String get gymPlanFullBodyHelp =>
      'New to the gym, or training for less than about 6 months. You train the whole body each time and learn the main lifts.';

  @override
  String get gymPlanFullBodyWeek =>
      'For example: Monday A, Wednesday B, Friday A. Start the next week with B.';

  @override
  String get gymPlanUpperLower => 'Upper and lower body';

  @override
  String get gymPlanUpperLowerHelp =>
      'Training regularly for about 6 months to 2 years. Each muscle gets more work, twice a week.';

  @override
  String get gymPlanUpperLowerWeek =>
      'For example: Monday upper A, Tuesday lower A, Thursday upper B, Friday lower B.';

  @override
  String get gymPlanPushPullLegs => 'Push, pull, legs';

  @override
  String get gymPlanPushPullLegsHelp =>
      'Training regularly for 2 years or more, and used to hard training. Fewer days are fine too: just do the next workout in turn.';

  @override
  String get gymPlanPushPullLegsWeek =>
      'For example: Monday to Saturday in the order below. Rest on Sunday.';

  @override
  String get gymPlanNoEquipment => 'At home, no equipment';

  @override
  String get gymPlanNoEquipmentHelp => 'One workout with your own body weight.';

  @override
  String get gymPlanNoEquipmentWeek =>
      'For example: Monday, Wednesday and Friday.';

  @override
  String get gymPlanDayFullBodyA => 'Full body A';

  @override
  String get gymPlanDayFullBodyB => 'Full body B';

  @override
  String get gymPlanDayUpperA => 'Upper body A';

  @override
  String get gymPlanDayLowerA => 'Lower body A';

  @override
  String get gymPlanDayUpperB => 'Upper body B';

  @override
  String get gymPlanDayLowerB => 'Lower body B';

  @override
  String get gymPlanDayPush => 'Push A';

  @override
  String get gymPlanDayPull => 'Pull A';

  @override
  String get gymPlanDayLegs => 'Legs A';

  @override
  String get gymPlanDayPushB => 'Push B';

  @override
  String get gymPlanDayPullB => 'Pull B';

  @override
  String get gymPlanDayLegsB => 'Legs B';

  @override
  String get gymPlanDayHome => 'At home';

  @override
  String gymPlanSets(int sets, int count) {
    return '$sets × $count';
  }

  @override
  String gymPlanSetsTimed(int sets, int seconds) {
    return '$sets × $seconds s';
  }

  @override
  String get steps => 'Steps';

  @override
  String get stepsNone => 'No steps for today yet';

  @override
  String get stepsOff => 'Not counting. Tap to turn it on.';

  @override
  String get stepsNoneDay => 'No steps';

  @override
  String get stepsManual => 'Entered by you';

  @override
  String get stepsHealthConnect => 'Health Connect';

  @override
  String get stepsSensor => 'Partial (phone sensor)';

  @override
  String stepsEnter(String day) {
    return 'Steps on $day';
  }

  @override
  String get stepsClear => 'Remove my entry';

  @override
  String get stepsPhone => 'Count with this phone';

  @override
  String get stepsPhoneHelp =>
      'Counts while you carry this phone, read whenever you open the app. Steps from before a restart, or from more than a day without opening the app, are missed. Steps after you last opened the app in the evening count for the next day. So the number is an estimate.';

  @override
  String get stepsPhoneDenied =>
      'Android did not allow it. You can allow “Physical activity” in the app\'s settings.';

  @override
  String get stepsPhoneSettings => 'Open settings';

  @override
  String get stepsPhoneMissing =>
      'This phone\'s step counter did not answer. Walk a few steps and try again. Not every phone has one.';

  @override
  String get stepsHealthConnectAsk => 'Read from Health Connect';

  @override
  String get stepsHealthConnectHelp =>
      'Adds up the steps of your watch and other apps without counting any twice.';

  @override
  String get stepsHealthConnectDenied =>
      'Health Connect did not allow reading steps.';

  @override
  String get stepsInfo =>
      'Steps do not change your calorie goal: your activity level already covers everyday walking.';

  @override
  String get progress => 'Progress';

  @override
  String progressDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String progressRange(String from, String to) {
    return '$from – $to. Today is added when it is over.';
  }

  @override
  String progressLogged(int logged, int days) {
    return '$logged of $days days logged';
  }

  @override
  String progressCard(int logged) {
    return 'Last 7 days: $logged logged';
  }

  @override
  String get progressNothing => 'Nothing logged on these days.';

  @override
  String get progressFood => 'Food';

  @override
  String get progressAverage => 'Average eaten';

  @override
  String get progressGoal => 'Average goal';

  @override
  String get progressOnTarget => 'Days within 10% of the goal';

  @override
  String progressOf(int part, int whole) {
    return '$part of $whole';
  }

  @override
  String progressEatenOfGoal(String eaten, String goal) {
    return '$eaten of $goal';
  }

  @override
  String get progressProtein => 'Average protein';

  @override
  String get progressCarbs => 'Average carbs';

  @override
  String get progressFat => 'Average fat';

  @override
  String get progressDayTypes => 'By day type';

  @override
  String get progressWeight => 'Weight';

  @override
  String progressWeightRange(String from, String to) {
    return '$from → $to';
  }

  @override
  String get progressChange => 'Change';

  @override
  String get progressLatest => 'Weighed once';

  @override
  String get progressWorkouts => 'Workouts';

  @override
  String get progressCount => 'Finished';

  @override
  String get progressTime => 'Time';

  @override
  String get progressRecords => 'New records';

  @override
  String get progressStepsAverage => 'Average on days with steps';

  @override
  String get progressStepsDays => 'Days with steps';

  @override
  String get progressStepsPartial => 'Days counted by the phone only (partial)';

  @override
  String progressBefore(String value) {
    return 'before: $value';
  }

  @override
  String progressCardFood(String energy) {
    return '$energy a day';
  }

  @override
  String get recap => 'Weekly recap';

  @override
  String get recapHint => 'Your week as a picture to share';

  @override
  String get recapReady => 'Your weekly recap is ready';

  @override
  String get recapReadyHint => 'See your week and share it';

  @override
  String get recapPrevious => 'Previous week';

  @override
  String get recapNext => 'Next week';

  @override
  String get recapSoFar =>
      'This week so far. The numbers follow what you log until Sunday ends.';

  @override
  String get recapNothing => 'Nothing logged in this week.';

  @override
  String get recapNoWorkouts => 'No workouts in this week.';

  @override
  String get recapNoFood => 'No food logged in this week.';

  @override
  String get recapTraining => 'Training';

  @override
  String get recapNutrition => 'Nutrition';

  @override
  String get recapComplete => 'Complete';

  @override
  String get recapReview => 'Week in review';

  @override
  String get recapStory => 'Story';

  @override
  String get recapPost => 'Post';

  @override
  String get recapDark => 'Dark';

  @override
  String get recapLight => 'Light';

  @override
  String get recapShowWeight => 'Show my weight';

  @override
  String get recapPhotoFirst => 'First photo';

  @override
  String get recapPhotoSecond => 'Second photo';

  @override
  String get recapPhotoRemove => 'Remove photo';

  @override
  String get recapPhotosHint =>
      'Photos are only used for this picture. The app does not keep them.';

  @override
  String get recapPhotoFailed => 'This photo could not be opened.';

  @override
  String get recapBefore => 'Before';

  @override
  String get recapNow => 'Now';

  @override
  String get recapReminder => 'Remind me on Sundays at 7 pm';

  @override
  String get recapShare => 'Share picture';

  @override
  String get recapShareFailed => 'The picture could not be shared.';

  @override
  String recapWorkouts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'workouts',
      one: 'workout',
    );
    return '$_temp0';
  }

  @override
  String get recapTime => 'Training time';

  @override
  String recapHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get recapBurned => 'Calories burned';

  @override
  String recapEstimated(String unit) {
    return '$unit est.';
  }

  @override
  String get recapSteps => 'Steps a day';

  @override
  String get recapActiveDays => 'Active days';

  @override
  String recapOfDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return 'of $_temp0';
  }

  @override
  String recapADay(String unit) {
    return '$unit a day';
  }

  @override
  String recapGoal(String value) {
    return 'Goal $value';
  }

  @override
  String recapDaysLogged(String title, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$title · $_temp0 logged';
  }

  @override
  String get recapProtein => 'Protein';

  @override
  String get recapCarbs => 'Carbs';

  @override
  String get recapFat => 'Fat';

  @override
  String recapOfGoal(String goal) {
    return 'of $goal';
  }

  @override
  String get recapCaloriesOnGoal => 'Calorie goal met';

  @override
  String get recapProteinOnGoal => 'Protein goal met';

  @override
  String get recapCount => 'Workouts';

  @override
  String get recapCaloriesADay => 'Calories a day';

  @override
  String get recapProteinADay => 'Protein a day';

  @override
  String get recapWaterADay => 'Water a day';

  @override
  String get records => 'Personal records';

  @override
  String get recordsHelp => 'See how your strength has grown.';

  @override
  String get recordsTimeline => 'Timeline';

  @override
  String get recordsExercises => 'Exercises';

  @override
  String get recordsEmpty =>
      'No records yet. The first time you do an exercise sets your start; beat it and it shows here.';

  @override
  String get recordsNoExercises =>
      'Your exercises appear here after your first finished workout.';

  @override
  String recordsRepsWith(String weight) {
    return 'Most reps with $weight';
  }

  @override
  String recordsNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new personal records!',
      one: 'New personal record!',
    );
    return '$_temp0';
  }

  @override
  String get recordsProgress => 'Progress';

  @override
  String get recordsChartHint =>
      'Do this exercise in two workouts to see a chart.';

  @override
  String recordsChart(
    String kind,
    String first,
    String firstDay,
    String last,
    String lastDay,
  ) {
    return '$kind: from $first on $firstDay to $last on $lastDay';
  }

  @override
  String get recordsEstimateHint =>
      'Estimated from sets of up to 12 reps. It is not a measured maximum.';

  @override
  String get ideas => 'What can I eat?';

  @override
  String get ideasLeft => 'Left today';

  @override
  String ideasCard(String energy, String protein) {
    return '$energy left · $protein g protein';
  }

  @override
  String ideasCardOver(String energy) {
    return '$energy over today\'s goal';
  }

  @override
  String ideasLeftOf(String left) {
    return '$left left';
  }

  @override
  String ideasOver(String amount) {
    return '$amount over';
  }

  @override
  String ideasEatenOf(String eaten, String goal) {
    return '$eaten of $goal';
  }

  @override
  String ideasGrams(String grams) {
    return '$grams g';
  }

  @override
  String get ideasCalories => 'Calories';

  @override
  String get ideasProtein => 'Protein';

  @override
  String get ideasCarbs => 'Carbs';

  @override
  String get ideasFat => 'Fat';

  @override
  String get ideasEatsAsk => 'What do you eat?';

  @override
  String get ideasEatsAskHelp =>
      'Then the ideas suit you. You can change it any time.';

  @override
  String get ideasEatsEverything => 'Everything';

  @override
  String get ideasEatsEggs => 'Vegetarian with eggs';

  @override
  String get ideasEatsVegetarian => 'Vegetarian';

  @override
  String get ideasPreferences => 'Your food';

  @override
  String get ideasPreferencesAny => 'all ideas';

  @override
  String get ideasPantry => 'What do you have at home?';

  @override
  String get ideasPantryHelp =>
      'Pick some to see only ideas you can make now. Pick none for all ideas.';

  @override
  String get ideasPantryClear => 'Clear';

  @override
  String get ideasDairy => 'Avoid dairy';

  @override
  String get ideasPantryRoti => 'Roti';

  @override
  String get ideasPantryRice => 'Rice';

  @override
  String get ideasPantryDal => 'Dal';

  @override
  String get ideasPantryBeans => 'Rajma, chole';

  @override
  String get ideasPantryPaneer => 'Paneer';

  @override
  String get ideasPantryCurd => 'Curd';

  @override
  String get ideasPantryMilk => 'Milk';

  @override
  String get ideasPantryEggs => 'Eggs';

  @override
  String get ideasPantryChicken => 'Chicken';

  @override
  String get ideasPantryMutton => 'Mutton';

  @override
  String get ideasPantryFish => 'Fish';

  @override
  String get ideasPantrySoya => 'Soya, tofu';

  @override
  String get ideasPantryIdliDosa => 'Idli, dosa';

  @override
  String get ideasPantryOats => 'Oats';

  @override
  String get ideasPantryVegetables => 'Vegetables';

  @override
  String get ideasPantryFruit => 'Fruit';

  @override
  String get ideasPantryNuts => 'Nuts';

  @override
  String get ideasPantryWhey => 'Whey protein';

  @override
  String ideasPiece(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$amount pieces',
      one: '$amount piece',
    );
    return '$_temp0';
  }

  @override
  String ideasCup(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$amount cups',
      one: '$amount cup',
    );
    return '$_temp0';
  }

  @override
  String ideasTeaspoon(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$amount teaspoons',
      one: '$amount teaspoon',
    );
    return '$_temp0';
  }

  @override
  String ideasTablespoon(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$amount tablespoons',
      one: '$amount tablespoon',
    );
    return '$_temp0';
  }

  @override
  String ideasScoop(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$amount scoops',
      one: '$amount scoop',
    );
    return '$_temp0';
  }

  @override
  String ideasTotal(String energy, String protein, String carbs, String fat) {
    return '$energy · $protein g protein · $carbs g carbs · $fat g fat';
  }

  @override
  String ideasAfter(String energy, String protein) {
    return 'After this: $energy, protein $protein';
  }

  @override
  String get ideasReplace => 'Another idea';

  @override
  String ideasAdd(String meal) {
    return 'Add to $meal';
  }

  @override
  String get ideasNone =>
      'Nothing fits what you picked. Try more foods or another meal.';

  @override
  String get ideasDone =>
      'You have reached today\'s calories, so there is nothing to suggest. Going a little over on one day is fine.';

  @override
  String get ideasNote =>
      'Values come from the app\'s food catalog (USDA). Your own cooking differs, most of all in oil. If you have an allergy, check every ingredient. These are ideas, not medical advice.';

  @override
  String get muscles => 'Muscle map';

  @override
  String get musclesHelp => 'See what you trained and what may be ready again.';

  @override
  String get musclesFront => 'Front';

  @override
  String get musclesBack => 'Back';

  @override
  String get musclesTap => 'Tap a muscle to see its history.';

  @override
  String musclesFigure(String side) {
    return 'Body, $side. Every muscle is listed below.';
  }

  @override
  String get musclesAll => 'All muscles';

  @override
  String get muscleFrontDelts => 'Front shoulders';

  @override
  String get muscleSideDelts => 'Side shoulders';

  @override
  String get muscleRearDelts => 'Rear shoulders';

  @override
  String get muscleBiceps => 'Biceps';

  @override
  String get muscleTriceps => 'Triceps';

  @override
  String get muscleForearms => 'Forearms';

  @override
  String get muscleUpperBack => 'Upper back';

  @override
  String get muscleLats => 'Lats';

  @override
  String get muscleLowerBack => 'Lower back';

  @override
  String get muscleAbs => 'Abs';

  @override
  String get muscleObliques => 'Obliques';

  @override
  String get muscleQuads => 'Quadriceps';

  @override
  String get muscleHamstrings => 'Hamstrings';

  @override
  String get muscleGlutes => 'Glutes';

  @override
  String get muscleCalves => 'Calves';

  @override
  String get muscleRecent => 'Recently trained';

  @override
  String get muscleSoon => 'Training again soon';

  @override
  String get muscleRecovered => 'Potentially recovered';

  @override
  String get muscleNoData => 'Not enough data';

  @override
  String get musclesNote =>
      'This is an estimate from the time since your last workout, not a measurement of your body. A muscle is recently trained for 24 hours and potentially recovered after 48, or after 72 if you did 8 or more sets. How you feel counts more: if a muscle is sore, give it more time.';

  @override
  String muscleAgoHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hours ago',
      one: '1 hour ago',
      zero: 'less than an hour ago',
    );
    return '$_temp0';
  }

  @override
  String muscleAgoDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String muscleFrom(String time) {
    return 'Potentially recovered from $time';
  }

  @override
  String get muscleNever => 'No finished sets for this muscle yet.';

  @override
  String get muscleLast => 'Last trained';

  @override
  String get muscleWeek => 'Sets in the last 7 days';

  @override
  String get muscleOften => 'Workouts in the last 4 weeks';

  @override
  String muscleSets(num count, String sets) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$sets sets',
      one: '1 set',
    );
    return '$_temp0';
  }

  @override
  String muscleVolume(String weight) {
    return '$weight volume';
  }

  @override
  String get muscleHalf =>
      'Where this muscle only helps, a set and its volume count half.';

  @override
  String get musclesUnknown => 'Not on the map yet';

  @override
  String get musclesUnknownHelp =>
      'Choose what these exercises train, so they count here.';

  @override
  String get musclesChoose => 'What does it train?';

  @override
  String musclesChooseHelp(String exercise) {
    return '$exercise: pick the main muscles.';
  }

  @override
  String get musclesTrained => 'Muscles trained';

  @override
  String get musclesNotChosen => 'Not chosen yet';

  @override
  String get weekTitle => 'Your week';

  @override
  String get weekPlan => 'Plan your week';

  @override
  String get weekPlanHelp =>
      'Pick your training days. If you miss one, get a new week suggested.';

  @override
  String get weekDone => 'Done';

  @override
  String get weekMissed => 'Missed';

  @override
  String get weekSkipped => 'Left out';

  @override
  String get weekPlanned => 'Planned';

  @override
  String get weekToday => 'Today';

  @override
  String get weekRest => 'Rest';

  @override
  String weekMissedOne(String workout, String day) {
    return 'You missed $workout on $day.';
  }

  @override
  String weekMissedMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You missed $count workouts this week.',
      one: 'You missed 1 workout this week.',
    );
    return '$_temp0';
  }

  @override
  String get weekSee => 'See a new week';

  @override
  String get weekSuggested => 'Suggested for the rest of the week';

  @override
  String weekMoved(String day) {
    return 'was $day';
  }

  @override
  String weekLeaveOut(String workouts) {
    return 'Leave out $workouts.';
  }

  @override
  String get weekCovered =>
      'Your other workouts this week train the same muscles.';

  @override
  String get weekNoRoom =>
      'There is no day left that gives your muscles enough rest. Leaving a workout out is fine: go on with the next one.';

  @override
  String get weekNoDouble =>
      'No workout gets longer to make up for a missed one.';

  @override
  String get weekRules =>
      'The suggestion keeps one workout a day, no more days in a row than your plan has, and 48 hours between workouts for the same muscle, or 72 after 8 or more sets. This is a rule of thumb; how you feel counts more.';

  @override
  String get weekAccept => 'Use this week';

  @override
  String get weekKeep => 'Keep my week';

  @override
  String get weekKeepHelp =>
      'Keeping it leaves the missed workout out and moves nothing.';

  @override
  String get weekUndo => 'Go back to my plan';

  @override
  String get weekChanged =>
      'You changed this week. Next week follows your plan again.';

  @override
  String get weekSaved => 'Your week is saved.';

  @override
  String get weekEdit => 'Change the plan';

  @override
  String get weekStop => 'Stop planning';

  @override
  String get weekStopAsk =>
      'Stop planning your week? Your routines and workouts stay.';

  @override
  String get weekDays => 'On which days do you train?';

  @override
  String get weekWhat => 'What do you train?';

  @override
  String get weekOwn => 'My routines';

  @override
  String get weekOwnHelp => 'Tap them in the order you do them.';

  @override
  String get weekOwnEmpty =>
      'You have no routines yet. Make one in the Gym tab, or pick a ready-made plan.';

  @override
  String get weekPreview => 'This is your week';

  @override
  String get weekPreviewNext =>
      'With more or fewer workouts than days, the next week goes on where this one ends.';

  @override
  String get weekEmpty =>
      'No workouts planned this week. Your plan starts again on Monday.';

  @override
  String get photos => 'Progress photos';

  @override
  String get photosHelp =>
      'See your change over time. Photos stay on this phone.';

  @override
  String get photosPrivate =>
      'Only on this phone. No upload, no AI, not in your gallery.';

  @override
  String get photosEmpty =>
      'No photos yet. Take one from the front, the side and the back about once a month: same place, same light, same distance.';

  @override
  String get photosNone => 'No photos from this angle yet.';

  @override
  String get photosAll => 'All';

  @override
  String get photoFront => 'Front';

  @override
  String get photoSide => 'Side';

  @override
  String get photoBack => 'Back';

  @override
  String get photosAdd => 'Add a photo';

  @override
  String get photosCamera => 'Take a photo';

  @override
  String get photosGallery => 'Choose from the gallery';

  @override
  String get mealPhotos => 'Meal pictures';

  @override
  String get mealPhotoAdd => 'Add a picture';

  @override
  String get mealPhotoEdit => 'Edit picture';

  @override
  String get mealPhotoName => 'Name of the meal';

  @override
  String mealPhotoOpen(String name) {
    return 'Open the picture of $name';
  }

  @override
  String get mealPhotosEmpty => 'No pictures yet. Take one of your next meal.';

  @override
  String get mealPhotosPrivate =>
      'Your meals, to look back at. They stay on this phone and are in your backup.';

  @override
  String get photosGalleryHelp =>
      'The app makes its own copy. The one in your gallery stays there.';

  @override
  String get photosCompare => 'Compare';

  @override
  String get photosPickFailed =>
      'The photo could not be opened. If you refused access to the camera, you can allow it in the phone\'s settings.';

  @override
  String get photoNew => 'New photo';

  @override
  String get photoEdit => 'Change the photo\'s details';

  @override
  String get photoAnother => 'Another photo';

  @override
  String get photoAdjustHelp =>
      'Drag the photo with one finger, zoom with two. Only the part you see is kept.';

  @override
  String get photoAngle => 'From where was it taken?';

  @override
  String get photoDay => 'Taken on';

  @override
  String photoLabel(String angle, String day) {
    return '$angle, $day';
  }

  @override
  String get photoDelete => 'Delete the photo';

  @override
  String get photoDeleteAsk => 'Delete this photo? It cannot be brought back.';

  @override
  String get photoGone => 'This photo\'s file is gone.';

  @override
  String get photosBackup => 'Put photos in my backup file';

  @override
  String get photosBackupHelp =>
      'Off unless you turn it on. The file is not protected: whoever has it can see your photos.';

  @override
  String get photosCompareNeed =>
      'Add two photos from the same angle on different days to compare them.';

  @override
  String get photoBefore => 'Before';

  @override
  String get photoAfter => 'After';

  @override
  String get photoChooseBefore => 'Choose the photo before';

  @override
  String get photoChooseAfter => 'Choose the photo after';

  @override
  String photoSpanMonths(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months months',
      one: '1 month',
    );
    return '$_temp0';
  }

  @override
  String get photoSpanFirst => 'Since the start';

  @override
  String photosBetween(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days apart',
      one: '1 day apart',
    );
    return '$_temp0';
  }

  @override
  String get photosAlign =>
      'Pinch and drag a photo to line it up with the other. The photo itself does not change.';

  @override
  String get photosShare => 'Share the comparison';

  @override
  String get photosShareAsk =>
      'This picture shows your body. It leaves the app and goes where you send it. Share it?';

  @override
  String get photosShareYes => 'Share';

  @override
  String get photosShareFailed => 'The picture could not be shared.';

  @override
  String gymGoal(String goal) {
    return 'Plan: $goal';
  }

  @override
  String gymGoalReps(String range) {
    return '$range reps';
  }

  @override
  String gymGoalSeconds(String range) {
    return '$range s';
  }

  @override
  String get planImport => 'Import my plan (PDF)';

  @override
  String get planImportHelp => 'Reads your workouts and meals from a PDF';

  @override
  String get planImportHow =>
      'Choose the PDF with your workout plan, your diet, or both. The app finds the training days, exercises, meals and calories in it. You check everything before it is saved.';

  @override
  String get planImportPrivate =>
      'The file is read on this phone. It is not sent anywhere, and the app does not keep it.';

  @override
  String get planImportPick => 'Choose PDF';

  @override
  String get planImportOther => 'Choose another PDF';

  @override
  String get planImportReading => 'Reading your plan…';

  @override
  String get planImportLocked =>
      'This PDF is locked with a password. Save a copy without one and try again.';

  @override
  String get planImportNoText =>
      'This PDF holds only pictures, like a scan or photos. The app cannot read text in pictures. Use the PDF you get from Word, Google Docs or a website.';

  @override
  String get planImportUnreadable =>
      'This file could not be read. Check that it is a PDF and that it opens on your phone.';

  @override
  String get planImportNothing =>
      'No workouts or meals were found in this PDF. The app looks for training days with exercises like “Squat: 3 × 8–12”, and for a table of meals with calories.';

  @override
  String get planImportCheck =>
      'Check what was found. Tap anything to change it. Nothing is saved until you tap Save.';

  @override
  String get planImportWorkouts => 'Workouts';

  @override
  String get planImportNoWorkouts => 'No workouts were found in this PDF.';

  @override
  String get planImportMeals => 'Meals';

  @override
  String get planImportNoMeals => 'No meals were found in this PDF.';

  @override
  String get planImportMealsHelp =>
      'Calories and macros are the numbers written in your plan. Each meal is saved as one entry.';

  @override
  String planImportSets(int stated, int found) {
    return 'The plan says $stated sets for this day, but $found were found. Please compare.';
  }

  @override
  String planImportInPlan(String name) {
    return 'In your plan: $name';
  }

  @override
  String get planImportNew => 'New exercise, added to your list';

  @override
  String get planImportChoose => 'Not known. Tap to choose the exercise.';

  @override
  String get planImportNoKcal => 'No calories in the plan. Tap to add them.';

  @override
  String get planImportWeek => 'Use as my week plan';

  @override
  String get planImportWeekHelp =>
      'Each workout gets its day in the Gym tab. Replaces the week plan you have now.';

  @override
  String get planImportGoal => 'Use as my daily goal';

  @override
  String planImportGoalHelp(String numbers) {
    return '$numbers. Replaces the goals you have now.';
  }

  @override
  String get planImportAgain =>
      'Replaces the plan you imported before, with any changes you made to it.';

  @override
  String get planImportFix =>
      'Finish the entries marked in red, or remove them.';

  @override
  String get planImportSaved =>
      'Your plan is saved. Workouts are in the Gym tab, meals under Add, Meal templates.';

  @override
  String get planImportDay => 'My plan: whole day';

  @override
  String get planImportOr => 'Your plan allows a choice';

  @override
  String get planImportOtherExercise => 'Choose another exercise';

  @override
  String get planImportSetsLabel => 'Sets';

  @override
  String get planImportFrom => 'From';

  @override
  String get planImportTo => 'To';

  @override
  String get planImportRemove => 'Remove from the import';

  @override
  String get planImportDone => 'Done';

  @override
  String get planImportFood => 'Food';

  @override
  String get planImportKcal => 'Calories (kcal)';

  @override
  String get planImportProtein => 'Protein (g)';

  @override
  String get planImportCarbs => 'Carbs (g)';

  @override
  String get planImportFat => 'Fat (g)';

  @override
  String get liveSlideStart => 'Slide to start';

  @override
  String get liveSlideDone => 'Slide when the set is done';

  @override
  String get liveSlideSave => 'Slide to save the set';

  @override
  String get liveSlideFinish => 'Slide to finish';

  @override
  String liveExercise(int number, int total) {
    return 'Exercise $number of $total';
  }

  @override
  String get livePrevious => 'Previous exercise';

  @override
  String get liveNext => 'Next exercise';

  @override
  String liveSet(int number) {
    return 'Set $number';
  }

  @override
  String liveSetsDone(int total) {
    return 'of $total sets';
  }

  @override
  String get liveRest => 'rest';

  @override
  String get liveRestStart => 'Rest timer';

  @override
  String get liveRestStop => 'Skip';

  @override
  String liveRestSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String get liveRestLess => '15 seconds less rest';

  @override
  String get liveRestMore => '15 seconds more rest';

  @override
  String get restStart => 'Start';

  @override
  String get restStop => 'Stop';

  @override
  String restLast(String time) {
    return 'Last rest: $time';
  }

  @override
  String liveLast(String set) {
    return 'Last time: $set';
  }

  @override
  String get liveWeight => 'Weight';

  @override
  String get liveAllSets => 'All sets';

  @override
  String liveBar(String bar) {
    return '$bar bar';
  }

  @override
  String livePlates(String bar, String plates) {
    return '$bar bar, on each side $plates';
  }

  @override
  String get gymTools => 'More';

  @override
  String get music => 'Music';

  @override
  String get musicHelp =>
      'The songs on your phone, with a playlist for the gym';

  @override
  String get musicGym => 'Gym playlist';

  @override
  String get musicWarmUp => 'Warm-up';

  @override
  String get musicAll => 'All songs';

  @override
  String get musicChoose => 'Choose your songs';

  @override
  String get musicPlay => 'Play';

  @override
  String get musicPause => 'Pause';

  @override
  String get musicNext => 'Next song';

  @override
  String get musicPrevious => 'Previous song';

  @override
  String get musicShuffle => 'Shuffle';

  @override
  String get musicRepeat => 'Repeat';

  @override
  String get musicRepeatAll => 'Repeating all songs';

  @override
  String get musicRepeatOne => 'Repeating this song';

  @override
  String get musicAdd => 'Add songs';

  @override
  String get musicEmpty => 'No songs in this playlist yet.';

  @override
  String get musicWelcome => 'Train to your own songs';

  @override
  String get musicWelcomeHelp =>
      'PhysiqueOS plays the songs saved on your phone. Nothing is uploaded. Android asks you first.';

  @override
  String get musicAllow => 'Allow access';

  @override
  String get musicRefused =>
      'PhysiqueOS may not see your songs. In the phone\'s settings, open Permissions and allow music and audio.';

  @override
  String get musicSettings => 'Open settings';

  @override
  String get musicNone => 'No songs on this phone';

  @override
  String get musicNoneHelp =>
      'Copy or download music files to your phone. Songs inside apps such as Spotify cannot be played here.';

  @override
  String get musicLookAgain => 'Look again';

  @override
  String get musicFailed => 'This song cannot be played.';

  @override
  String musicSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0';
  }

  @override
  String musicPlace(int number, int count) {
    return 'Song $number of $count';
  }

  @override
  String get diaryMonth => 'Shows or hides the month';

  @override
  String get diaryLogged => 'food logged';

  @override
  String diaryEaten(String unit) {
    return '$unit eaten';
  }

  @override
  String diaryLeft(String unit) {
    return '$unit left';
  }

  @override
  String diaryOver(String unit) {
    return '$unit over';
  }

  @override
  String get diaryTimeline => 'Timeline';

  @override
  String get diaryDetails => 'Details';

  @override
  String diaryProtein(int grams) {
    return '$grams g protein';
  }

  @override
  String get diaryLog => 'Log';

  @override
  String diaryLogFood(String food) {
    return 'Log $food';
  }

  @override
  String get diaryEdit => 'Edit';

  @override
  String diaryEditFood(String food) {
    return 'Edit $food';
  }

  @override
  String get diaryEditTitle => 'Edit meal';

  @override
  String get diaryEditHelp =>
      'Untick what you did not eat, or change an amount. This changes only this day, not your plan.';

  @override
  String diaryEditAbout(String energy) {
    return 'about $energy';
  }

  @override
  String get diaryEditUnknown => 'Not in the food database';

  @override
  String get diaryEditEaten => 'What you ate';

  @override
  String get diaryEditNumbers => 'Tap a number to change it.';

  @override
  String get diaryEditTakenOff =>
      'Your changes are counted with values from the food database, so this is an estimate. Tap a number to change it.';

  @override
  String get diaryEditAddFood => 'Add food';

  @override
  String get diaryEditSearch => 'Search foods';

  @override
  String diaryEditStillCounted(String foods) {
    return 'Not in the food database, so the numbers above do not follow: $foods. Tap a number to change it.';
  }

  @override
  String get diaryEditCalories => 'Calories';

  @override
  String get diaryEditProtein => 'Protein';

  @override
  String get diaryEditCarbs => 'Carbs';

  @override
  String get diaryEditFat => 'Fat';

  @override
  String get diaryEditLog => 'Log what I ate';

  @override
  String get diaryEditSave => 'Save';

  @override
  String get diaryEditAmount => 'Change the amount';

  @override
  String get diaryEditRemove => 'Remove from this day';

  @override
  String diaryPutBack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Put back $count removed meals',
      one: 'Put back 1 removed meal',
    );
    return '$_temp0';
  }

  @override
  String get diaryAdd => 'Add food';

  @override
  String get diaryEmpty => 'Nothing logged yet.';

  @override
  String get trendsMonth => 'Month';

  @override
  String get trendsFourMonths => '4 months';

  @override
  String get trendsYear => 'Year';

  @override
  String get trendsDays => 'Your training days';

  @override
  String get trendsDaysHelp => 'The stronger the red, the more sets you did';

  @override
  String trendsDaysSpoken(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days with a workout',
      one: '1 day with a workout',
    );
    return '$_temp0 since $day';
  }

  @override
  String get trendsDaysEmpty =>
      'No workouts in this time yet. A day lights up when you finish one.';

  @override
  String get trendsWeeks => 'Weeks in a row';

  @override
  String trendsLongest(int weeks) {
    return 'Longest: $weeks';
  }

  @override
  String get trendsWorkouts => 'Workouts';

  @override
  String trendsSince(String day) {
    return 'Since $day';
  }

  @override
  String trendsGoal(String weight) {
    return 'Goal: $weight';
  }

  @override
  String trendsGained(String gained, String left) {
    return '$gained gained, $left to go';
  }

  @override
  String trendsLost(String lost, String left) {
    return '$lost lost, $left to go';
  }

  @override
  String trendsLeft(String left) {
    return '$left to go';
  }

  @override
  String get trendsWeightNone => 'Log your weight to see it here.';

  @override
  String get trendsNoGoal =>
      'Set a target weight under You to see how far you are.';

  @override
  String get trendsBest => 'Best sets';

  @override
  String get trendsBestAll => 'All records';

  @override
  String trendsBestSet(String weight, int reps) {
    return '$weight for $reps';
  }

  @override
  String trendsBestReps(int reps) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps reps',
      one: '1 rep',
    );
    return '$_temp0';
  }

  @override
  String get trendsFood => 'Food and weight';

  @override
  String get youGoal => 'Daily goal';

  @override
  String get youWorkoutPlan => 'Workout plan';

  @override
  String youDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get youNoPlan => 'Not set';

  @override
  String get youPlanPdf => 'Plan from PDF';

  @override
  String get youAdded => 'Added';

  @override
  String get youSteps => 'Count my steps';

  @override
  String get youSounds => 'Tap sounds';

  @override
  String get youMusic => 'Music while training';

  @override
  String get youUnits => 'Units';

  @override
  String get youBackup => 'Backup and privacy';

  @override
  String get youAllSettings => 'All settings';

  @override
  String get youAbout => 'About you';

  @override
  String get pictureOpen => 'Open your photo';

  @override
  String get pictureAdjust => 'Move and zoom';

  @override
  String get pictureAdjustHelp =>
      'Drag the photo with one finger, zoom with two. Your whole photo is kept, so you can change this later.';

  @override
  String get pictureZoom => 'Zoom';

  @override
  String get pictureTurn => 'Turn';

  @override
  String get pictureRemoveAsk => 'Remove your photo?';

  @override
  String youWeightGoal(String weight, String goal) {
    return '$weight, goal $goal';
  }

  @override
  String get addTitle => 'Add';

  @override
  String get addClose => 'Close';

  @override
  String get addSearch => 'Search food';

  @override
  String get addMeal => 'Meal';

  @override
  String get addScan => 'Scan';

  @override
  String get addRecent => 'Eaten lately';

  @override
  String addWater(String amount) {
    return 'Add $amount';
  }

  @override
  String get addWaterUndo => 'Undo last';

  @override
  String get addActivity => 'Other activity';

  @override
  String get addActivityHelp => 'Running, cycling, yoga and more';

  @override
  String get cloudTitle => 'Google backup';

  @override
  String get cloudOff => 'Off. Sign in to keep your data safe';

  @override
  String get cloudHero => 'Keep your data safe';

  @override
  String get cloudHeroText =>
      'Sign in with Google and the app saves a backup to your own Google Drive, by itself.';

  @override
  String get cloudPointRestore =>
      'New phone or new install? Sign in and get your data back.';

  @override
  String get cloudPointFolder =>
      'The app sees only the files it made, nothing else in your Drive.';

  @override
  String get cloudPointPhotos => 'Progress photos are never uploaded.';

  @override
  String get cloudSignIn => 'Sign in with Google';

  @override
  String get cloudOptional => 'The whole app works without signing in.';

  @override
  String get cloudSaved => 'Your data is saved';

  @override
  String get cloudSaving => 'Working…';

  @override
  String get cloudNotYet => 'Not saved yet';

  @override
  String get cloudFailed => 'The last backup did not work';

  @override
  String cloudLast(String when) {
    return 'Last backup: $when';
  }

  @override
  String cloudToday(String time) {
    return 'Today, $time';
  }

  @override
  String cloudYesterday(String time) {
    return 'Yesterday, $time';
  }

  @override
  String get cloudNow => 'Back up now';

  @override
  String get cloudSignInAgain => 'Sign in again';

  @override
  String get cloudRestore => 'Restore a backup';

  @override
  String get cloudMealPictures => 'Meal pictures too';

  @override
  String get cloudHelp =>
      'Saved by itself when you leave the app. The last 7 days are kept in the folder “PhysiqueOS” in your Drive.';

  @override
  String get cloudHelpPictures =>
      'With pictures the backup is much bigger, so it is saved once a day.';

  @override
  String get cloudSignOut => 'Sign out';

  @override
  String get cloudSignOutAsk =>
      'New data will not be saved any more. The backups you have stay in your Drive.';

  @override
  String get cloudChoose => 'Choose a backup';

  @override
  String get cloudFound => 'We found your backup';

  @override
  String get cloudFoundText =>
      'Choose the one to restore, or close this to keep only what is on this phone.';

  @override
  String get cloudFromHere => 'From this phone';

  @override
  String get cloudFromElsewhere =>
      'From an earlier install, another phone or another profile';

  @override
  String get cloudNone => 'There is no backup in this Google account yet.';

  @override
  String get cloudRestoreAsk => 'Restore this backup?';

  @override
  String cloudRestoreAskText(String when) {
    return '$when\n\nIts entries are added to this phone. An entry that is in both is replaced by the one from the backup.';
  }

  @override
  String get cloudRestoreButton => 'Restore';

  @override
  String get cloudRestored => 'Your data is back.';

  @override
  String get cloudRestoredNoProfile =>
      'Your data is back. Only a few questions about you are left.';

  @override
  String get cloudSavedNow => 'Backup saved.';

  @override
  String get cloudSetupRestore => 'Continue with Google';

  @override
  String get cloudSetupRestoreHelp =>
      'Used the app before? Get your data back.';

  @override
  String get cloudProblemCancelled =>
      'Signing in with Google was not finished.';

  @override
  String get cloudProblemOffline =>
      'Google could not be reached. Check your internet.';

  @override
  String get cloudProblemNotSetUp =>
      'Google does not know this app yet. Its Google setup is not finished.';

  @override
  String get cloudProblemSignIn => 'Google wants you to sign in again.';

  @override
  String get cloudProblemFull =>
      'Your Google Drive is full. Free some space there.';

  @override
  String get cloudProblemUnreadable =>
      'This backup cannot be read. Try another one, or update the app.';

  @override
  String get cloudProblemSample => 'This is sample data. It is not saved.';

  @override
  String get cloudProblemOther => 'That did not work. Please try again.';

  @override
  String get youtube => 'YouTube';

  @override
  String get youtubeHelp => 'Search, keep and play videos for the gym';

  @override
  String get youtubeSearch => 'Search YouTube or paste a link';

  @override
  String get youtubePaste => 'Add the copied link';

  @override
  String get youtubeEmpty =>
      'Nothing here yet. Search above, or in YouTube tap Share and choose PhysiqueOS. The video plays while it is on the screen.';

  @override
  String get youtubeChoose => 'Choose a video';

  @override
  String get youtubeVideo => 'YouTube video';

  @override
  String get youtubeOpenOne => 'Open a video to add it';

  @override
  String get youtubeAdd => 'Add to my list';

  @override
  String get youtubeRemove => 'Remove from my list';

  @override
  String youtubeAdded(String title) {
    return 'Added: $title';
  }

  @override
  String get youtubeNoLink =>
      'That is not a link to a YouTube video or playlist.';

  @override
  String get youtubeNotFound =>
      'YouTube cannot find this video, or it is private.';

  @override
  String get youtubeNotAllowed =>
      'The owner lets this one play on YouTube only.';

  @override
  String get youtubeOffline =>
      'YouTube cannot be reached. Check your internet.';

  @override
  String get youtubeFailed => 'This video does not play here.';

  @override
  String get youtubeOpen => 'Open in YouTube';

  @override
  String get musicYouTube => 'YouTube Music';

  @override
  String get musicYouTubeIdle =>
      'Nothing is playing. Open it and choose a song.';

  @override
  String get musicYouTubeMissing =>
      'YouTube Music is not on this phone, or it is turned off. Install it to control your songs from the Gym.';

  @override
  String get musicYouTubeInstall => 'Install YouTube Music';

  @override
  String get musicYouTubeOpen => 'Open YouTube Music';

  @override
  String get musicYouTubeAccess =>
      'To show the song here, turn on notification access for PhysiqueOS. It reads no notifications.';

  @override
  String get musicYouTubeRestricted =>
      'Greyed out? In the phone\'s Settings open Apps, PhysiqueOS, the three dots, then Allow restricted settings.';
}
