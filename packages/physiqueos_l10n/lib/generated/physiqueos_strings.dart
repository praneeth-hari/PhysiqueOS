// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.
// GENERATED CODE - DO NOT MODIFY BY HAND

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'physiqueos_strings_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of PhysiqueStrings
/// returned by `PhysiqueStrings.of(context)`.
///
/// Applications need to include `PhysiqueStrings.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/physiqueos_strings.dart';
///
/// return MaterialApp(
///   localizationsDelegates: PhysiqueStrings.localizationsDelegates,
///   supportedLocales: PhysiqueStrings.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the PhysiqueStrings.supportedLocales
/// property.
abstract class PhysiqueStrings {
  PhysiqueStrings(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static PhysiqueStrings of(BuildContext context) {
    return Localizations.of<PhysiqueStrings>(context, PhysiqueStrings)!;
  }

  static const LocalizationsDelegate<PhysiqueStrings> delegate =
      _PhysiqueStringsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @recompositionName.
  ///
  /// In en, this message translates to:
  /// **'Body recomposition'**
  String get recompositionName;

  /// No description provided for @recompositionShort.
  ///
  /// In en, this message translates to:
  /// **'Lose fat and gain muscle at a steady weight'**
  String get recompositionShort;

  /// No description provided for @recompositionWhat.
  ///
  /// In en, this message translates to:
  /// **'What is this?'**
  String get recompositionWhat;

  /// No description provided for @recompositionIntro.
  ///
  /// In en, this message translates to:
  /// **'Body recomposition means losing fat and gaining muscle at the same time. Your weight may hardly change, while your body gets leaner and stronger.'**
  String get recompositionIntro;

  /// No description provided for @recompositionYourDay.
  ///
  /// In en, this message translates to:
  /// **'What the app sets for you'**
  String get recompositionYourDay;

  /// No description provided for @recompositionCalories.
  ///
  /// In en, this message translates to:
  /// **'{energy} a day: about what you burn, so your weight stays steady.'**
  String recompositionCalories(String energy);

  /// No description provided for @recompositionProtein.
  ///
  /// In en, this message translates to:
  /// **'{grams} g of protein a day, or {perKg} g per kg of body weight.'**
  String recompositionProtein(String perKg, String grams);

  /// No description provided for @recompositionRest.
  ///
  /// In en, this message translates to:
  /// **'{fat} g of fat and {carbs} g of carbs make up the rest.'**
  String recompositionRest(String fat, String carbs);

  /// No description provided for @recompositionChange.
  ///
  /// In en, this message translates to:
  /// **'You can change these in Settings > Goals > Targets.'**
  String get recompositionChange;

  /// No description provided for @recompositionOwnTargets.
  ///
  /// In en, this message translates to:
  /// **'You have set your own targets. They stay as they are.'**
  String get recompositionOwnTargets;

  /// No description provided for @recompositionProteinIdea.
  ///
  /// In en, this message translates to:
  /// **'For this goal, about {grams} g of protein a day is a good aim. Check it in Settings > Goals > Targets.'**
  String recompositionProteinIdea(String grams);

  /// No description provided for @recompositionHow.
  ///
  /// In en, this message translates to:
  /// **'How it works'**
  String get recompositionHow;

  /// No description provided for @recompositionHowTrain.
  ///
  /// In en, this message translates to:
  /// **'Lift weights or do bodyweight strength training 2 to 4 times a week, and slowly make it harder. Without this it does not work.'**
  String get recompositionHowTrain;

  /// No description provided for @recompositionHowEat.
  ///
  /// In en, this message translates to:
  /// **'Eat about as much as you burn. A big calorie cut makes it hard to build muscle. For a little faster fat loss, a cut of 100 to 200 kcal a day is enough.'**
  String get recompositionHowEat;

  /// No description provided for @recompositionHowProtein.
  ///
  /// In en, this message translates to:
  /// **'Eat enough protein, 1.6 to 2.2 g per kg of body weight a day, spread over your meals.'**
  String get recompositionHowProtein;

  /// No description provided for @recompositionHowMeasure.
  ///
  /// In en, this message translates to:
  /// **'Be patient: it takes months, not weeks. The scale shows little, so follow your waist, photos and how much you lift.'**
  String get recompositionHowMeasure;

  /// No description provided for @recompositionWho.
  ///
  /// In en, this message translates to:
  /// **'Who it suits'**
  String get recompositionWho;

  /// No description provided for @recompositionWhoGood.
  ///
  /// In en, this message translates to:
  /// **'It works best if you are new to strength training, are coming back after a break, or have more fat to lose.'**
  String get recompositionWhoGood;

  /// No description provided for @recompositionWhoHard.
  ///
  /// In en, this message translates to:
  /// **'It is slower if you are already lean and have trained for years. Then losing or gaining weight in turns is often easier.'**
  String get recompositionWhoHard;

  /// No description provided for @recompositionCareful.
  ///
  /// In en, this message translates to:
  /// **'Ask a doctor first'**
  String get recompositionCareful;

  /// No description provided for @recompositionCarefulText.
  ///
  /// In en, this message translates to:
  /// **'If you have kidney disease, are pregnant or breastfeeding, are under 18, or have had an eating disorder, talk to a doctor or dietitian before you choose this goal.'**
  String get recompositionCarefulText;

  /// No description provided for @recompositionChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose this goal'**
  String get recompositionChoose;

  /// No description provided for @todayHi.
  ///
  /// In en, this message translates to:
  /// **'Hi {name},'**
  String todayHi(String name);

  /// No description provided for @todayHiThere.
  ///
  /// In en, this message translates to:
  /// **'Hi there,'**
  String get todayHiThere;

  /// No description provided for @todayReady.
  ///
  /// In en, this message translates to:
  /// **'ready to train?'**
  String get todayReady;

  /// No description provided for @todayRunning.
  ///
  /// In en, this message translates to:
  /// **'keep going!'**
  String get todayRunning;

  /// No description provided for @todayDone.
  ///
  /// In en, this message translates to:
  /// **'well done today!'**
  String get todayDone;

  /// No description provided for @todayRest.
  ///
  /// In en, this message translates to:
  /// **'today is a rest day.'**
  String get todayRest;

  /// No description provided for @todaySetsLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{set} other{sets}}'**
  String todaySetsLabel(int count);

  /// No description provided for @todayExercisesLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{exercise} other{exercises}}'**
  String todayExercisesLabel(int count);

  /// No description provided for @todayStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get todayStart;

  /// No description provided for @todayResume.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get todayResume;

  /// No description provided for @todayPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get todayPlan;

  /// No description provided for @todayWater.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get todayWater;

  /// No description provided for @widgetAddFood.
  ///
  /// In en, this message translates to:
  /// **'Add food'**
  String get widgetAddFood;

  /// No description provided for @todayMacro.
  ///
  /// In en, this message translates to:
  /// **'{eaten} of {goal} g'**
  String todayMacro(String eaten, String goal);

  /// No description provided for @todayOfGoal.
  ///
  /// In en, this message translates to:
  /// **'of {goal}'**
  String todayOfGoal(String goal);

  /// No description provided for @todayNext.
  ///
  /// In en, this message translates to:
  /// **'Next: {weekday}, {workout}'**
  String todayNext(String weekday, String workout);

  /// No description provided for @todayWeekOver.
  ///
  /// In en, this message translates to:
  /// **'You are through with this week’s plan.'**
  String get todayWeekOver;

  /// No description provided for @todayProfile.
  ///
  /// In en, this message translates to:
  /// **'Your profile'**
  String get todayProfile;

  /// No description provided for @todayEaten.
  ///
  /// In en, this message translates to:
  /// **'{eaten} of {goal} eaten'**
  String todayEaten(String eaten, String goal);

  /// No description provided for @todayBurned.
  ///
  /// In en, this message translates to:
  /// **'{amount} burned'**
  String todayBurned(String amount);

  /// No description provided for @nameHi.
  ///
  /// In en, this message translates to:
  /// **'Hi {name}!'**
  String nameHi(String name);

  /// No description provided for @nameAsk.
  ///
  /// In en, this message translates to:
  /// **'What should we call you?'**
  String get nameAsk;

  /// No description provided for @nameAskHelp.
  ///
  /// In en, this message translates to:
  /// **'The app greets you by name when it opens. Your name stays on this phone.'**
  String get nameAskHelp;

  /// No description provided for @nameNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get nameNotNow;

  /// No description provided for @creditDeveloper.
  ///
  /// In en, this message translates to:
  /// **'Developed by {name}'**
  String creditDeveloper(String name);

  /// No description provided for @creditUpstream.
  ///
  /// In en, this message translates to:
  /// **'Based on {name}, a free and open-source app'**
  String creditUpstream(String name);

  /// No description provided for @settingsAppSounds.
  ///
  /// In en, this message translates to:
  /// **'App sounds'**
  String get settingsAppSounds;

  /// No description provided for @settingsAppSoundsHint.
  ///
  /// In en, this message translates to:
  /// **'Quiet sounds for taps and finished sets. Silent when your phone is.'**
  String get settingsAppSoundsHint;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @removed.
  ///
  /// In en, this message translates to:
  /// **'{name} removed'**
  String removed(String name);

  /// No description provided for @changeOrder.
  ///
  /// In en, this message translates to:
  /// **'Change order'**
  String get changeOrder;

  /// No description provided for @activityDeleteAsk.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}” from your saved activities? What you logged with it stays.'**
  String activityDeleteAsk(String name);

  /// No description provided for @backupCsvNote.
  ///
  /// In en, this message translates to:
  /// **'CSV also leaves out your targets, diet, templates, workouts, steps, water, weight log and own foods. Use JSON to back up or to move to another phone.'**
  String get backupCsvNote;

  /// No description provided for @targetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Targets'**
  String get targetsTitle;

  /// No description provided for @targetsTileCalculated.
  ///
  /// In en, this message translates to:
  /// **'Calculated for you'**
  String get targetsTileCalculated;

  /// No description provided for @targetsTileCustom.
  ///
  /// In en, this message translates to:
  /// **'Your own targets'**
  String get targetsTileCustom;

  /// No description provided for @targetsTileUsed.
  ///
  /// In en, this message translates to:
  /// **'Set in Targets'**
  String get targetsTileUsed;

  /// No description provided for @targetsIntro.
  ///
  /// In en, this message translates to:
  /// **'Set your own daily calories and macros, or let the app calculate them from your profile.'**
  String get targetsIntro;

  /// No description provided for @targetsStandardDay.
  ///
  /// In en, this message translates to:
  /// **'Standard day'**
  String get targetsStandardDay;

  /// No description provided for @targetsTrainingDay.
  ///
  /// In en, this message translates to:
  /// **'Training day'**
  String get targetsTrainingDay;

  /// No description provided for @targetsRestDay.
  ///
  /// In en, this message translates to:
  /// **'Rest day'**
  String get targetsRestDay;

  /// No description provided for @targetsStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get targetsStandard;

  /// No description provided for @targetsTraining.
  ///
  /// In en, this message translates to:
  /// **'Training'**
  String get targetsTraining;

  /// No description provided for @targetsRest.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get targetsRest;

  /// No description provided for @targetsTrainingDayDescription.
  ///
  /// In en, this message translates to:
  /// **'Use different targets on training days'**
  String get targetsTrainingDayDescription;

  /// No description provided for @targetsRestDayDescription.
  ///
  /// In en, this message translates to:
  /// **'Use different targets on rest days'**
  String get targetsRestDayDescription;

  /// No description provided for @targetsCalories.
  ///
  /// In en, this message translates to:
  /// **'Calories'**
  String get targetsCalories;

  /// No description provided for @targetsCaloriesCalculated.
  ///
  /// In en, this message translates to:
  /// **'Calculated'**
  String get targetsCaloriesCalculated;

  /// No description provided for @targetsCaloriesFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed'**
  String get targetsCaloriesFixed;

  /// No description provided for @targetsCaloriesCalculatedHelp.
  ///
  /// In en, this message translates to:
  /// **'From your profile, weight goal and daily adjustment.'**
  String get targetsCaloriesCalculatedHelp;

  /// No description provided for @targetsCaloriesField.
  ///
  /// In en, this message translates to:
  /// **'Daily calories'**
  String get targetsCaloriesField;

  /// No description provided for @targetsMacros.
  ///
  /// In en, this message translates to:
  /// **'Macros'**
  String get targetsMacros;

  /// No description provided for @targetsMacrosPercent.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get targetsMacrosPercent;

  /// No description provided for @targetsMacrosGrams.
  ///
  /// In en, this message translates to:
  /// **'Grams'**
  String get targetsMacrosGrams;

  /// No description provided for @targetsMacrosBodyWeight.
  ///
  /// In en, this message translates to:
  /// **'Body weight'**
  String get targetsMacrosBodyWeight;

  /// No description provided for @targetsMacrosPercentHelp.
  ///
  /// In en, this message translates to:
  /// **'Uses the macro split from Settings: {carbs}% carbs, {fat}% fat, {protein}% protein.'**
  String targetsMacrosPercentHelp(int carbs, int fat, int protein);

  /// No description provided for @targetsMacrosBodyWeightHelp.
  ///
  /// In en, this message translates to:
  /// **'Protein and fat follow your weight. Carbs take the calories that are left.'**
  String get targetsMacrosBodyWeightHelp;

  /// No description provided for @targetsCarbs.
  ///
  /// In en, this message translates to:
  /// **'Carbs'**
  String get targetsCarbs;

  /// No description provided for @targetsFat.
  ///
  /// In en, this message translates to:
  /// **'Fat'**
  String get targetsFat;

  /// No description provided for @targetsProtein.
  ///
  /// In en, this message translates to:
  /// **'Protein'**
  String get targetsProtein;

  /// No description provided for @targetsProteinPerKg.
  ///
  /// In en, this message translates to:
  /// **'Protein per kg of body weight'**
  String get targetsProteinPerKg;

  /// No description provided for @targetsFatAs.
  ///
  /// In en, this message translates to:
  /// **'Set fat by'**
  String get targetsFatAs;

  /// No description provided for @targetsFatAsBodyWeight.
  ///
  /// In en, this message translates to:
  /// **'Body weight'**
  String get targetsFatAsBodyWeight;

  /// No description provided for @targetsFatAsPercent.
  ///
  /// In en, this message translates to:
  /// **'% of calories'**
  String get targetsFatAsPercent;

  /// No description provided for @targetsFatPerKg.
  ///
  /// In en, this message translates to:
  /// **'Fat per kg of body weight'**
  String get targetsFatPerKg;

  /// No description provided for @targetsFatPercent.
  ///
  /// In en, this message translates to:
  /// **'Fat, share of calories'**
  String get targetsFatPercent;

  /// No description provided for @targetsUnitGramsPerKg.
  ///
  /// In en, this message translates to:
  /// **'g/kg'**
  String get targetsUnitGramsPerKg;

  /// No description provided for @targetsRangeError.
  ///
  /// In en, this message translates to:
  /// **'Enter a number from {min} to {max}'**
  String targetsRangeError(String min, String max);

  /// No description provided for @targetsBeforeActivity.
  ///
  /// In en, this message translates to:
  /// **'Before activity'**
  String get targetsBeforeActivity;

  /// No description provided for @targetsGrams.
  ///
  /// In en, this message translates to:
  /// **'{grams} g'**
  String targetsGrams(int grams);

  /// No description provided for @targetsWarnMacrosExceed.
  ///
  /// In en, this message translates to:
  /// **'Protein and fat alone need more than this calorie target, so there is no room for carbs.'**
  String get targetsWarnMacrosExceed;

  /// No description provided for @targetsWarnMacrosDiffer.
  ///
  /// In en, this message translates to:
  /// **'These macros add up to {macroEnergy}, but the calorie target is {energy}.'**
  String targetsWarnMacrosDiffer(String macroEnergy, String energy);

  /// No description provided for @targetsWeek.
  ///
  /// In en, this message translates to:
  /// **'Weekly plan'**
  String get targetsWeek;

  /// No description provided for @targetsWeekHelp.
  ///
  /// In en, this message translates to:
  /// **'A day that has already started keeps its type. Changes here apply from the next day. To change today, use the day type card on Home.'**
  String get targetsWeekHelp;

  /// No description provided for @targetsHowItWorks.
  ///
  /// In en, this message translates to:
  /// **'How targets work'**
  String get targetsHowItWorks;

  /// No description provided for @targetsHelpActivity.
  ///
  /// In en, this message translates to:
  /// **'Logged activity is added on top of these targets. Its calories are split 60% carbs, 25% fat and 15% protein.'**
  String get targetsHelpActivity;

  /// No description provided for @targetsHelpHistory.
  ///
  /// In en, this message translates to:
  /// **'Saving updates today and the days after it. Past days keep the goals they had, unless you change one yourself.'**
  String get targetsHelpHistory;

  /// No description provided for @targetsSaveError.
  ///
  /// In en, this message translates to:
  /// **'Your targets could not be saved. Please try again.'**
  String get targetsSaveError;

  /// No description provided for @targetsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Your targets could not be loaded.'**
  String get targetsLoadError;

  /// No description provided for @targetsRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get targetsRetry;

  /// No description provided for @targetsGoalIntro.
  ///
  /// In en, this message translates to:
  /// **'Today\'s goal comes from your own targets.'**
  String get targetsGoalIntro;

  /// No description provided for @targetsGoalDayType.
  ///
  /// In en, this message translates to:
  /// **'Day type'**
  String get targetsGoalDayType;

  /// No description provided for @targetsGoalStep1.
  ///
  /// In en, this message translates to:
  /// **'Step 1 · Calorie target'**
  String get targetsGoalStep1;

  /// No description provided for @targetsGoalStep2.
  ///
  /// In en, this message translates to:
  /// **'Step 2 · Today\'s activity'**
  String get targetsGoalStep2;

  /// No description provided for @targetsGoalStep3.
  ///
  /// In en, this message translates to:
  /// **'Step 3 · Macros'**
  String get targetsGoalStep3;

  /// No description provided for @targetsGoalFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed target'**
  String get targetsGoalFixed;

  /// No description provided for @targetsGoalTdee.
  ///
  /// In en, this message translates to:
  /// **'Maintenance energy (TDEE)'**
  String get targetsGoalTdee;

  /// No description provided for @targetsGoalWeightGoal.
  ///
  /// In en, this message translates to:
  /// **'Weight goal'**
  String get targetsGoalWeightGoal;

  /// No description provided for @targetsGoalManual.
  ///
  /// In en, this message translates to:
  /// **'Daily adjustment'**
  String get targetsGoalManual;

  /// No description provided for @targetsGoalBase.
  ///
  /// In en, this message translates to:
  /// **'Target before activity'**
  String get targetsGoalBase;

  /// No description provided for @targetsGoalActivityBurned.
  ///
  /// In en, this message translates to:
  /// **'Burned'**
  String get targetsGoalActivityBurned;

  /// No description provided for @targetsGoalActivityHelp.
  ///
  /// In en, this message translates to:
  /// **'Logged activity is added on top of your target, so you can eat back what you burned.'**
  String get targetsGoalActivityHelp;

  /// No description provided for @targetsGoalTotal.
  ///
  /// In en, this message translates to:
  /// **'Today\'s goal'**
  String get targetsGoalTotal;

  /// No description provided for @targetsGoalMacroPercentHelp.
  ///
  /// In en, this message translates to:
  /// **'Your macro split from Settings, plus the activity share.'**
  String get targetsGoalMacroPercentHelp;

  /// No description provided for @targetsGoalMacroGramsHelp.
  ///
  /// In en, this message translates to:
  /// **'The grams you set, plus the activity share.'**
  String get targetsGoalMacroGramsHelp;

  /// No description provided for @targetsGoalMacroBodyWeightHelp.
  ///
  /// In en, this message translates to:
  /// **'Set from your body weight of {weight} kg, plus the activity share.'**
  String targetsGoalMacroBodyWeightHelp(String weight);

  /// No description provided for @targetsGoalMacroActivityHelp.
  ///
  /// In en, this message translates to:
  /// **'Activity calories are split 60% carbs, 25% fat and 15% protein.'**
  String get targetsGoalMacroActivityHelp;

  /// No description provided for @targetsGoalMacroSum.
  ///
  /// In en, this message translates to:
  /// **'{base} g + {activity} g = {total} g'**
  String targetsGoalMacroSum(int base, int activity, int total);

  /// No description provided for @targetsGoalKeptIntro.
  ///
  /// In en, this message translates to:
  /// **'Today does not use your targets yet. The day was started without them, for example by a meal copied from another profile, so it keeps the goal it was given.'**
  String get targetsGoalKeptIntro;

  /// No description provided for @targetsGoalKeptHint.
  ///
  /// In en, this message translates to:
  /// **'To use your targets today, open Targets and save.'**
  String get targetsGoalKeptHint;

  /// No description provided for @targetsOpen.
  ///
  /// In en, this message translates to:
  /// **'Open Targets'**
  String get targetsOpen;

  /// No description provided for @targetsReset.
  ///
  /// In en, this message translates to:
  /// **'Go back to calculated targets'**
  String get targetsReset;

  /// No description provided for @targetsTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s day type'**
  String get targetsTodayTitle;

  /// No description provided for @targetsTodayKept.
  ///
  /// In en, this message translates to:
  /// **'Today keeps a goal that did not come from your targets.'**
  String get targetsTodayKept;

  /// No description provided for @targetsTodayKeptChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a day type to use them.'**
  String get targetsTodayKeptChoose;

  /// No description provided for @targetsUseMine.
  ///
  /// In en, this message translates to:
  /// **'Use my targets'**
  String get targetsUseMine;

  /// No description provided for @targetsDays.
  ///
  /// In en, this message translates to:
  /// **'Single days'**
  String get targetsDays;

  /// No description provided for @targetsDaysHelp.
  ///
  /// In en, this message translates to:
  /// **'Change the day type of one day, or use your targets on a day that has another goal.'**
  String get targetsDaysHelp;

  /// No description provided for @targetsDaysOpen.
  ///
  /// In en, this message translates to:
  /// **'Change a day'**
  String get targetsDaysOpen;

  /// No description provided for @targetsDaysSaveFirst.
  ///
  /// In en, this message translates to:
  /// **'Save your changes first.'**
  String get targetsDaysSaveFirst;

  /// No description provided for @targetsDaysKept.
  ///
  /// In en, this message translates to:
  /// **'Not from your targets'**
  String get targetsDaysKept;

  /// No description provided for @targetsDaysToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get targetsDaysToday;

  /// No description provided for @targetsDaysApplyHelp.
  ///
  /// In en, this message translates to:
  /// **'The day gets your targets and weight as they are now, plus its logged activity. Only this day changes.'**
  String get targetsDaysApplyHelp;

  /// No description provided for @targetsDaysBase.
  ///
  /// In en, this message translates to:
  /// **'{energy} before activity'**
  String targetsDaysBase(String energy);

  /// No description provided for @targetsDayError.
  ///
  /// In en, this message translates to:
  /// **'The day could not be changed. Please try again.'**
  String get targetsDayError;

  /// No description provided for @dietTitle.
  ///
  /// In en, this message translates to:
  /// **'Diet'**
  String get dietTitle;

  /// No description provided for @dietTileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Mark or hide foods with dairy'**
  String get dietTileSubtitle;

  /// No description provided for @dietAvoidDairy.
  ///
  /// In en, this message translates to:
  /// **'I avoid dairy'**
  String get dietAvoidDairy;

  /// No description provided for @dietAvoidDairyHelp.
  ///
  /// In en, this message translates to:
  /// **'Foods show whether they have dairy, as far as the app knows.'**
  String get dietAvoidDairyHelp;

  /// No description provided for @dietHideDairy.
  ///
  /// In en, this message translates to:
  /// **'Hide foods with dairy'**
  String get dietHideDairy;

  /// No description provided for @dietHideDairyHelp.
  ///
  /// In en, this message translates to:
  /// **'Leaves them out when you add food.'**
  String get dietHideDairyHelp;

  /// No description provided for @dietHideDairyChip.
  ///
  /// In en, this message translates to:
  /// **'Hide dairy'**
  String get dietHideDairyChip;

  /// No description provided for @dietHiddenNote.
  ///
  /// In en, this message translates to:
  /// **'Foods with dairy are hidden. Foods with no information still show.'**
  String get dietHiddenNote;

  /// No description provided for @dietNoGuarantee.
  ///
  /// In en, this message translates to:
  /// **'This is a help, not a guarantee. The information can be missing or wrong. If you have an allergy, always read the label.'**
  String get dietNoGuarantee;

  /// No description provided for @dietHowTitle.
  ///
  /// In en, this message translates to:
  /// **'Where it comes from'**
  String get dietHowTitle;

  /// No description provided for @dietHow.
  ///
  /// In en, this message translates to:
  /// **'Your own answer comes first. After that the app uses the food catalog, Open Food Facts, and the words in the food\'s name. When you open a packaged product, the app asks Open Food Facts about its ingredients.'**
  String get dietHow;

  /// No description provided for @dietContains.
  ///
  /// In en, this message translates to:
  /// **'Contains dairy'**
  String get dietContains;

  /// No description provided for @dietMayContain.
  ///
  /// In en, this message translates to:
  /// **'May contain dairy'**
  String get dietMayContain;

  /// No description provided for @dietLikelyFree.
  ///
  /// In en, this message translates to:
  /// **'Probably no dairy'**
  String get dietLikelyFree;

  /// No description provided for @dietUnknown.
  ///
  /// In en, this message translates to:
  /// **'Dairy: not known'**
  String get dietUnknown;

  /// No description provided for @dietFromUser.
  ///
  /// In en, this message translates to:
  /// **'Your own answer'**
  String get dietFromUser;

  /// No description provided for @dietFromCatalog.
  ///
  /// In en, this message translates to:
  /// **'From the food catalog'**
  String get dietFromCatalog;

  /// No description provided for @dietFromOff.
  ///
  /// In en, this message translates to:
  /// **'From Open Food Facts'**
  String get dietFromOff;

  /// No description provided for @dietFromName.
  ///
  /// In en, this message translates to:
  /// **'From the food\'s name'**
  String get dietFromName;

  /// No description provided for @dietFromNone.
  ///
  /// In en, this message translates to:
  /// **'The app has no information about this food.'**
  String get dietFromNone;

  /// No description provided for @dietCorrect.
  ///
  /// In en, this message translates to:
  /// **'Is this wrong?'**
  String get dietCorrect;

  /// No description provided for @dietCorrectContains.
  ///
  /// In en, this message translates to:
  /// **'Has dairy'**
  String get dietCorrectContains;

  /// No description provided for @dietCorrectFree.
  ///
  /// In en, this message translates to:
  /// **'No dairy'**
  String get dietCorrectFree;

  /// No description provided for @dietCorrectAuto.
  ///
  /// In en, this message translates to:
  /// **'Let the app decide'**
  String get dietCorrectAuto;

  /// No description provided for @physiqueSaveError.
  ///
  /// In en, this message translates to:
  /// **'That could not be saved. Please try again.'**
  String get physiqueSaveError;

  /// No description provided for @physiqueLoadError.
  ///
  /// In en, this message translates to:
  /// **'This could not be loaded.'**
  String get physiqueLoadError;

  /// No description provided for @templatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Meal templates'**
  String get templatesTitle;

  /// No description provided for @templatesAddSheetHelp.
  ///
  /// In en, this message translates to:
  /// **'Log a saved meal or day at once'**
  String get templatesAddSheetHelp;

  /// No description provided for @templatesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Save foods you eat together, then log them all at once.'**
  String get templatesEmpty;

  /// No description provided for @templatesNew.
  ///
  /// In en, this message translates to:
  /// **'New from logged food'**
  String get templatesNew;

  /// No description provided for @templatesNewWhat.
  ///
  /// In en, this message translates to:
  /// **'What to save'**
  String get templatesNewWhat;

  /// No description provided for @templatesNewDay.
  ///
  /// In en, this message translates to:
  /// **'Whole day'**
  String get templatesNewDay;

  /// No description provided for @templatesNewEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing is logged there yet.'**
  String get templatesNewEmpty;

  /// No description provided for @templatesName.
  ///
  /// In en, this message translates to:
  /// **'Template name'**
  String get templatesName;

  /// No description provided for @templatesFoods.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 food} other{{count} foods}}'**
  String templatesFoods(int count);

  /// No description provided for @templatesRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get templatesRename;

  /// No description provided for @templatesDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete template'**
  String get templatesDelete;

  /// No description provided for @templatesDeleteAsk.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”? Food you already logged with it stays.'**
  String templatesDeleteAsk(String name);

  /// No description provided for @templatesAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get templatesAmount;

  /// No description provided for @templatesRemoveFood.
  ///
  /// In en, this message translates to:
  /// **'Remove from template'**
  String get templatesRemoveFood;

  /// No description provided for @templatesLogAs.
  ///
  /// In en, this message translates to:
  /// **'Log as'**
  String get templatesLogAs;

  /// No description provided for @templatesLogFor.
  ///
  /// In en, this message translates to:
  /// **'Log for {day}'**
  String templatesLogFor(String day);

  /// No description provided for @templatesCopyHelp.
  ///
  /// In en, this message translates to:
  /// **'A template keeps its own copy of each food. Later changes to a food do not change it.'**
  String get templatesCopyHelp;

  /// No description provided for @templatesLogError.
  ///
  /// In en, this message translates to:
  /// **'The food could not be logged. Nothing was added. Please try again.'**
  String get templatesLogError;

  /// No description provided for @todaySetsDone.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} sets done'**
  String todaySetsDone(int done, int total);

  /// No description provided for @reminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminders;

  /// No description provided for @remindersHelp.
  ///
  /// In en, this message translates to:
  /// **'What to remember every day'**
  String get remindersHelp;

  /// No description provided for @reminderAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a reminder'**
  String get reminderAdd;

  /// No description provided for @reminderEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit reminder'**
  String get reminderEdit;

  /// No description provided for @reminderHint.
  ///
  /// In en, this message translates to:
  /// **'Soak chia seeds'**
  String get reminderHint;

  /// No description provided for @reminderDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete reminder'**
  String get reminderDelete;

  /// No description provided for @reminderBody.
  ///
  /// In en, this message translates to:
  /// **'Tick it off in PhysiqueOS when it is done.'**
  String get reminderBody;

  /// No description provided for @reminderNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for PhysiqueOS, so it only shows on Today.'**
  String get reminderNotAllowed;

  /// No description provided for @gymTab.
  ///
  /// In en, this message translates to:
  /// **'Gym'**
  String get gymTab;

  /// No description provided for @mealsTab.
  ///
  /// In en, this message translates to:
  /// **'Meals'**
  String get mealsTab;

  /// No description provided for @gymStartEmpty.
  ///
  /// In en, this message translates to:
  /// **'Start empty workout'**
  String get gymStartEmpty;

  /// No description provided for @gymResume.
  ///
  /// In en, this message translates to:
  /// **'Resume workout'**
  String get gymResume;

  /// No description provided for @gymRunning.
  ///
  /// In en, this message translates to:
  /// **'Running since {time}'**
  String gymRunning(String time);

  /// No description provided for @gymRoutines.
  ///
  /// In en, this message translates to:
  /// **'Routines'**
  String get gymRoutines;

  /// No description provided for @gymRoutinesAll.
  ///
  /// In en, this message translates to:
  /// **'All routines'**
  String get gymRoutinesAll;

  /// No description provided for @gymRoutinesOfDay.
  ///
  /// In en, this message translates to:
  /// **'Only the day’s workout'**
  String get gymRoutinesOfDay;

  /// No description provided for @gymRoutineNew.
  ///
  /// In en, this message translates to:
  /// **'New routine'**
  String get gymRoutineNew;

  /// No description provided for @gymRoutineName.
  ///
  /// In en, this message translates to:
  /// **'Routine name'**
  String get gymRoutineName;

  /// No description provided for @gymRoutineHelp.
  ///
  /// In en, this message translates to:
  /// **'A routine is a list of exercises to start a workout from.'**
  String get gymRoutineHelp;

  /// No description provided for @gymRoutineStart.
  ///
  /// In en, this message translates to:
  /// **'Start workout'**
  String get gymRoutineStart;

  /// No description provided for @gymRoutineDeleteAsk.
  ///
  /// In en, this message translates to:
  /// **'Delete the routine “{name}”? Your workouts stay.'**
  String gymRoutineDeleteAsk(String name);

  /// No description provided for @gymHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get gymHistory;

  /// No description provided for @gymHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your finished workouts appear here.'**
  String get gymHistoryEmpty;

  /// No description provided for @gymWorkout.
  ///
  /// In en, this message translates to:
  /// **'Workout'**
  String get gymWorkout;

  /// No description provided for @gymSets.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 set} other{{count} sets}}'**
  String gymSets(int count);

  /// No description provided for @gymMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String gymMinutes(int minutes);

  /// No description provided for @gymAddExercise.
  ///
  /// In en, this message translates to:
  /// **'Add exercise'**
  String get gymAddExercise;

  /// No description provided for @gymAddSet.
  ///
  /// In en, this message translates to:
  /// **'Add set'**
  String get gymAddSet;

  /// No description provided for @gymRemoveExercise.
  ///
  /// In en, this message translates to:
  /// **'Remove exercise'**
  String get gymRemoveExercise;

  /// No description provided for @gymRemoveSet.
  ///
  /// In en, this message translates to:
  /// **'Remove set'**
  String get gymRemoveSet;

  /// No description provided for @gymSwapExercise.
  ///
  /// In en, this message translates to:
  /// **'Swap exercise'**
  String get gymSwapExercise;

  /// No description provided for @gymSwapTitle.
  ///
  /// In en, this message translates to:
  /// **'Instead of {name}'**
  String gymSwapTitle(String name);

  /// No description provided for @gymSwapAll.
  ///
  /// In en, this message translates to:
  /// **'All exercises'**
  String get gymSwapAll;

  /// No description provided for @gymSwapped.
  ///
  /// In en, this message translates to:
  /// **'Swapped to {name}'**
  String gymSwapped(String name);

  /// No description provided for @gymSetRemoved.
  ///
  /// In en, this message translates to:
  /// **'Set removed'**
  String get gymSetRemoved;

  /// No description provided for @gymWarmUp.
  ///
  /// In en, this message translates to:
  /// **'Warm-up'**
  String get gymWarmUp;

  /// No description provided for @gymWarmUpToggle.
  ///
  /// In en, this message translates to:
  /// **'Warm-up set on or off'**
  String get gymWarmUpToggle;

  /// No description provided for @routineWarmUp.
  ///
  /// In en, this message translates to:
  /// **'Warm up'**
  String get routineWarmUp;

  /// No description provided for @routineRelax.
  ///
  /// In en, this message translates to:
  /// **'Relax: hold each 30 seconds a side'**
  String get routineRelax;

  /// No description provided for @routineDone.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done'**
  String routineDone(int done, int total);

  /// No description provided for @routineVideo.
  ///
  /// In en, this message translates to:
  /// **'Watch how'**
  String get routineVideo;

  /// No description provided for @routineMove.
  ///
  /// In en, this message translates to:
  /// **'{move, select, cardio{5 minutes of light cardio} armCircles{Arm circles, 10 each way} bandPullAparts{Band pull-aparts, 15} bandRotations{Band shoulder rotations, 10 each side} inclinePushUps{Incline push-ups, 10} wallSlides{Wall slides, 10} catCow{Cat-cow, 10} birdDog{Bird-dog, 8 each side} shoulderShrugs{Hanging shoulder shrugs, 8} legSwings{Leg swings, 10 each leg} bodyweightSquats{Bodyweight squats, 15} gluteBridges{Glute bridges, 15} ankleCircles{Ankle circles, 10 each way} lighterSets{2 or 3 lighter sets of your first exercise} chestStretch{Doorway chest stretch} shoulderStretch{Cross-body shoulder stretch} bicepsStretch{Biceps wall stretch} tricepsStretch{Overhead triceps stretch} wristStretch{Wrist stretch} neckStretch{Side neck stretch} latStretch{Lat stretch} childsPose{Child’s pose} thighStretch{Front thigh stretch} hipStretch{Hip stretch} hamstringStretch{Hamstring stretch} calfStretch{Calf stretch} other{{move}}}'**
  String routineMove(String move);

  /// No description provided for @gymSetDone.
  ///
  /// In en, this message translates to:
  /// **'Set done'**
  String get gymSetDone;

  /// No description provided for @gymReps.
  ///
  /// In en, this message translates to:
  /// **'Reps'**
  String get gymReps;

  /// No description provided for @gymSeconds.
  ///
  /// In en, this message translates to:
  /// **'Seconds'**
  String get gymSeconds;

  /// No description provided for @gymAddedWeight.
  ///
  /// In en, this message translates to:
  /// **'+ {unit}'**
  String gymAddedWeight(String unit);

  /// No description provided for @gymFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get gymFinish;

  /// No description provided for @gymDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard workout'**
  String get gymDiscard;

  /// No description provided for @gymDiscardAsk.
  ///
  /// In en, this message translates to:
  /// **'Discard this workout? What you entered is lost.'**
  String get gymDiscardAsk;

  /// No description provided for @gymNothingDone.
  ///
  /// In en, this message translates to:
  /// **'Tick at least one set you did first.'**
  String get gymNothingDone;

  /// No description provided for @gymDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration in minutes'**
  String get gymDuration;

  /// No description provided for @gymEffort.
  ///
  /// In en, this message translates to:
  /// **'How hard was it? {effort} of 10'**
  String gymEffort(int effort);

  /// No description provided for @gymCount.
  ///
  /// In en, this message translates to:
  /// **'Count it in my diary'**
  String get gymCount;

  /// No description provided for @gymCountHelp.
  ///
  /// In en, this message translates to:
  /// **'Adds about {energy} as an activity, so today\'s goal goes up.'**
  String gymCountHelp(String energy);

  /// No description provided for @gymVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get gymVolume;

  /// No description provided for @gymDurationLabel.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get gymDurationLabel;

  /// No description provided for @gymSetsLabel.
  ///
  /// In en, this message translates to:
  /// **'Sets'**
  String get gymSetsLabel;

  /// No description provided for @gymRecords.
  ///
  /// In en, this message translates to:
  /// **'New records'**
  String get gymRecords;

  /// No description provided for @gymBest.
  ///
  /// In en, this message translates to:
  /// **'Best so far'**
  String get gymBest;

  /// No description provided for @gymNoBest.
  ///
  /// In en, this message translates to:
  /// **'No finished sets yet.'**
  String get gymNoBest;

  /// No description provided for @gymRecordWeight.
  ///
  /// In en, this message translates to:
  /// **'Heaviest set'**
  String get gymRecordWeight;

  /// No description provided for @gymRecordOneRep.
  ///
  /// In en, this message translates to:
  /// **'Estimated one-rep max'**
  String get gymRecordOneRep;

  /// No description provided for @gymRecordReps.
  ///
  /// In en, this message translates to:
  /// **'Most reps'**
  String get gymRecordReps;

  /// No description provided for @gymRecordTime.
  ///
  /// In en, this message translates to:
  /// **'Longest set'**
  String get gymRecordTime;

  /// No description provided for @gymDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete workout'**
  String get gymDelete;

  /// No description provided for @gymDeleteAsk.
  ///
  /// In en, this message translates to:
  /// **'Delete this workout? It cannot be brought back.'**
  String get gymDeleteAsk;

  /// No description provided for @gymDeleteActivity.
  ///
  /// In en, this message translates to:
  /// **'Remove it from my diary too'**
  String get gymDeleteActivity;

  /// No description provided for @gymSaveRoutine.
  ///
  /// In en, this message translates to:
  /// **'Save as routine'**
  String get gymSaveRoutine;

  /// No description provided for @gymEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit workout'**
  String get gymEdit;

  /// No description provided for @gymName.
  ///
  /// In en, this message translates to:
  /// **'Workout name'**
  String get gymName;

  /// No description provided for @gymStarted.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get gymStarted;

  /// No description provided for @gymStartFuture.
  ///
  /// In en, this message translates to:
  /// **'This is still to come.'**
  String get gymStartFuture;

  /// No description provided for @gymRoutineSaved.
  ///
  /// In en, this message translates to:
  /// **'Routine saved.'**
  String get gymRoutineSaved;

  /// No description provided for @gymLinked.
  ///
  /// In en, this message translates to:
  /// **'Counted in your diary as an activity.'**
  String get gymLinked;

  /// No description provided for @gymUnlinked.
  ///
  /// In en, this message translates to:
  /// **'Not counted in your diary: the activity was removed there.'**
  String get gymUnlinked;

  /// No description provided for @gymPending.
  ///
  /// In en, this message translates to:
  /// **'Will be counted in your diary shortly.'**
  String get gymPending;

  /// No description provided for @gymNotLinked.
  ///
  /// In en, this message translates to:
  /// **'Not counted in your diary.'**
  String get gymNotLinked;

  /// No description provided for @gymTwinTitle.
  ///
  /// In en, this message translates to:
  /// **'Counted twice?'**
  String get gymTwinTitle;

  /// No description provided for @gymTwinHelp.
  ///
  /// In en, this message translates to:
  /// **'Your diary also has “{name}” from your health app at the same time. If it is the same workout, keep one.'**
  String gymTwinHelp(String name);

  /// No description provided for @gymTwinKeepWorkout.
  ///
  /// In en, this message translates to:
  /// **'Keep this workout'**
  String get gymTwinKeepWorkout;

  /// No description provided for @gymTwinKeepImported.
  ///
  /// In en, this message translates to:
  /// **'Keep the health app\'s'**
  String get gymTwinKeepImported;

  /// No description provided for @gymTraining.
  ///
  /// In en, this message translates to:
  /// **'Use your training day targets for today?'**
  String get gymTraining;

  /// No description provided for @gymTrainingUse.
  ///
  /// In en, this message translates to:
  /// **'Use training targets'**
  String get gymTrainingUse;

  /// No description provided for @gymPickExercise.
  ///
  /// In en, this message translates to:
  /// **'Choose an exercise'**
  String get gymPickExercise;

  /// No description provided for @gymOwnExercise.
  ///
  /// In en, this message translates to:
  /// **'New exercise'**
  String get gymOwnExercise;

  /// No description provided for @gymExerciseName.
  ///
  /// In en, this message translates to:
  /// **'Exercise name'**
  String get gymExerciseName;

  /// No description provided for @gymExerciseEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit exercise'**
  String get gymExerciseEdit;

  /// No description provided for @gymExerciseDeleteAsk.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}” from your list? Workouts and routines with it stay as they are.'**
  String gymExerciseDeleteAsk(String name);

  /// No description provided for @gymMuscle.
  ///
  /// In en, this message translates to:
  /// **'Muscle group'**
  String get gymMuscle;

  /// No description provided for @gymKind.
  ///
  /// In en, this message translates to:
  /// **'What to record'**
  String get gymKind;

  /// No description provided for @gymKindWeighted.
  ///
  /// In en, this message translates to:
  /// **'Weight and reps'**
  String get gymKindWeighted;

  /// No description provided for @gymKindBodyweight.
  ///
  /// In en, this message translates to:
  /// **'Reps, with or without added weight'**
  String get gymKindBodyweight;

  /// No description provided for @gymKindTimed.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get gymKindTimed;

  /// No description provided for @gymMuscleChest.
  ///
  /// In en, this message translates to:
  /// **'Chest'**
  String get gymMuscleChest;

  /// No description provided for @gymMuscleBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get gymMuscleBack;

  /// No description provided for @gymMuscleLegs.
  ///
  /// In en, this message translates to:
  /// **'Legs'**
  String get gymMuscleLegs;

  /// No description provided for @gymMuscleShoulders.
  ///
  /// In en, this message translates to:
  /// **'Shoulders'**
  String get gymMuscleShoulders;

  /// No description provided for @gymMuscleArms.
  ///
  /// In en, this message translates to:
  /// **'Arms'**
  String get gymMuscleArms;

  /// No description provided for @gymMuscleCore.
  ///
  /// In en, this message translates to:
  /// **'Core'**
  String get gymMuscleCore;

  /// No description provided for @gymExercises.
  ///
  /// In en, this message translates to:
  /// **'Exercises'**
  String get gymExercises;

  /// No description provided for @gymExercisesHelp.
  ///
  /// In en, this message translates to:
  /// **'Look up how an exercise is done.'**
  String get gymExercisesHelp;

  /// No description provided for @gymExerciseMore.
  ///
  /// In en, this message translates to:
  /// **'More exercises'**
  String get gymExerciseMore;

  /// No description provided for @gymExerciseShow.
  ///
  /// In en, this message translates to:
  /// **'How to do {name}'**
  String gymExerciseShow(String name);

  /// No description provided for @gymExerciseSteps.
  ///
  /// In en, this message translates to:
  /// **'How to do it'**
  String get gymExerciseSteps;

  /// No description provided for @gymExerciseTips.
  ///
  /// In en, this message translates to:
  /// **'Tips'**
  String get gymExerciseTips;

  /// No description provided for @gymExerciseCredit.
  ///
  /// In en, this message translates to:
  /// **'Exercise data by {source}'**
  String gymExerciseCredit(String source);

  /// No description provided for @gymPictureOf.
  ///
  /// In en, this message translates to:
  /// **'Pictures of {name}. Tap to pause or play.'**
  String gymPictureOf(String name);

  /// No description provided for @gymSplits.
  ///
  /// In en, this message translates to:
  /// **'Workout splits'**
  String get gymSplits;

  /// No description provided for @gymPlanChange.
  ///
  /// In en, this message translates to:
  /// **'Change plan'**
  String get gymPlanChange;

  /// No description provided for @gymPlanKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep my plan'**
  String get gymPlanKeep;

  /// No description provided for @gymLevelBeginner.
  ///
  /// In en, this message translates to:
  /// **'Beginner'**
  String get gymLevelBeginner;

  /// No description provided for @gymLevelIntermediate.
  ///
  /// In en, this message translates to:
  /// **'Intermediate'**
  String get gymLevelIntermediate;

  /// No description provided for @gymLevelAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get gymLevelAdvanced;

  /// No description provided for @gymPlanDays.
  ///
  /// In en, this message translates to:
  /// **'{count} days a week'**
  String gymPlanDays(int count);

  /// No description provided for @gymPlanRunning.
  ///
  /// In en, this message translates to:
  /// **'Finish the running workout before you start another.'**
  String get gymPlanRunning;

  /// No description provided for @gymPlanAddHelp.
  ///
  /// In en, this message translates to:
  /// **'Then you can change the exercises to suit you.'**
  String get gymPlanAddHelp;

  /// No description provided for @gymPlanAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to my routines'**
  String get gymPlanAdd;

  /// No description provided for @gymPlanAdded.
  ///
  /// In en, this message translates to:
  /// **'In your routines'**
  String get gymPlanAdded;

  /// No description provided for @gymPlanFullBody.
  ///
  /// In en, this message translates to:
  /// **'Full body'**
  String get gymPlanFullBody;

  /// No description provided for @gymPlanFullBodyHelp.
  ///
  /// In en, this message translates to:
  /// **'New to the gym, or training for less than about 6 months. You train the whole body each time and learn the main lifts.'**
  String get gymPlanFullBodyHelp;

  /// No description provided for @gymPlanFullBodyWeek.
  ///
  /// In en, this message translates to:
  /// **'For example: Monday A, Wednesday B, Friday A. Start the next week with B.'**
  String get gymPlanFullBodyWeek;

  /// No description provided for @gymPlanUpperLower.
  ///
  /// In en, this message translates to:
  /// **'Upper and lower body'**
  String get gymPlanUpperLower;

  /// No description provided for @gymPlanUpperLowerHelp.
  ///
  /// In en, this message translates to:
  /// **'Training regularly for about 6 months to 2 years. Each muscle gets more work, twice a week.'**
  String get gymPlanUpperLowerHelp;

  /// No description provided for @gymPlanUpperLowerWeek.
  ///
  /// In en, this message translates to:
  /// **'For example: Monday upper A, Tuesday lower A, Thursday upper B, Friday lower B.'**
  String get gymPlanUpperLowerWeek;

  /// No description provided for @gymPlanPushPullLegs.
  ///
  /// In en, this message translates to:
  /// **'Push, pull, legs'**
  String get gymPlanPushPullLegs;

  /// No description provided for @gymPlanPushPullLegsHelp.
  ///
  /// In en, this message translates to:
  /// **'Training regularly for 2 years or more, and used to hard training. Fewer days are fine too: just do the next workout in turn.'**
  String get gymPlanPushPullLegsHelp;

  /// No description provided for @gymPlanPushPullLegsWeek.
  ///
  /// In en, this message translates to:
  /// **'For example: Monday to Saturday in the order below. Rest on Sunday.'**
  String get gymPlanPushPullLegsWeek;

  /// No description provided for @gymPlanNoEquipment.
  ///
  /// In en, this message translates to:
  /// **'At home, no equipment'**
  String get gymPlanNoEquipment;

  /// No description provided for @gymPlanNoEquipmentHelp.
  ///
  /// In en, this message translates to:
  /// **'One workout with your own body weight.'**
  String get gymPlanNoEquipmentHelp;

  /// No description provided for @gymPlanNoEquipmentWeek.
  ///
  /// In en, this message translates to:
  /// **'For example: Monday, Wednesday and Friday.'**
  String get gymPlanNoEquipmentWeek;

  /// No description provided for @gymPlanDayFullBodyA.
  ///
  /// In en, this message translates to:
  /// **'Full body A'**
  String get gymPlanDayFullBodyA;

  /// No description provided for @gymPlanDayFullBodyB.
  ///
  /// In en, this message translates to:
  /// **'Full body B'**
  String get gymPlanDayFullBodyB;

  /// No description provided for @gymPlanDayUpperA.
  ///
  /// In en, this message translates to:
  /// **'Upper body A'**
  String get gymPlanDayUpperA;

  /// No description provided for @gymPlanDayLowerA.
  ///
  /// In en, this message translates to:
  /// **'Lower body A'**
  String get gymPlanDayLowerA;

  /// No description provided for @gymPlanDayUpperB.
  ///
  /// In en, this message translates to:
  /// **'Upper body B'**
  String get gymPlanDayUpperB;

  /// No description provided for @gymPlanDayLowerB.
  ///
  /// In en, this message translates to:
  /// **'Lower body B'**
  String get gymPlanDayLowerB;

  /// No description provided for @gymPlanDayPush.
  ///
  /// In en, this message translates to:
  /// **'Push A'**
  String get gymPlanDayPush;

  /// No description provided for @gymPlanDayPull.
  ///
  /// In en, this message translates to:
  /// **'Pull A'**
  String get gymPlanDayPull;

  /// No description provided for @gymPlanDayLegs.
  ///
  /// In en, this message translates to:
  /// **'Legs A'**
  String get gymPlanDayLegs;

  /// No description provided for @gymPlanDayPushB.
  ///
  /// In en, this message translates to:
  /// **'Push B'**
  String get gymPlanDayPushB;

  /// No description provided for @gymPlanDayPullB.
  ///
  /// In en, this message translates to:
  /// **'Pull B'**
  String get gymPlanDayPullB;

  /// No description provided for @gymPlanDayLegsB.
  ///
  /// In en, this message translates to:
  /// **'Legs B'**
  String get gymPlanDayLegsB;

  /// No description provided for @gymPlanDayHome.
  ///
  /// In en, this message translates to:
  /// **'At home'**
  String get gymPlanDayHome;

  /// No description provided for @gymPlanSets.
  ///
  /// In en, this message translates to:
  /// **'{sets} × {count}'**
  String gymPlanSets(int sets, int count);

  /// No description provided for @gymPlanSetsTimed.
  ///
  /// In en, this message translates to:
  /// **'{sets} × {seconds} s'**
  String gymPlanSetsTimed(int sets, int seconds);

  /// No description provided for @steps.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get steps;

  /// No description provided for @stepsNone.
  ///
  /// In en, this message translates to:
  /// **'No steps for today yet'**
  String get stepsNone;

  /// No description provided for @stepsOff.
  ///
  /// In en, this message translates to:
  /// **'Not counting. Tap to turn it on.'**
  String get stepsOff;

  /// No description provided for @stepsNoneDay.
  ///
  /// In en, this message translates to:
  /// **'No steps'**
  String get stepsNoneDay;

  /// No description provided for @stepsManual.
  ///
  /// In en, this message translates to:
  /// **'Entered by you'**
  String get stepsManual;

  /// No description provided for @stepsHealthConnect.
  ///
  /// In en, this message translates to:
  /// **'Health Connect'**
  String get stepsHealthConnect;

  /// No description provided for @stepsSensor.
  ///
  /// In en, this message translates to:
  /// **'Partial (phone sensor)'**
  String get stepsSensor;

  /// No description provided for @stepsEnter.
  ///
  /// In en, this message translates to:
  /// **'Steps on {day}'**
  String stepsEnter(String day);

  /// No description provided for @stepsClear.
  ///
  /// In en, this message translates to:
  /// **'Remove my entry'**
  String get stepsClear;

  /// No description provided for @stepsPhone.
  ///
  /// In en, this message translates to:
  /// **'Count with this phone'**
  String get stepsPhone;

  /// No description provided for @stepsPhoneHelp.
  ///
  /// In en, this message translates to:
  /// **'Counts while you carry this phone, read whenever you open the app. Steps from before a restart, or from more than a day without opening the app, are missed. Steps after you last opened the app in the evening count for the next day. So the number is an estimate.'**
  String get stepsPhoneHelp;

  /// No description provided for @stepsPhoneDenied.
  ///
  /// In en, this message translates to:
  /// **'Android did not allow it. You can allow “Physical activity” in the app\'s settings.'**
  String get stepsPhoneDenied;

  /// No description provided for @stepsPhoneSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get stepsPhoneSettings;

  /// No description provided for @stepsPhoneMissing.
  ///
  /// In en, this message translates to:
  /// **'This phone\'s step counter did not answer. Walk a few steps and try again. Not every phone has one.'**
  String get stepsPhoneMissing;

  /// No description provided for @stepsHealthConnectAsk.
  ///
  /// In en, this message translates to:
  /// **'Read from Health Connect'**
  String get stepsHealthConnectAsk;

  /// No description provided for @stepsHealthConnectHelp.
  ///
  /// In en, this message translates to:
  /// **'Adds up the steps of your watch and other apps without counting any twice.'**
  String get stepsHealthConnectHelp;

  /// No description provided for @stepsHealthConnectDenied.
  ///
  /// In en, this message translates to:
  /// **'Health Connect did not allow reading steps.'**
  String get stepsHealthConnectDenied;

  /// No description provided for @stepsInfo.
  ///
  /// In en, this message translates to:
  /// **'Steps do not change your calorie goal: your activity level already covers everyday walking.'**
  String get stepsInfo;

  /// No description provided for @progress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progress;

  /// No description provided for @progressDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, one{1 day} other{{days} days}}'**
  String progressDays(int days);

  /// No description provided for @progressRange.
  ///
  /// In en, this message translates to:
  /// **'{from} – {to}. Today is added when it is over.'**
  String progressRange(String from, String to);

  /// No description provided for @progressLogged.
  ///
  /// In en, this message translates to:
  /// **'{logged} of {days} days logged'**
  String progressLogged(int logged, int days);

  /// No description provided for @progressCard.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days: {logged} logged'**
  String progressCard(int logged);

  /// No description provided for @progressNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing logged on these days.'**
  String get progressNothing;

  /// No description provided for @progressFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get progressFood;

  /// No description provided for @progressAverage.
  ///
  /// In en, this message translates to:
  /// **'Average eaten'**
  String get progressAverage;

  /// No description provided for @progressGoal.
  ///
  /// In en, this message translates to:
  /// **'Average goal'**
  String get progressGoal;

  /// No description provided for @progressOnTarget.
  ///
  /// In en, this message translates to:
  /// **'Days within 10% of the goal'**
  String get progressOnTarget;

  /// No description provided for @progressOf.
  ///
  /// In en, this message translates to:
  /// **'{part} of {whole}'**
  String progressOf(int part, int whole);

  /// No description provided for @progressEatenOfGoal.
  ///
  /// In en, this message translates to:
  /// **'{eaten} of {goal}'**
  String progressEatenOfGoal(String eaten, String goal);

  /// No description provided for @progressProtein.
  ///
  /// In en, this message translates to:
  /// **'Average protein'**
  String get progressProtein;

  /// No description provided for @progressCarbs.
  ///
  /// In en, this message translates to:
  /// **'Average carbs'**
  String get progressCarbs;

  /// No description provided for @progressFat.
  ///
  /// In en, this message translates to:
  /// **'Average fat'**
  String get progressFat;

  /// No description provided for @progressDayTypes.
  ///
  /// In en, this message translates to:
  /// **'By day type'**
  String get progressDayTypes;

  /// No description provided for @progressWeight.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get progressWeight;

  /// No description provided for @progressWeightRange.
  ///
  /// In en, this message translates to:
  /// **'{from} → {to}'**
  String progressWeightRange(String from, String to);

  /// No description provided for @progressChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get progressChange;

  /// No description provided for @progressLatest.
  ///
  /// In en, this message translates to:
  /// **'Weighed once'**
  String get progressLatest;

  /// No description provided for @progressWorkouts.
  ///
  /// In en, this message translates to:
  /// **'Workouts'**
  String get progressWorkouts;

  /// No description provided for @progressCount.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get progressCount;

  /// No description provided for @progressTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get progressTime;

  /// No description provided for @progressRecords.
  ///
  /// In en, this message translates to:
  /// **'New records'**
  String get progressRecords;

  /// No description provided for @progressStepsAverage.
  ///
  /// In en, this message translates to:
  /// **'Average on days with steps'**
  String get progressStepsAverage;

  /// No description provided for @progressStepsDays.
  ///
  /// In en, this message translates to:
  /// **'Days with steps'**
  String get progressStepsDays;

  /// No description provided for @progressStepsPartial.
  ///
  /// In en, this message translates to:
  /// **'Days counted by the phone only (partial)'**
  String get progressStepsPartial;

  /// No description provided for @progressBefore.
  ///
  /// In en, this message translates to:
  /// **'before: {value}'**
  String progressBefore(String value);

  /// No description provided for @progressCardFood.
  ///
  /// In en, this message translates to:
  /// **'{energy} a day'**
  String progressCardFood(String energy);

  /// No description provided for @recap.
  ///
  /// In en, this message translates to:
  /// **'Weekly recap'**
  String get recap;

  /// No description provided for @recapHint.
  ///
  /// In en, this message translates to:
  /// **'Your week as a picture to share'**
  String get recapHint;

  /// No description provided for @recapReady.
  ///
  /// In en, this message translates to:
  /// **'Your weekly recap is ready'**
  String get recapReady;

  /// No description provided for @recapReadyHint.
  ///
  /// In en, this message translates to:
  /// **'See your week and share it'**
  String get recapReadyHint;

  /// No description provided for @recapPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous week'**
  String get recapPrevious;

  /// No description provided for @recapNext.
  ///
  /// In en, this message translates to:
  /// **'Next week'**
  String get recapNext;

  /// No description provided for @recapSoFar.
  ///
  /// In en, this message translates to:
  /// **'This week so far. The numbers follow what you log until Sunday ends.'**
  String get recapSoFar;

  /// No description provided for @recapNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing logged in this week.'**
  String get recapNothing;

  /// No description provided for @recapNoWorkouts.
  ///
  /// In en, this message translates to:
  /// **'No workouts in this week.'**
  String get recapNoWorkouts;

  /// No description provided for @recapNoFood.
  ///
  /// In en, this message translates to:
  /// **'No food logged in this week.'**
  String get recapNoFood;

  /// No description provided for @recapTraining.
  ///
  /// In en, this message translates to:
  /// **'Training'**
  String get recapTraining;

  /// No description provided for @recapNutrition.
  ///
  /// In en, this message translates to:
  /// **'Nutrition'**
  String get recapNutrition;

  /// No description provided for @recapComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get recapComplete;

  /// No description provided for @recapReview.
  ///
  /// In en, this message translates to:
  /// **'Week in review'**
  String get recapReview;

  /// No description provided for @recapStory.
  ///
  /// In en, this message translates to:
  /// **'Story'**
  String get recapStory;

  /// No description provided for @recapPost.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get recapPost;

  /// No description provided for @recapDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get recapDark;

  /// No description provided for @recapLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get recapLight;

  /// No description provided for @recapShowWeight.
  ///
  /// In en, this message translates to:
  /// **'Show my weight'**
  String get recapShowWeight;

  /// No description provided for @recapPhotoFirst.
  ///
  /// In en, this message translates to:
  /// **'First photo'**
  String get recapPhotoFirst;

  /// No description provided for @recapPhotoSecond.
  ///
  /// In en, this message translates to:
  /// **'Second photo'**
  String get recapPhotoSecond;

  /// No description provided for @recapPhotoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get recapPhotoRemove;

  /// No description provided for @recapPhotosHint.
  ///
  /// In en, this message translates to:
  /// **'Photos are only used for this picture. The app does not keep them.'**
  String get recapPhotosHint;

  /// No description provided for @recapPhotoFailed.
  ///
  /// In en, this message translates to:
  /// **'This photo could not be opened.'**
  String get recapPhotoFailed;

  /// No description provided for @recapBefore.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get recapBefore;

  /// No description provided for @recapNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get recapNow;

  /// No description provided for @recapReminder.
  ///
  /// In en, this message translates to:
  /// **'Remind me on Sundays at 7 pm'**
  String get recapReminder;

  /// No description provided for @recapShare.
  ///
  /// In en, this message translates to:
  /// **'Share picture'**
  String get recapShare;

  /// No description provided for @recapShareFailed.
  ///
  /// In en, this message translates to:
  /// **'The picture could not be shared.'**
  String get recapShareFailed;

  /// No description provided for @recapWorkouts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{workout} other{workouts}}'**
  String recapWorkouts(int count);

  /// No description provided for @recapTime.
  ///
  /// In en, this message translates to:
  /// **'Training time'**
  String get recapTime;

  /// No description provided for @recapHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String recapHoursMinutes(int hours, int minutes);

  /// No description provided for @recapBurned.
  ///
  /// In en, this message translates to:
  /// **'Calories burned'**
  String get recapBurned;

  /// No description provided for @recapEstimated.
  ///
  /// In en, this message translates to:
  /// **'{unit} est.'**
  String recapEstimated(String unit);

  /// No description provided for @recapSteps.
  ///
  /// In en, this message translates to:
  /// **'Steps a day'**
  String get recapSteps;

  /// No description provided for @recapActiveDays.
  ///
  /// In en, this message translates to:
  /// **'Active days'**
  String get recapActiveDays;

  /// No description provided for @recapOfDays.
  ///
  /// In en, this message translates to:
  /// **'of {days, plural, one{1 day} other{{days} days}}'**
  String recapOfDays(int days);

  /// No description provided for @recapADay.
  ///
  /// In en, this message translates to:
  /// **'{unit} a day'**
  String recapADay(String unit);

  /// No description provided for @recapGoal.
  ///
  /// In en, this message translates to:
  /// **'Goal {value}'**
  String recapGoal(String value);

  /// No description provided for @recapDaysLogged.
  ///
  /// In en, this message translates to:
  /// **'{title} · {days, plural, one{1 day} other{{days} days}} logged'**
  String recapDaysLogged(String title, int days);

  /// No description provided for @recapProtein.
  ///
  /// In en, this message translates to:
  /// **'Protein'**
  String get recapProtein;

  /// No description provided for @recapCarbs.
  ///
  /// In en, this message translates to:
  /// **'Carbs'**
  String get recapCarbs;

  /// No description provided for @recapFat.
  ///
  /// In en, this message translates to:
  /// **'Fat'**
  String get recapFat;

  /// No description provided for @recapOfGoal.
  ///
  /// In en, this message translates to:
  /// **'of {goal}'**
  String recapOfGoal(String goal);

  /// No description provided for @recapCaloriesOnGoal.
  ///
  /// In en, this message translates to:
  /// **'Calorie goal met'**
  String get recapCaloriesOnGoal;

  /// No description provided for @recapProteinOnGoal.
  ///
  /// In en, this message translates to:
  /// **'Protein goal met'**
  String get recapProteinOnGoal;

  /// No description provided for @recapCount.
  ///
  /// In en, this message translates to:
  /// **'Workouts'**
  String get recapCount;

  /// No description provided for @recapCaloriesADay.
  ///
  /// In en, this message translates to:
  /// **'Calories a day'**
  String get recapCaloriesADay;

  /// No description provided for @recapProteinADay.
  ///
  /// In en, this message translates to:
  /// **'Protein a day'**
  String get recapProteinADay;

  /// No description provided for @recapWaterADay.
  ///
  /// In en, this message translates to:
  /// **'Water a day'**
  String get recapWaterADay;

  /// No description provided for @records.
  ///
  /// In en, this message translates to:
  /// **'Personal records'**
  String get records;

  /// No description provided for @recordsHelp.
  ///
  /// In en, this message translates to:
  /// **'See how your strength has grown.'**
  String get recordsHelp;

  /// No description provided for @recordsTimeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get recordsTimeline;

  /// No description provided for @recordsExercises.
  ///
  /// In en, this message translates to:
  /// **'Exercises'**
  String get recordsExercises;

  /// No description provided for @recordsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No records yet. The first time you do an exercise sets your start; beat it and it shows here.'**
  String get recordsEmpty;

  /// No description provided for @recordsNoExercises.
  ///
  /// In en, this message translates to:
  /// **'Your exercises appear here after your first finished workout.'**
  String get recordsNoExercises;

  /// No description provided for @recordsRepsWith.
  ///
  /// In en, this message translates to:
  /// **'Most reps with {weight}'**
  String recordsRepsWith(String weight);

  /// No description provided for @recordsNew.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{New personal record!} other{{count} new personal records!}}'**
  String recordsNew(int count);

  /// No description provided for @recordsProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get recordsProgress;

  /// No description provided for @recordsChartHint.
  ///
  /// In en, this message translates to:
  /// **'Do this exercise in two workouts to see a chart.'**
  String get recordsChartHint;

  /// No description provided for @recordsChart.
  ///
  /// In en, this message translates to:
  /// **'{kind}: from {first} on {firstDay} to {last} on {lastDay}'**
  String recordsChart(
    String kind,
    String first,
    String firstDay,
    String last,
    String lastDay,
  );

  /// No description provided for @recordsEstimateHint.
  ///
  /// In en, this message translates to:
  /// **'Estimated from sets of up to 12 reps. It is not a measured maximum.'**
  String get recordsEstimateHint;

  /// No description provided for @ideas.
  ///
  /// In en, this message translates to:
  /// **'What can I eat?'**
  String get ideas;

  /// No description provided for @ideasLeft.
  ///
  /// In en, this message translates to:
  /// **'Left today'**
  String get ideasLeft;

  /// No description provided for @ideasCard.
  ///
  /// In en, this message translates to:
  /// **'{energy} left · {protein} g protein'**
  String ideasCard(String energy, String protein);

  /// No description provided for @ideasCardOver.
  ///
  /// In en, this message translates to:
  /// **'{energy} over today\'s goal'**
  String ideasCardOver(String energy);

  /// No description provided for @ideasLeftOf.
  ///
  /// In en, this message translates to:
  /// **'{left} left'**
  String ideasLeftOf(String left);

  /// No description provided for @ideasOver.
  ///
  /// In en, this message translates to:
  /// **'{amount} over'**
  String ideasOver(String amount);

  /// No description provided for @ideasEatenOf.
  ///
  /// In en, this message translates to:
  /// **'{eaten} of {goal}'**
  String ideasEatenOf(String eaten, String goal);

  /// No description provided for @ideasGrams.
  ///
  /// In en, this message translates to:
  /// **'{grams} g'**
  String ideasGrams(String grams);

  /// No description provided for @ideasCalories.
  ///
  /// In en, this message translates to:
  /// **'Calories'**
  String get ideasCalories;

  /// No description provided for @ideasProtein.
  ///
  /// In en, this message translates to:
  /// **'Protein'**
  String get ideasProtein;

  /// No description provided for @ideasCarbs.
  ///
  /// In en, this message translates to:
  /// **'Carbs'**
  String get ideasCarbs;

  /// No description provided for @ideasFat.
  ///
  /// In en, this message translates to:
  /// **'Fat'**
  String get ideasFat;

  /// No description provided for @ideasEatsAsk.
  ///
  /// In en, this message translates to:
  /// **'What do you eat?'**
  String get ideasEatsAsk;

  /// No description provided for @ideasEatsAskHelp.
  ///
  /// In en, this message translates to:
  /// **'Then the ideas suit you. You can change it any time.'**
  String get ideasEatsAskHelp;

  /// No description provided for @ideasEatsEverything.
  ///
  /// In en, this message translates to:
  /// **'Everything'**
  String get ideasEatsEverything;

  /// No description provided for @ideasEatsEggs.
  ///
  /// In en, this message translates to:
  /// **'Vegetarian with eggs'**
  String get ideasEatsEggs;

  /// No description provided for @ideasEatsVegetarian.
  ///
  /// In en, this message translates to:
  /// **'Vegetarian'**
  String get ideasEatsVegetarian;

  /// No description provided for @ideasPreferences.
  ///
  /// In en, this message translates to:
  /// **'Your food'**
  String get ideasPreferences;

  /// No description provided for @ideasPreferencesAny.
  ///
  /// In en, this message translates to:
  /// **'all ideas'**
  String get ideasPreferencesAny;

  /// No description provided for @ideasPantry.
  ///
  /// In en, this message translates to:
  /// **'What do you have at home?'**
  String get ideasPantry;

  /// No description provided for @ideasPantryHelp.
  ///
  /// In en, this message translates to:
  /// **'Pick some to see only ideas you can make now. Pick none for all ideas.'**
  String get ideasPantryHelp;

  /// No description provided for @ideasPantryClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get ideasPantryClear;

  /// No description provided for @ideasDairy.
  ///
  /// In en, this message translates to:
  /// **'Avoid dairy'**
  String get ideasDairy;

  /// No description provided for @ideasPantryRoti.
  ///
  /// In en, this message translates to:
  /// **'Roti'**
  String get ideasPantryRoti;

  /// No description provided for @ideasPantryRice.
  ///
  /// In en, this message translates to:
  /// **'Rice'**
  String get ideasPantryRice;

  /// No description provided for @ideasPantryDal.
  ///
  /// In en, this message translates to:
  /// **'Dal'**
  String get ideasPantryDal;

  /// No description provided for @ideasPantryBeans.
  ///
  /// In en, this message translates to:
  /// **'Rajma, chole'**
  String get ideasPantryBeans;

  /// No description provided for @ideasPantryPaneer.
  ///
  /// In en, this message translates to:
  /// **'Paneer'**
  String get ideasPantryPaneer;

  /// No description provided for @ideasPantryCurd.
  ///
  /// In en, this message translates to:
  /// **'Curd'**
  String get ideasPantryCurd;

  /// No description provided for @ideasPantryMilk.
  ///
  /// In en, this message translates to:
  /// **'Milk'**
  String get ideasPantryMilk;

  /// No description provided for @ideasPantryEggs.
  ///
  /// In en, this message translates to:
  /// **'Eggs'**
  String get ideasPantryEggs;

  /// No description provided for @ideasPantryChicken.
  ///
  /// In en, this message translates to:
  /// **'Chicken'**
  String get ideasPantryChicken;

  /// No description provided for @ideasPantryMutton.
  ///
  /// In en, this message translates to:
  /// **'Mutton'**
  String get ideasPantryMutton;

  /// No description provided for @ideasPantryFish.
  ///
  /// In en, this message translates to:
  /// **'Fish'**
  String get ideasPantryFish;

  /// No description provided for @ideasPantrySoya.
  ///
  /// In en, this message translates to:
  /// **'Soya, tofu'**
  String get ideasPantrySoya;

  /// No description provided for @ideasPantryIdliDosa.
  ///
  /// In en, this message translates to:
  /// **'Idli, dosa'**
  String get ideasPantryIdliDosa;

  /// No description provided for @ideasPantryOats.
  ///
  /// In en, this message translates to:
  /// **'Oats'**
  String get ideasPantryOats;

  /// No description provided for @ideasPantryVegetables.
  ///
  /// In en, this message translates to:
  /// **'Vegetables'**
  String get ideasPantryVegetables;

  /// No description provided for @ideasPantryFruit.
  ///
  /// In en, this message translates to:
  /// **'Fruit'**
  String get ideasPantryFruit;

  /// No description provided for @ideasPantryNuts.
  ///
  /// In en, this message translates to:
  /// **'Nuts'**
  String get ideasPantryNuts;

  /// No description provided for @ideasPantryWhey.
  ///
  /// In en, this message translates to:
  /// **'Whey protein'**
  String get ideasPantryWhey;

  /// No description provided for @ideasPiece.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{amount} piece} other{{amount} pieces}}'**
  String ideasPiece(int count, String amount);

  /// No description provided for @ideasCup.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{amount} cup} other{{amount} cups}}'**
  String ideasCup(int count, String amount);

  /// No description provided for @ideasTeaspoon.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{amount} teaspoon} other{{amount} teaspoons}}'**
  String ideasTeaspoon(int count, String amount);

  /// No description provided for @ideasTablespoon.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{amount} tablespoon} other{{amount} tablespoons}}'**
  String ideasTablespoon(int count, String amount);

  /// No description provided for @ideasScoop.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{amount} scoop} other{{amount} scoops}}'**
  String ideasScoop(int count, String amount);

  /// No description provided for @ideasTotal.
  ///
  /// In en, this message translates to:
  /// **'{energy} · {protein} g protein · {carbs} g carbs · {fat} g fat'**
  String ideasTotal(String energy, String protein, String carbs, String fat);

  /// No description provided for @ideasAfter.
  ///
  /// In en, this message translates to:
  /// **'After this: {energy}, protein {protein}'**
  String ideasAfter(String energy, String protein);

  /// No description provided for @ideasReplace.
  ///
  /// In en, this message translates to:
  /// **'Another idea'**
  String get ideasReplace;

  /// No description provided for @ideasAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to {meal}'**
  String ideasAdd(String meal);

  /// No description provided for @ideasNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing fits what you picked. Try more foods or another meal.'**
  String get ideasNone;

  /// No description provided for @ideasDone.
  ///
  /// In en, this message translates to:
  /// **'You have reached today\'s calories, so there is nothing to suggest. Going a little over on one day is fine.'**
  String get ideasDone;

  /// No description provided for @ideasNote.
  ///
  /// In en, this message translates to:
  /// **'Values come from the app\'s food catalog (USDA). Your own cooking differs, most of all in oil. If you have an allergy, check every ingredient. These are ideas, not medical advice.'**
  String get ideasNote;

  /// No description provided for @muscles.
  ///
  /// In en, this message translates to:
  /// **'Muscle map'**
  String get muscles;

  /// No description provided for @musclesHelp.
  ///
  /// In en, this message translates to:
  /// **'See what you trained and what may be ready again.'**
  String get musclesHelp;

  /// No description provided for @musclesFront.
  ///
  /// In en, this message translates to:
  /// **'Front'**
  String get musclesFront;

  /// No description provided for @musclesBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get musclesBack;

  /// No description provided for @musclesTap.
  ///
  /// In en, this message translates to:
  /// **'Tap a muscle to see its history.'**
  String get musclesTap;

  /// No description provided for @musclesFigure.
  ///
  /// In en, this message translates to:
  /// **'Body, {side}. Every muscle is listed below.'**
  String musclesFigure(String side);

  /// No description provided for @musclesAll.
  ///
  /// In en, this message translates to:
  /// **'All muscles'**
  String get musclesAll;

  /// No description provided for @muscleFrontDelts.
  ///
  /// In en, this message translates to:
  /// **'Front shoulders'**
  String get muscleFrontDelts;

  /// No description provided for @muscleSideDelts.
  ///
  /// In en, this message translates to:
  /// **'Side shoulders'**
  String get muscleSideDelts;

  /// No description provided for @muscleRearDelts.
  ///
  /// In en, this message translates to:
  /// **'Rear shoulders'**
  String get muscleRearDelts;

  /// No description provided for @muscleBiceps.
  ///
  /// In en, this message translates to:
  /// **'Biceps'**
  String get muscleBiceps;

  /// No description provided for @muscleTriceps.
  ///
  /// In en, this message translates to:
  /// **'Triceps'**
  String get muscleTriceps;

  /// No description provided for @muscleForearms.
  ///
  /// In en, this message translates to:
  /// **'Forearms'**
  String get muscleForearms;

  /// No description provided for @muscleUpperBack.
  ///
  /// In en, this message translates to:
  /// **'Upper back'**
  String get muscleUpperBack;

  /// No description provided for @muscleLats.
  ///
  /// In en, this message translates to:
  /// **'Lats'**
  String get muscleLats;

  /// No description provided for @muscleLowerBack.
  ///
  /// In en, this message translates to:
  /// **'Lower back'**
  String get muscleLowerBack;

  /// No description provided for @muscleAbs.
  ///
  /// In en, this message translates to:
  /// **'Abs'**
  String get muscleAbs;

  /// No description provided for @muscleObliques.
  ///
  /// In en, this message translates to:
  /// **'Obliques'**
  String get muscleObliques;

  /// No description provided for @muscleQuads.
  ///
  /// In en, this message translates to:
  /// **'Quadriceps'**
  String get muscleQuads;

  /// No description provided for @muscleHamstrings.
  ///
  /// In en, this message translates to:
  /// **'Hamstrings'**
  String get muscleHamstrings;

  /// No description provided for @muscleGlutes.
  ///
  /// In en, this message translates to:
  /// **'Glutes'**
  String get muscleGlutes;

  /// No description provided for @muscleCalves.
  ///
  /// In en, this message translates to:
  /// **'Calves'**
  String get muscleCalves;

  /// No description provided for @muscleRecent.
  ///
  /// In en, this message translates to:
  /// **'Recently trained'**
  String get muscleRecent;

  /// No description provided for @muscleSoon.
  ///
  /// In en, this message translates to:
  /// **'Training again soon'**
  String get muscleSoon;

  /// No description provided for @muscleRecovered.
  ///
  /// In en, this message translates to:
  /// **'Potentially recovered'**
  String get muscleRecovered;

  /// No description provided for @muscleNoData.
  ///
  /// In en, this message translates to:
  /// **'Not enough data'**
  String get muscleNoData;

  /// No description provided for @musclesNote.
  ///
  /// In en, this message translates to:
  /// **'This is an estimate from the time since your last workout, not a measurement of your body. A muscle is recently trained for 24 hours and potentially recovered after 48, or after 72 if you did 8 or more sets. How you feel counts more: if a muscle is sore, give it more time.'**
  String get musclesNote;

  /// No description provided for @muscleAgoHours.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =0{less than an hour ago} one{1 hour ago} other{{hours} hours ago}}'**
  String muscleAgoHours(int hours);

  /// No description provided for @muscleAgoDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, one{1 day ago} other{{days} days ago}}'**
  String muscleAgoDays(int days);

  /// No description provided for @muscleFrom.
  ///
  /// In en, this message translates to:
  /// **'Potentially recovered from {time}'**
  String muscleFrom(String time);

  /// No description provided for @muscleNever.
  ///
  /// In en, this message translates to:
  /// **'No finished sets for this muscle yet.'**
  String get muscleNever;

  /// No description provided for @muscleLast.
  ///
  /// In en, this message translates to:
  /// **'Last trained'**
  String get muscleLast;

  /// No description provided for @muscleWeek.
  ///
  /// In en, this message translates to:
  /// **'Sets in the last 7 days'**
  String get muscleWeek;

  /// No description provided for @muscleOften.
  ///
  /// In en, this message translates to:
  /// **'Workouts in the last 4 weeks'**
  String get muscleOften;

  /// No description provided for @muscleSets.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 set} other{{sets} sets}}'**
  String muscleSets(num count, String sets);

  /// No description provided for @muscleVolume.
  ///
  /// In en, this message translates to:
  /// **'{weight} volume'**
  String muscleVolume(String weight);

  /// No description provided for @muscleHalf.
  ///
  /// In en, this message translates to:
  /// **'Where this muscle only helps, a set and its volume count half.'**
  String get muscleHalf;

  /// No description provided for @musclesUnknown.
  ///
  /// In en, this message translates to:
  /// **'Not on the map yet'**
  String get musclesUnknown;

  /// No description provided for @musclesUnknownHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose what these exercises train, so they count here.'**
  String get musclesUnknownHelp;

  /// No description provided for @musclesChoose.
  ///
  /// In en, this message translates to:
  /// **'What does it train?'**
  String get musclesChoose;

  /// No description provided for @musclesChooseHelp.
  ///
  /// In en, this message translates to:
  /// **'{exercise}: pick the main muscles.'**
  String musclesChooseHelp(String exercise);

  /// No description provided for @musclesTrained.
  ///
  /// In en, this message translates to:
  /// **'Muscles trained'**
  String get musclesTrained;

  /// No description provided for @musclesNotChosen.
  ///
  /// In en, this message translates to:
  /// **'Not chosen yet'**
  String get musclesNotChosen;

  /// No description provided for @weekTitle.
  ///
  /// In en, this message translates to:
  /// **'Your week'**
  String get weekTitle;

  /// No description provided for @weekPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan your week'**
  String get weekPlan;

  /// No description provided for @weekPlanHelp.
  ///
  /// In en, this message translates to:
  /// **'Pick your training days. If you miss one, get a new week suggested.'**
  String get weekPlanHelp;

  /// No description provided for @weekDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get weekDone;

  /// No description provided for @weekMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get weekMissed;

  /// No description provided for @weekSkipped.
  ///
  /// In en, this message translates to:
  /// **'Left out'**
  String get weekSkipped;

  /// No description provided for @weekPlanned.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get weekPlanned;

  /// No description provided for @weekToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get weekToday;

  /// No description provided for @weekRest.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get weekRest;

  /// No description provided for @weekMissedOne.
  ///
  /// In en, this message translates to:
  /// **'You missed {workout} on {day}.'**
  String weekMissedOne(String workout, String day);

  /// No description provided for @weekMissedMany.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{You missed 1 workout this week.} other{You missed {count} workouts this week.}}'**
  String weekMissedMany(int count);

  /// No description provided for @weekSee.
  ///
  /// In en, this message translates to:
  /// **'See a new week'**
  String get weekSee;

  /// No description provided for @weekSuggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested for the rest of the week'**
  String get weekSuggested;

  /// No description provided for @weekMoved.
  ///
  /// In en, this message translates to:
  /// **'was {day}'**
  String weekMoved(String day);

  /// No description provided for @weekLeaveOut.
  ///
  /// In en, this message translates to:
  /// **'Leave out {workouts}.'**
  String weekLeaveOut(String workouts);

  /// No description provided for @weekCovered.
  ///
  /// In en, this message translates to:
  /// **'Your other workouts this week train the same muscles.'**
  String get weekCovered;

  /// No description provided for @weekNoRoom.
  ///
  /// In en, this message translates to:
  /// **'There is no day left that gives your muscles enough rest. Leaving a workout out is fine: go on with the next one.'**
  String get weekNoRoom;

  /// No description provided for @weekNoDouble.
  ///
  /// In en, this message translates to:
  /// **'No workout gets longer to make up for a missed one.'**
  String get weekNoDouble;

  /// No description provided for @weekRules.
  ///
  /// In en, this message translates to:
  /// **'The suggestion keeps one workout a day, no more days in a row than your plan has, and 48 hours between workouts for the same muscle, or 72 after 8 or more sets. This is a rule of thumb; how you feel counts more.'**
  String get weekRules;

  /// No description provided for @weekAccept.
  ///
  /// In en, this message translates to:
  /// **'Use this week'**
  String get weekAccept;

  /// No description provided for @weekKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep my week'**
  String get weekKeep;

  /// No description provided for @weekKeepHelp.
  ///
  /// In en, this message translates to:
  /// **'Keeping it leaves the missed workout out and moves nothing.'**
  String get weekKeepHelp;

  /// No description provided for @weekUndo.
  ///
  /// In en, this message translates to:
  /// **'Go back to my plan'**
  String get weekUndo;

  /// No description provided for @weekChanged.
  ///
  /// In en, this message translates to:
  /// **'You changed this week. Next week follows your plan again.'**
  String get weekChanged;

  /// No description provided for @weekSaved.
  ///
  /// In en, this message translates to:
  /// **'Your week is saved.'**
  String get weekSaved;

  /// No description provided for @weekEdit.
  ///
  /// In en, this message translates to:
  /// **'Change the plan'**
  String get weekEdit;

  /// No description provided for @weekStop.
  ///
  /// In en, this message translates to:
  /// **'Stop planning'**
  String get weekStop;

  /// No description provided for @weekStopAsk.
  ///
  /// In en, this message translates to:
  /// **'Stop planning your week? Your routines and workouts stay.'**
  String get weekStopAsk;

  /// No description provided for @weekDays.
  ///
  /// In en, this message translates to:
  /// **'On which days do you train?'**
  String get weekDays;

  /// No description provided for @weekWhat.
  ///
  /// In en, this message translates to:
  /// **'What do you train?'**
  String get weekWhat;

  /// No description provided for @weekOwn.
  ///
  /// In en, this message translates to:
  /// **'My routines'**
  String get weekOwn;

  /// No description provided for @weekOwnHelp.
  ///
  /// In en, this message translates to:
  /// **'Tap them in the order you do them.'**
  String get weekOwnHelp;

  /// No description provided for @weekOwnEmpty.
  ///
  /// In en, this message translates to:
  /// **'You have no routines yet. Make one in the Gym tab, or pick a ready-made plan.'**
  String get weekOwnEmpty;

  /// No description provided for @weekPreview.
  ///
  /// In en, this message translates to:
  /// **'This is your week'**
  String get weekPreview;

  /// No description provided for @weekPreviewNext.
  ///
  /// In en, this message translates to:
  /// **'With more or fewer workouts than days, the next week goes on where this one ends.'**
  String get weekPreviewNext;

  /// No description provided for @weekEmpty.
  ///
  /// In en, this message translates to:
  /// **'No workouts planned this week. Your plan starts again on Monday.'**
  String get weekEmpty;

  /// No description provided for @photos.
  ///
  /// In en, this message translates to:
  /// **'Progress photos'**
  String get photos;

  /// No description provided for @photosHelp.
  ///
  /// In en, this message translates to:
  /// **'See your change over time. Photos stay on this phone.'**
  String get photosHelp;

  /// No description provided for @photosPrivate.
  ///
  /// In en, this message translates to:
  /// **'Only on this phone. No upload, no AI, not in your gallery.'**
  String get photosPrivate;

  /// No description provided for @photosEmpty.
  ///
  /// In en, this message translates to:
  /// **'No photos yet. Take one from the front, the side and the back about once a month: same place, same light, same distance.'**
  String get photosEmpty;

  /// No description provided for @photosNone.
  ///
  /// In en, this message translates to:
  /// **'No photos from this angle yet.'**
  String get photosNone;

  /// No description provided for @photosAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get photosAll;

  /// No description provided for @photoFront.
  ///
  /// In en, this message translates to:
  /// **'Front'**
  String get photoFront;

  /// No description provided for @photoSide.
  ///
  /// In en, this message translates to:
  /// **'Side'**
  String get photoSide;

  /// No description provided for @photoBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get photoBack;

  /// No description provided for @photosAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get photosAdd;

  /// No description provided for @photosCamera.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get photosCamera;

  /// No description provided for @photosGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from the gallery'**
  String get photosGallery;

  /// No description provided for @mealPhotos.
  ///
  /// In en, this message translates to:
  /// **'Meal pictures'**
  String get mealPhotos;

  /// No description provided for @mealPhotoAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a picture'**
  String get mealPhotoAdd;

  /// No description provided for @mealPhotoEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit picture'**
  String get mealPhotoEdit;

  /// No description provided for @mealPhotoName.
  ///
  /// In en, this message translates to:
  /// **'Name of the meal'**
  String get mealPhotoName;

  /// No description provided for @mealPhotoOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the picture of {name}'**
  String mealPhotoOpen(String name);

  /// No description provided for @mealPhotosEmpty.
  ///
  /// In en, this message translates to:
  /// **'No pictures yet. Take one of your next meal.'**
  String get mealPhotosEmpty;

  /// No description provided for @mealPhotosPrivate.
  ///
  /// In en, this message translates to:
  /// **'Your meals, to look back at. They stay on this phone and are in your backup.'**
  String get mealPhotosPrivate;

  /// No description provided for @photosGalleryHelp.
  ///
  /// In en, this message translates to:
  /// **'The app makes its own copy. The one in your gallery stays there.'**
  String get photosGalleryHelp;

  /// No description provided for @photosCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get photosCompare;

  /// No description provided for @photosPickFailed.
  ///
  /// In en, this message translates to:
  /// **'The photo could not be opened. If you refused access to the camera, you can allow it in the phone\'s settings.'**
  String get photosPickFailed;

  /// No description provided for @photoNew.
  ///
  /// In en, this message translates to:
  /// **'New photo'**
  String get photoNew;

  /// No description provided for @photoEdit.
  ///
  /// In en, this message translates to:
  /// **'Change the photo\'s details'**
  String get photoEdit;

  /// No description provided for @photoAnother.
  ///
  /// In en, this message translates to:
  /// **'Another photo'**
  String get photoAnother;

  /// No description provided for @photoAdjustHelp.
  ///
  /// In en, this message translates to:
  /// **'Drag the photo with one finger, zoom with two. Only the part you see is kept.'**
  String get photoAdjustHelp;

  /// No description provided for @photoAngle.
  ///
  /// In en, this message translates to:
  /// **'From where was it taken?'**
  String get photoAngle;

  /// No description provided for @photoDay.
  ///
  /// In en, this message translates to:
  /// **'Taken on'**
  String get photoDay;

  /// No description provided for @photoLabel.
  ///
  /// In en, this message translates to:
  /// **'{angle}, {day}'**
  String photoLabel(String angle, String day);

  /// No description provided for @photoDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete the photo'**
  String get photoDelete;

  /// No description provided for @photoDeleteAsk.
  ///
  /// In en, this message translates to:
  /// **'Delete this photo? It cannot be brought back.'**
  String get photoDeleteAsk;

  /// No description provided for @photoGone.
  ///
  /// In en, this message translates to:
  /// **'This photo\'s file is gone.'**
  String get photoGone;

  /// No description provided for @photosBackup.
  ///
  /// In en, this message translates to:
  /// **'Put photos in my backup file'**
  String get photosBackup;

  /// No description provided for @photosBackupHelp.
  ///
  /// In en, this message translates to:
  /// **'Off unless you turn it on. The file is not protected: whoever has it can see your photos.'**
  String get photosBackupHelp;

  /// No description provided for @photosCompareNeed.
  ///
  /// In en, this message translates to:
  /// **'Add two photos from the same angle on different days to compare them.'**
  String get photosCompareNeed;

  /// No description provided for @photoBefore.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get photoBefore;

  /// No description provided for @photoAfter.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get photoAfter;

  /// No description provided for @photoChooseBefore.
  ///
  /// In en, this message translates to:
  /// **'Choose the photo before'**
  String get photoChooseBefore;

  /// No description provided for @photoChooseAfter.
  ///
  /// In en, this message translates to:
  /// **'Choose the photo after'**
  String get photoChooseAfter;

  /// No description provided for @photoSpanMonths.
  ///
  /// In en, this message translates to:
  /// **'{months, plural, one{1 month} other{{months} months}}'**
  String photoSpanMonths(int months);

  /// No description provided for @photoSpanFirst.
  ///
  /// In en, this message translates to:
  /// **'Since the start'**
  String get photoSpanFirst;

  /// No description provided for @photosBetween.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, one{1 day apart} other{{days} days apart}}'**
  String photosBetween(int days);

  /// No description provided for @photosAlign.
  ///
  /// In en, this message translates to:
  /// **'Pinch and drag a photo to line it up with the other. The photo itself does not change.'**
  String get photosAlign;

  /// No description provided for @photosShare.
  ///
  /// In en, this message translates to:
  /// **'Share the comparison'**
  String get photosShare;

  /// No description provided for @photosShareAsk.
  ///
  /// In en, this message translates to:
  /// **'This picture shows your body. It leaves the app and goes where you send it. Share it?'**
  String get photosShareAsk;

  /// No description provided for @photosShareYes.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get photosShareYes;

  /// No description provided for @photosShareFailed.
  ///
  /// In en, this message translates to:
  /// **'The picture could not be shared.'**
  String get photosShareFailed;

  /// No description provided for @gymGoal.
  ///
  /// In en, this message translates to:
  /// **'Plan: {goal}'**
  String gymGoal(String goal);

  /// No description provided for @gymGoalReps.
  ///
  /// In en, this message translates to:
  /// **'{range} reps'**
  String gymGoalReps(String range);

  /// No description provided for @gymGoalSeconds.
  ///
  /// In en, this message translates to:
  /// **'{range} s'**
  String gymGoalSeconds(String range);

  /// No description provided for @planImport.
  ///
  /// In en, this message translates to:
  /// **'Import my plan (PDF)'**
  String get planImport;

  /// No description provided for @planImportHelp.
  ///
  /// In en, this message translates to:
  /// **'Reads your workouts and meals from a PDF'**
  String get planImportHelp;

  /// No description provided for @planImportHow.
  ///
  /// In en, this message translates to:
  /// **'Choose the PDF with your workout plan, your diet, or both. The app finds the training days, exercises, meals and calories in it. You check everything before it is saved.'**
  String get planImportHow;

  /// No description provided for @planImportPrivate.
  ///
  /// In en, this message translates to:
  /// **'The file is read on this phone. It is not sent anywhere, and the app does not keep it.'**
  String get planImportPrivate;

  /// No description provided for @planImportPick.
  ///
  /// In en, this message translates to:
  /// **'Choose PDF'**
  String get planImportPick;

  /// No description provided for @planImportOther.
  ///
  /// In en, this message translates to:
  /// **'Choose another PDF'**
  String get planImportOther;

  /// No description provided for @planImportReading.
  ///
  /// In en, this message translates to:
  /// **'Reading your plan…'**
  String get planImportReading;

  /// No description provided for @planImportLocked.
  ///
  /// In en, this message translates to:
  /// **'This PDF is locked with a password. Save a copy without one and try again.'**
  String get planImportLocked;

  /// No description provided for @planImportNoText.
  ///
  /// In en, this message translates to:
  /// **'This PDF holds only pictures, like a scan or photos. The app cannot read text in pictures. Use the PDF you get from Word, Google Docs or a website.'**
  String get planImportNoText;

  /// No description provided for @planImportUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This file could not be read. Check that it is a PDF and that it opens on your phone.'**
  String get planImportUnreadable;

  /// No description provided for @planImportNothing.
  ///
  /// In en, this message translates to:
  /// **'No workouts or meals were found in this PDF. The app looks for training days with exercises like “Squat: 3 × 8–12”, and for a table of meals with calories.'**
  String get planImportNothing;

  /// No description provided for @planImportCheck.
  ///
  /// In en, this message translates to:
  /// **'Check what was found. Tap anything to change it. Nothing is saved until you tap Save.'**
  String get planImportCheck;

  /// No description provided for @planImportWorkouts.
  ///
  /// In en, this message translates to:
  /// **'Workouts'**
  String get planImportWorkouts;

  /// No description provided for @planImportNoWorkouts.
  ///
  /// In en, this message translates to:
  /// **'No workouts were found in this PDF.'**
  String get planImportNoWorkouts;

  /// No description provided for @planImportMeals.
  ///
  /// In en, this message translates to:
  /// **'Meals'**
  String get planImportMeals;

  /// No description provided for @planImportNoMeals.
  ///
  /// In en, this message translates to:
  /// **'No meals were found in this PDF.'**
  String get planImportNoMeals;

  /// No description provided for @planImportMealsHelp.
  ///
  /// In en, this message translates to:
  /// **'Calories and macros are the numbers written in your plan. Each meal is saved as one entry.'**
  String get planImportMealsHelp;

  /// No description provided for @planImportSets.
  ///
  /// In en, this message translates to:
  /// **'The plan says {stated} sets for this day, but {found} were found. Please compare.'**
  String planImportSets(int stated, int found);

  /// No description provided for @planImportInPlan.
  ///
  /// In en, this message translates to:
  /// **'In your plan: {name}'**
  String planImportInPlan(String name);

  /// No description provided for @planImportNew.
  ///
  /// In en, this message translates to:
  /// **'New exercise, added to your list'**
  String get planImportNew;

  /// No description provided for @planImportChoose.
  ///
  /// In en, this message translates to:
  /// **'Not known. Tap to choose the exercise.'**
  String get planImportChoose;

  /// No description provided for @planImportNoKcal.
  ///
  /// In en, this message translates to:
  /// **'No calories in the plan. Tap to add them.'**
  String get planImportNoKcal;

  /// No description provided for @planImportWeek.
  ///
  /// In en, this message translates to:
  /// **'Use as my week plan'**
  String get planImportWeek;

  /// No description provided for @planImportWeekHelp.
  ///
  /// In en, this message translates to:
  /// **'Each workout gets its day in the Gym tab. Replaces the week plan you have now.'**
  String get planImportWeekHelp;

  /// No description provided for @planImportGoal.
  ///
  /// In en, this message translates to:
  /// **'Use as my daily goal'**
  String get planImportGoal;

  /// No description provided for @planImportGoalHelp.
  ///
  /// In en, this message translates to:
  /// **'{numbers}. Replaces the goals you have now.'**
  String planImportGoalHelp(String numbers);

  /// No description provided for @planImportAgain.
  ///
  /// In en, this message translates to:
  /// **'Replaces the plan you imported before, with any changes you made to it.'**
  String get planImportAgain;

  /// No description provided for @planImportFix.
  ///
  /// In en, this message translates to:
  /// **'Finish the entries marked in red, or remove them.'**
  String get planImportFix;

  /// No description provided for @planImportSaved.
  ///
  /// In en, this message translates to:
  /// **'Your plan is saved. Workouts are in the Gym tab, meals under Add, Meal templates.'**
  String get planImportSaved;

  /// No description provided for @planImportDay.
  ///
  /// In en, this message translates to:
  /// **'My plan: whole day'**
  String get planImportDay;

  /// No description provided for @planImportOr.
  ///
  /// In en, this message translates to:
  /// **'Your plan allows a choice'**
  String get planImportOr;

  /// No description provided for @planImportOtherExercise.
  ///
  /// In en, this message translates to:
  /// **'Choose another exercise'**
  String get planImportOtherExercise;

  /// No description provided for @planImportSetsLabel.
  ///
  /// In en, this message translates to:
  /// **'Sets'**
  String get planImportSetsLabel;

  /// No description provided for @planImportFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get planImportFrom;

  /// No description provided for @planImportTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get planImportTo;

  /// No description provided for @planImportRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from the import'**
  String get planImportRemove;

  /// No description provided for @planImportDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get planImportDone;

  /// No description provided for @planImportFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get planImportFood;

  /// No description provided for @planImportKcal.
  ///
  /// In en, this message translates to:
  /// **'Calories (kcal)'**
  String get planImportKcal;

  /// No description provided for @planImportProtein.
  ///
  /// In en, this message translates to:
  /// **'Protein (g)'**
  String get planImportProtein;

  /// No description provided for @planImportCarbs.
  ///
  /// In en, this message translates to:
  /// **'Carbs (g)'**
  String get planImportCarbs;

  /// No description provided for @planImportFat.
  ///
  /// In en, this message translates to:
  /// **'Fat (g)'**
  String get planImportFat;

  /// No description provided for @liveSlideStart.
  ///
  /// In en, this message translates to:
  /// **'Slide to start'**
  String get liveSlideStart;

  /// No description provided for @liveSlideDone.
  ///
  /// In en, this message translates to:
  /// **'Slide when the set is done'**
  String get liveSlideDone;

  /// No description provided for @liveSlideSave.
  ///
  /// In en, this message translates to:
  /// **'Slide to save the set'**
  String get liveSlideSave;

  /// No description provided for @liveSlideFinish.
  ///
  /// In en, this message translates to:
  /// **'Slide to finish'**
  String get liveSlideFinish;

  /// No description provided for @liveExercise.
  ///
  /// In en, this message translates to:
  /// **'Exercise {number} of {total}'**
  String liveExercise(int number, int total);

  /// No description provided for @livePrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous exercise'**
  String get livePrevious;

  /// No description provided for @liveNext.
  ///
  /// In en, this message translates to:
  /// **'Next exercise'**
  String get liveNext;

  /// No description provided for @liveSet.
  ///
  /// In en, this message translates to:
  /// **'Set {number}'**
  String liveSet(int number);

  /// No description provided for @liveSetsDone.
  ///
  /// In en, this message translates to:
  /// **'of {total} sets'**
  String liveSetsDone(int total);

  /// No description provided for @liveRest.
  ///
  /// In en, this message translates to:
  /// **'rest'**
  String get liveRest;

  /// No description provided for @liveRestStart.
  ///
  /// In en, this message translates to:
  /// **'Rest timer'**
  String get liveRestStart;

  /// No description provided for @liveRestStop.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get liveRestStop;

  /// No description provided for @liveRestSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String liveRestSeconds(int seconds);

  /// No description provided for @liveRestLess.
  ///
  /// In en, this message translates to:
  /// **'15 seconds less rest'**
  String get liveRestLess;

  /// No description provided for @liveRestMore.
  ///
  /// In en, this message translates to:
  /// **'15 seconds more rest'**
  String get liveRestMore;

  /// No description provided for @restStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get restStart;

  /// No description provided for @restStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get restStop;

  /// No description provided for @restLast.
  ///
  /// In en, this message translates to:
  /// **'Last rest: {time}'**
  String restLast(String time);

  /// No description provided for @liveLast.
  ///
  /// In en, this message translates to:
  /// **'Last time: {set}'**
  String liveLast(String set);

  /// No description provided for @liveWeight.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get liveWeight;

  /// No description provided for @liveAllSets.
  ///
  /// In en, this message translates to:
  /// **'All sets'**
  String get liveAllSets;

  /// No description provided for @liveBar.
  ///
  /// In en, this message translates to:
  /// **'{bar} bar'**
  String liveBar(String bar);

  /// No description provided for @livePlates.
  ///
  /// In en, this message translates to:
  /// **'{bar} bar, on each side {plates}'**
  String livePlates(String bar, String plates);

  /// No description provided for @gymTools.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get gymTools;

  /// No description provided for @music.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get music;

  /// No description provided for @musicHelp.
  ///
  /// In en, this message translates to:
  /// **'The songs on your phone, with a playlist for the gym'**
  String get musicHelp;

  /// No description provided for @musicGym.
  ///
  /// In en, this message translates to:
  /// **'Gym playlist'**
  String get musicGym;

  /// No description provided for @musicWarmUp.
  ///
  /// In en, this message translates to:
  /// **'Warm-up'**
  String get musicWarmUp;

  /// No description provided for @musicAll.
  ///
  /// In en, this message translates to:
  /// **'All songs'**
  String get musicAll;

  /// No description provided for @musicChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose your songs'**
  String get musicChoose;

  /// No description provided for @musicPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get musicPlay;

  /// No description provided for @musicPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get musicPause;

  /// No description provided for @musicNext.
  ///
  /// In en, this message translates to:
  /// **'Next song'**
  String get musicNext;

  /// No description provided for @musicPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous song'**
  String get musicPrevious;

  /// No description provided for @musicShuffle.
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get musicShuffle;

  /// No description provided for @musicRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get musicRepeat;

  /// No description provided for @musicRepeatAll.
  ///
  /// In en, this message translates to:
  /// **'Repeating all songs'**
  String get musicRepeatAll;

  /// No description provided for @musicRepeatOne.
  ///
  /// In en, this message translates to:
  /// **'Repeating this song'**
  String get musicRepeatOne;

  /// No description provided for @musicAdd.
  ///
  /// In en, this message translates to:
  /// **'Add songs'**
  String get musicAdd;

  /// No description provided for @musicEmpty.
  ///
  /// In en, this message translates to:
  /// **'No songs in this playlist yet.'**
  String get musicEmpty;

  /// No description provided for @musicWelcome.
  ///
  /// In en, this message translates to:
  /// **'Train to your own songs'**
  String get musicWelcome;

  /// No description provided for @musicWelcomeHelp.
  ///
  /// In en, this message translates to:
  /// **'PhysiqueOS plays the songs saved on your phone. Nothing is uploaded. Android asks you first.'**
  String get musicWelcomeHelp;

  /// No description provided for @musicAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow access'**
  String get musicAllow;

  /// No description provided for @musicRefused.
  ///
  /// In en, this message translates to:
  /// **'PhysiqueOS may not see your songs. In the phone\'s settings, open Permissions and allow music and audio.'**
  String get musicRefused;

  /// No description provided for @musicSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get musicSettings;

  /// No description provided for @musicNone.
  ///
  /// In en, this message translates to:
  /// **'No songs on this phone'**
  String get musicNone;

  /// No description provided for @musicNoneHelp.
  ///
  /// In en, this message translates to:
  /// **'Copy or download music files to your phone. Songs inside apps such as Spotify cannot be played here.'**
  String get musicNoneHelp;

  /// No description provided for @musicLookAgain.
  ///
  /// In en, this message translates to:
  /// **'Look again'**
  String get musicLookAgain;

  /// No description provided for @musicFailed.
  ///
  /// In en, this message translates to:
  /// **'This song cannot be played.'**
  String get musicFailed;

  /// No description provided for @musicSongs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}}'**
  String musicSongs(int count);

  /// No description provided for @musicPlace.
  ///
  /// In en, this message translates to:
  /// **'Song {number} of {count}'**
  String musicPlace(int number, int count);

  /// No description provided for @diaryMonth.
  ///
  /// In en, this message translates to:
  /// **'Shows or hides the month'**
  String get diaryMonth;

  /// No description provided for @diaryLogged.
  ///
  /// In en, this message translates to:
  /// **'food logged'**
  String get diaryLogged;

  /// No description provided for @diaryEaten.
  ///
  /// In en, this message translates to:
  /// **'{unit} eaten'**
  String diaryEaten(String unit);

  /// No description provided for @diaryLeft.
  ///
  /// In en, this message translates to:
  /// **'{unit} left'**
  String diaryLeft(String unit);

  /// No description provided for @diaryOver.
  ///
  /// In en, this message translates to:
  /// **'{unit} over'**
  String diaryOver(String unit);

  /// No description provided for @diaryTimeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get diaryTimeline;

  /// No description provided for @diaryDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get diaryDetails;

  /// No description provided for @diaryProtein.
  ///
  /// In en, this message translates to:
  /// **'{grams} g protein'**
  String diaryProtein(int grams);

  /// No description provided for @diaryLog.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get diaryLog;

  /// No description provided for @diaryLogFood.
  ///
  /// In en, this message translates to:
  /// **'Log {food}'**
  String diaryLogFood(String food);

  /// No description provided for @diaryEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get diaryEdit;

  /// No description provided for @diaryEditFood.
  ///
  /// In en, this message translates to:
  /// **'Edit {food}'**
  String diaryEditFood(String food);

  /// No description provided for @diaryEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit meal'**
  String get diaryEditTitle;

  /// No description provided for @diaryEditHelp.
  ///
  /// In en, this message translates to:
  /// **'Untick what you did not eat, or change an amount. This changes only this day, not your plan.'**
  String get diaryEditHelp;

  /// No description provided for @diaryEditAbout.
  ///
  /// In en, this message translates to:
  /// **'about {energy}'**
  String diaryEditAbout(String energy);

  /// No description provided for @diaryEditUnknown.
  ///
  /// In en, this message translates to:
  /// **'Not in the food database'**
  String get diaryEditUnknown;

  /// No description provided for @diaryEditEaten.
  ///
  /// In en, this message translates to:
  /// **'What you ate'**
  String get diaryEditEaten;

  /// No description provided for @diaryEditNumbers.
  ///
  /// In en, this message translates to:
  /// **'Tap a number to change it.'**
  String get diaryEditNumbers;

  /// No description provided for @diaryEditTakenOff.
  ///
  /// In en, this message translates to:
  /// **'Your changes are counted with values from the food database, so this is an estimate. Tap a number to change it.'**
  String get diaryEditTakenOff;

  /// No description provided for @diaryEditAddFood.
  ///
  /// In en, this message translates to:
  /// **'Add food'**
  String get diaryEditAddFood;

  /// No description provided for @diaryEditSearch.
  ///
  /// In en, this message translates to:
  /// **'Search foods'**
  String get diaryEditSearch;

  /// No description provided for @diaryEditStillCounted.
  ///
  /// In en, this message translates to:
  /// **'Not in the food database, so the numbers above do not follow: {foods}. Tap a number to change it.'**
  String diaryEditStillCounted(String foods);

  /// No description provided for @diaryEditCalories.
  ///
  /// In en, this message translates to:
  /// **'Calories'**
  String get diaryEditCalories;

  /// No description provided for @diaryEditProtein.
  ///
  /// In en, this message translates to:
  /// **'Protein'**
  String get diaryEditProtein;

  /// No description provided for @diaryEditCarbs.
  ///
  /// In en, this message translates to:
  /// **'Carbs'**
  String get diaryEditCarbs;

  /// No description provided for @diaryEditFat.
  ///
  /// In en, this message translates to:
  /// **'Fat'**
  String get diaryEditFat;

  /// No description provided for @diaryEditLog.
  ///
  /// In en, this message translates to:
  /// **'Log what I ate'**
  String get diaryEditLog;

  /// No description provided for @diaryEditSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get diaryEditSave;

  /// No description provided for @diaryEditAmount.
  ///
  /// In en, this message translates to:
  /// **'Change the amount'**
  String get diaryEditAmount;

  /// No description provided for @diaryEditRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from this day'**
  String get diaryEditRemove;

  /// No description provided for @diaryPutBack.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Put back 1 removed meal} other{Put back {count} removed meals}}'**
  String diaryPutBack(int count);

  /// No description provided for @diaryAdd.
  ///
  /// In en, this message translates to:
  /// **'Add food'**
  String get diaryAdd;

  /// No description provided for @diaryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing logged yet.'**
  String get diaryEmpty;

  /// No description provided for @trendsMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get trendsMonth;

  /// No description provided for @trendsFourMonths.
  ///
  /// In en, this message translates to:
  /// **'4 months'**
  String get trendsFourMonths;

  /// No description provided for @trendsYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get trendsYear;

  /// No description provided for @trendsDays.
  ///
  /// In en, this message translates to:
  /// **'Your training days'**
  String get trendsDays;

  /// No description provided for @trendsDaysHelp.
  ///
  /// In en, this message translates to:
  /// **'The stronger the red, the more sets you did'**
  String get trendsDaysHelp;

  /// No description provided for @trendsDaysSpoken.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 day with a workout} other{{count} days with a workout}} since {day}'**
  String trendsDaysSpoken(int count, String day);

  /// No description provided for @trendsDaysEmpty.
  ///
  /// In en, this message translates to:
  /// **'No workouts in this time yet. A day lights up when you finish one.'**
  String get trendsDaysEmpty;

  /// No description provided for @trendsWeeks.
  ///
  /// In en, this message translates to:
  /// **'Weeks in a row'**
  String get trendsWeeks;

  /// No description provided for @trendsLongest.
  ///
  /// In en, this message translates to:
  /// **'Longest: {weeks}'**
  String trendsLongest(int weeks);

  /// No description provided for @trendsWorkouts.
  ///
  /// In en, this message translates to:
  /// **'Workouts'**
  String get trendsWorkouts;

  /// No description provided for @trendsSince.
  ///
  /// In en, this message translates to:
  /// **'Since {day}'**
  String trendsSince(String day);

  /// No description provided for @trendsGoal.
  ///
  /// In en, this message translates to:
  /// **'Goal: {weight}'**
  String trendsGoal(String weight);

  /// No description provided for @trendsGained.
  ///
  /// In en, this message translates to:
  /// **'{gained} gained, {left} to go'**
  String trendsGained(String gained, String left);

  /// No description provided for @trendsLost.
  ///
  /// In en, this message translates to:
  /// **'{lost} lost, {left} to go'**
  String trendsLost(String lost, String left);

  /// No description provided for @trendsLeft.
  ///
  /// In en, this message translates to:
  /// **'{left} to go'**
  String trendsLeft(String left);

  /// No description provided for @trendsWeightNone.
  ///
  /// In en, this message translates to:
  /// **'Log your weight to see it here.'**
  String get trendsWeightNone;

  /// No description provided for @trendsNoGoal.
  ///
  /// In en, this message translates to:
  /// **'Set a target weight under You to see how far you are.'**
  String get trendsNoGoal;

  /// No description provided for @trendsBest.
  ///
  /// In en, this message translates to:
  /// **'Best sets'**
  String get trendsBest;

  /// No description provided for @trendsBestAll.
  ///
  /// In en, this message translates to:
  /// **'All records'**
  String get trendsBestAll;

  /// No description provided for @trendsBestSet.
  ///
  /// In en, this message translates to:
  /// **'{weight} for {reps}'**
  String trendsBestSet(String weight, int reps);

  /// No description provided for @trendsBestReps.
  ///
  /// In en, this message translates to:
  /// **'{reps, plural, one{1 rep} other{{reps} reps}}'**
  String trendsBestReps(int reps);

  /// No description provided for @trendsFood.
  ///
  /// In en, this message translates to:
  /// **'Food and weight'**
  String get trendsFood;

  /// No description provided for @youGoal.
  ///
  /// In en, this message translates to:
  /// **'Daily goal'**
  String get youGoal;

  /// No description provided for @youWorkoutPlan.
  ///
  /// In en, this message translates to:
  /// **'Workout plan'**
  String get youWorkoutPlan;

  /// No description provided for @youDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, one{1 day} other{{days} days}}'**
  String youDays(int days);

  /// No description provided for @youNoPlan.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get youNoPlan;

  /// No description provided for @youPlanPdf.
  ///
  /// In en, this message translates to:
  /// **'Plan from PDF'**
  String get youPlanPdf;

  /// No description provided for @youAdded.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get youAdded;

  /// No description provided for @youSteps.
  ///
  /// In en, this message translates to:
  /// **'Count my steps'**
  String get youSteps;

  /// No description provided for @youSounds.
  ///
  /// In en, this message translates to:
  /// **'Tap sounds'**
  String get youSounds;

  /// No description provided for @youMusic.
  ///
  /// In en, this message translates to:
  /// **'Music while training'**
  String get youMusic;

  /// No description provided for @youUnits.
  ///
  /// In en, this message translates to:
  /// **'Units'**
  String get youUnits;

  /// No description provided for @youBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup and privacy'**
  String get youBackup;

  /// No description provided for @youAllSettings.
  ///
  /// In en, this message translates to:
  /// **'All settings'**
  String get youAllSettings;

  /// No description provided for @youAbout.
  ///
  /// In en, this message translates to:
  /// **'About you'**
  String get youAbout;

  /// No description provided for @pictureOpen.
  ///
  /// In en, this message translates to:
  /// **'Open your photo'**
  String get pictureOpen;

  /// No description provided for @pictureAdjust.
  ///
  /// In en, this message translates to:
  /// **'Move and zoom'**
  String get pictureAdjust;

  /// No description provided for @pictureAdjustHelp.
  ///
  /// In en, this message translates to:
  /// **'Drag the photo with one finger, zoom with two. Your whole photo is kept, so you can change this later.'**
  String get pictureAdjustHelp;

  /// No description provided for @pictureZoom.
  ///
  /// In en, this message translates to:
  /// **'Zoom'**
  String get pictureZoom;

  /// No description provided for @pictureTurn.
  ///
  /// In en, this message translates to:
  /// **'Turn'**
  String get pictureTurn;

  /// No description provided for @pictureRemoveAsk.
  ///
  /// In en, this message translates to:
  /// **'Remove your photo?'**
  String get pictureRemoveAsk;

  /// No description provided for @youWeightGoal.
  ///
  /// In en, this message translates to:
  /// **'{weight}, goal {goal}'**
  String youWeightGoal(String weight, String goal);

  /// No description provided for @addTitle.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addTitle;

  /// No description provided for @addClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get addClose;

  /// No description provided for @addSearch.
  ///
  /// In en, this message translates to:
  /// **'Search food'**
  String get addSearch;

  /// No description provided for @addMeal.
  ///
  /// In en, this message translates to:
  /// **'Meal'**
  String get addMeal;

  /// No description provided for @addScan.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get addScan;

  /// No description provided for @addRecent.
  ///
  /// In en, this message translates to:
  /// **'Eaten lately'**
  String get addRecent;

  /// No description provided for @addWater.
  ///
  /// In en, this message translates to:
  /// **'Add {amount}'**
  String addWater(String amount);

  /// No description provided for @addWaterUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo last'**
  String get addWaterUndo;

  /// No description provided for @addActivity.
  ///
  /// In en, this message translates to:
  /// **'Other activity'**
  String get addActivity;

  /// No description provided for @addActivityHelp.
  ///
  /// In en, this message translates to:
  /// **'Running, cycling, yoga and more'**
  String get addActivityHelp;

  /// No description provided for @cloudTitle.
  ///
  /// In en, this message translates to:
  /// **'Google backup'**
  String get cloudTitle;

  /// No description provided for @cloudOff.
  ///
  /// In en, this message translates to:
  /// **'Off. Sign in to keep your data safe'**
  String get cloudOff;

  /// No description provided for @cloudHero.
  ///
  /// In en, this message translates to:
  /// **'Keep your data safe'**
  String get cloudHero;

  /// No description provided for @cloudHeroText.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google and the app saves a backup to your own Google Drive, by itself.'**
  String get cloudHeroText;

  /// No description provided for @cloudPointRestore.
  ///
  /// In en, this message translates to:
  /// **'New phone or new install? Sign in and get your data back.'**
  String get cloudPointRestore;

  /// No description provided for @cloudPointFolder.
  ///
  /// In en, this message translates to:
  /// **'The app sees only the files it made, nothing else in your Drive.'**
  String get cloudPointFolder;

  /// No description provided for @cloudPointPhotos.
  ///
  /// In en, this message translates to:
  /// **'Progress photos are never uploaded.'**
  String get cloudPointPhotos;

  /// No description provided for @cloudSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google'**
  String get cloudSignIn;

  /// No description provided for @cloudOptional.
  ///
  /// In en, this message translates to:
  /// **'The whole app works without signing in.'**
  String get cloudOptional;

  /// No description provided for @cloudSaved.
  ///
  /// In en, this message translates to:
  /// **'Your data is saved'**
  String get cloudSaved;

  /// No description provided for @cloudSaving.
  ///
  /// In en, this message translates to:
  /// **'Working…'**
  String get cloudSaving;

  /// No description provided for @cloudNotYet.
  ///
  /// In en, this message translates to:
  /// **'Not saved yet'**
  String get cloudNotYet;

  /// No description provided for @cloudFailed.
  ///
  /// In en, this message translates to:
  /// **'The last backup did not work'**
  String get cloudFailed;

  /// No description provided for @cloudLast.
  ///
  /// In en, this message translates to:
  /// **'Last backup: {when}'**
  String cloudLast(String when);

  /// No description provided for @cloudToday.
  ///
  /// In en, this message translates to:
  /// **'Today, {time}'**
  String cloudToday(String time);

  /// No description provided for @cloudYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday, {time}'**
  String cloudYesterday(String time);

  /// No description provided for @cloudNow.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get cloudNow;

  /// No description provided for @cloudSignInAgain.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get cloudSignInAgain;

  /// No description provided for @cloudRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore a backup'**
  String get cloudRestore;

  /// No description provided for @cloudMealPictures.
  ///
  /// In en, this message translates to:
  /// **'Meal pictures too'**
  String get cloudMealPictures;

  /// No description provided for @cloudHelp.
  ///
  /// In en, this message translates to:
  /// **'Saved by itself when you leave the app. The last 7 days are kept in the folder “PhysiqueOS” in your Drive.'**
  String get cloudHelp;

  /// No description provided for @cloudHelpPictures.
  ///
  /// In en, this message translates to:
  /// **'With pictures the backup is much bigger, so it is saved once a day.'**
  String get cloudHelpPictures;

  /// No description provided for @cloudSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get cloudSignOut;

  /// No description provided for @cloudSignOutAsk.
  ///
  /// In en, this message translates to:
  /// **'New data will not be saved any more. The backups you have stay in your Drive.'**
  String get cloudSignOutAsk;

  /// No description provided for @cloudChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a backup'**
  String get cloudChoose;

  /// No description provided for @cloudFound.
  ///
  /// In en, this message translates to:
  /// **'We found your backup'**
  String get cloudFound;

  /// No description provided for @cloudFoundText.
  ///
  /// In en, this message translates to:
  /// **'Choose the one to restore, or close this to keep only what is on this phone.'**
  String get cloudFoundText;

  /// No description provided for @cloudFromHere.
  ///
  /// In en, this message translates to:
  /// **'From this phone'**
  String get cloudFromHere;

  /// No description provided for @cloudFromElsewhere.
  ///
  /// In en, this message translates to:
  /// **'From an earlier install, another phone or another profile'**
  String get cloudFromElsewhere;

  /// No description provided for @cloudNone.
  ///
  /// In en, this message translates to:
  /// **'There is no backup in this Google account yet.'**
  String get cloudNone;

  /// No description provided for @cloudRestoreAsk.
  ///
  /// In en, this message translates to:
  /// **'Restore this backup?'**
  String get cloudRestoreAsk;

  /// No description provided for @cloudRestoreAskText.
  ///
  /// In en, this message translates to:
  /// **'{when}\n\nIts entries are added to this phone. An entry that is in both is replaced by the one from the backup.'**
  String cloudRestoreAskText(String when);

  /// No description provided for @cloudRestoreButton.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get cloudRestoreButton;

  /// No description provided for @cloudRestored.
  ///
  /// In en, this message translates to:
  /// **'Your data is back.'**
  String get cloudRestored;

  /// No description provided for @cloudRestoredNoProfile.
  ///
  /// In en, this message translates to:
  /// **'Your data is back. Only a few questions about you are left.'**
  String get cloudRestoredNoProfile;

  /// No description provided for @cloudSavedNow.
  ///
  /// In en, this message translates to:
  /// **'Backup saved.'**
  String get cloudSavedNow;

  /// No description provided for @cloudSetupRestore.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get cloudSetupRestore;

  /// No description provided for @cloudSetupRestoreHelp.
  ///
  /// In en, this message translates to:
  /// **'Used the app before? Get your data back.'**
  String get cloudSetupRestoreHelp;

  /// No description provided for @cloudProblemCancelled.
  ///
  /// In en, this message translates to:
  /// **'Signing in with Google was not finished.'**
  String get cloudProblemCancelled;

  /// No description provided for @cloudProblemOffline.
  ///
  /// In en, this message translates to:
  /// **'Google could not be reached. Check your internet.'**
  String get cloudProblemOffline;

  /// No description provided for @cloudProblemNotSetUp.
  ///
  /// In en, this message translates to:
  /// **'Google does not know this app yet. Its Google setup is not finished.'**
  String get cloudProblemNotSetUp;

  /// No description provided for @cloudProblemSignIn.
  ///
  /// In en, this message translates to:
  /// **'Google wants you to sign in again.'**
  String get cloudProblemSignIn;

  /// No description provided for @cloudProblemFull.
  ///
  /// In en, this message translates to:
  /// **'Your Google Drive is full. Free some space there.'**
  String get cloudProblemFull;

  /// No description provided for @cloudProblemUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This backup cannot be read. Try another one, or update the app.'**
  String get cloudProblemUnreadable;

  /// No description provided for @cloudProblemSample.
  ///
  /// In en, this message translates to:
  /// **'This is sample data. It is not saved.'**
  String get cloudProblemSample;

  /// No description provided for @cloudProblemOther.
  ///
  /// In en, this message translates to:
  /// **'That did not work. Please try again.'**
  String get cloudProblemOther;

  /// No description provided for @youtube.
  ///
  /// In en, this message translates to:
  /// **'YouTube'**
  String get youtube;

  /// No description provided for @youtubeHelp.
  ///
  /// In en, this message translates to:
  /// **'Search, keep and play videos for the gym'**
  String get youtubeHelp;

  /// No description provided for @youtubeSearch.
  ///
  /// In en, this message translates to:
  /// **'Search YouTube or paste a link'**
  String get youtubeSearch;

  /// No description provided for @youtubePaste.
  ///
  /// In en, this message translates to:
  /// **'Add the copied link'**
  String get youtubePaste;

  /// No description provided for @youtubeEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet. Search above, or in YouTube tap Share and choose PhysiqueOS. The video plays while it is on the screen.'**
  String get youtubeEmpty;

  /// No description provided for @youtubeChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a video'**
  String get youtubeChoose;

  /// No description provided for @youtubeVideo.
  ///
  /// In en, this message translates to:
  /// **'YouTube video'**
  String get youtubeVideo;

  /// No description provided for @youtubeOpenOne.
  ///
  /// In en, this message translates to:
  /// **'Open a video to add it'**
  String get youtubeOpenOne;

  /// No description provided for @youtubeAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to my list'**
  String get youtubeAdd;

  /// No description provided for @youtubeRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from my list'**
  String get youtubeRemove;

  /// No description provided for @youtubeAdded.
  ///
  /// In en, this message translates to:
  /// **'Added: {title}'**
  String youtubeAdded(String title);

  /// No description provided for @youtubeNoLink.
  ///
  /// In en, this message translates to:
  /// **'That is not a link to a YouTube video or playlist.'**
  String get youtubeNoLink;

  /// No description provided for @youtubeNotFound.
  ///
  /// In en, this message translates to:
  /// **'YouTube cannot find this video, or it is private.'**
  String get youtubeNotFound;

  /// No description provided for @youtubeNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'The owner lets this one play on YouTube only.'**
  String get youtubeNotAllowed;

  /// No description provided for @youtubeOffline.
  ///
  /// In en, this message translates to:
  /// **'YouTube cannot be reached. Check your internet.'**
  String get youtubeOffline;

  /// No description provided for @youtubeFailed.
  ///
  /// In en, this message translates to:
  /// **'This video does not play here.'**
  String get youtubeFailed;

  /// No description provided for @youtubeOpen.
  ///
  /// In en, this message translates to:
  /// **'Open in YouTube'**
  String get youtubeOpen;

  /// No description provided for @musicYouTube.
  ///
  /// In en, this message translates to:
  /// **'YouTube Music'**
  String get musicYouTube;

  /// No description provided for @musicYouTubeIdle.
  ///
  /// In en, this message translates to:
  /// **'Nothing is playing. Open it and choose a song.'**
  String get musicYouTubeIdle;

  /// No description provided for @musicYouTubeMissing.
  ///
  /// In en, this message translates to:
  /// **'YouTube Music is not on this phone, or it is turned off. Install it to control your songs from the Gym.'**
  String get musicYouTubeMissing;

  /// No description provided for @musicYouTubeInstall.
  ///
  /// In en, this message translates to:
  /// **'Install YouTube Music'**
  String get musicYouTubeInstall;

  /// No description provided for @musicYouTubeOpen.
  ///
  /// In en, this message translates to:
  /// **'Open YouTube Music'**
  String get musicYouTubeOpen;

  /// No description provided for @musicYouTubeAccess.
  ///
  /// In en, this message translates to:
  /// **'To show the song here, turn on notification access for PhysiqueOS. It reads no notifications.'**
  String get musicYouTubeAccess;

  /// No description provided for @musicYouTubeRestricted.
  ///
  /// In en, this message translates to:
  /// **'Greyed out? In the phone\'s Settings open Apps, PhysiqueOS, the three dots, then Allow restricted settings.'**
  String get musicYouTubeRestricted;
}

class _PhysiqueStringsDelegate extends LocalizationsDelegate<PhysiqueStrings> {
  const _PhysiqueStringsDelegate();

  @override
  Future<PhysiqueStrings> load(Locale locale) {
    return SynchronousFuture<PhysiqueStrings>(lookupPhysiqueStrings(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_PhysiqueStringsDelegate old) => false;
}

PhysiqueStrings lookupPhysiqueStrings(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return PhysiqueStringsEn();
  }

  throw FlutterError(
    'PhysiqueStrings.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
