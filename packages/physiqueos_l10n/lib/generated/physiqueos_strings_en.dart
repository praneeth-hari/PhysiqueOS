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
  String get splashHi => 'Hi!';

  @override
  String splashHiName(String name) {
    return 'Hi $name!';
  }

  @override
  String get splashReady => 'Ready to train?';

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
  String get backupCsvNote =>
      'CSV also leaves out your targets, diet, templates, workouts, steps, water, fasting, weight log and own foods. Use JSON to back up or to move to another phone.';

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
  String get gymTab => 'Gym';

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
  String get gymWarmUp => 'Warm-up';

  @override
  String get gymWarmUpToggle => 'Warm-up set on or off';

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
  String get gymDeleteAsk =>
      'Delete this workout? Its activity in your diary stays; you can remove it there.';

  @override
  String get gymSaveRoutine => 'Save as routine';

  @override
  String get gymEdit => 'Edit sets';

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
      'This phone\'s step counter did not answer. Not every phone has one.';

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
}
