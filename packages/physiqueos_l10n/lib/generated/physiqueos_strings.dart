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

  /// No description provided for @splashHi.
  ///
  /// In en, this message translates to:
  /// **'Hi!'**
  String get splashHi;

  /// No description provided for @splashHiName.
  ///
  /// In en, this message translates to:
  /// **'Hi {name}!'**
  String splashHiName(String name);

  /// No description provided for @splashReady.
  ///
  /// In en, this message translates to:
  /// **'Ready to train?'**
  String get splashReady;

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

  /// No description provided for @backupCsvNote.
  ///
  /// In en, this message translates to:
  /// **'CSV also leaves out your targets, diet, templates, workouts, steps, water, fasting, weight log and own foods. Use JSON to back up or to move to another phone.'**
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

  /// No description provided for @gymTab.
  ///
  /// In en, this message translates to:
  /// **'Gym'**
  String get gymTab;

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
  /// **'Delete this workout? Its activity in your diary stays; you can remove it there.'**
  String get gymDeleteAsk;

  /// No description provided for @gymSaveRoutine.
  ///
  /// In en, this message translates to:
  /// **'Save as routine'**
  String get gymSaveRoutine;

  /// No description provided for @gymEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit sets'**
  String get gymEdit;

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
  /// **'This phone\'s step counter did not answer. Not every phone has one.'**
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
