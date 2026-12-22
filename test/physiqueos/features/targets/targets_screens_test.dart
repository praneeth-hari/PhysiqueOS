// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/data/dbo/tracked_day_dbo.dart';
import 'package:opennutritracker/core/domain/entity/kcal_goal_breakdown_entity.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/utils/energy_unit_provider.dart';
import 'package:opennutritracker/features/settings/presentation/widgets/kcal_goal_info_screen.dart';
import 'package:opennutritracker/features/settings/presentation/widgets/settings_rows.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/features/home/physiqueos_today_cards.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/day_type_card.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/target_days_screen.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/targets_screen.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/targets_settings_tiles.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';
import 'package:provider/provider.dart';

import '../../../helpers/hive_test_setup.dart';
import '../../../helpers/test_l10n.dart';
import 'goal_harness.dart';

final _strings = physiqueStringsFor(const Locale('en'));

/// The Targets screens, Home's card (S3), the Settings rows (S4) and the goal
/// explanation (S5) over real storage and upstream's real blocs.
void main() {
  final today = GoalHarness.day; // a Wednesday
  late GoalHarness h;

  setUpAll(() {
    registerHiveAdaptersOnce();
    // Settings loads the version when it reloads after a save.
    PackageInfo.setMockInitialValues(
      appName: 'PhysiqueOS',
      packageName: 'com.praneethhari.physiqueos',
      version: '2.7.0',
      buildNumber: '69',
      buildSignature: '',
    );
  });

  // Hive finishes outside the test's fake time.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(pumpEventQueue);
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> show(
    WidgetTester tester,
    Widget child, {
    Future<void> Function()? arrange,
    Locale locale = const Locale('en'),
    bool usesKilojoules = false,
    Size size = const Size(420, 3200),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      h = await GoalHarness.create(physiqueOS: true);
      await h.targets.recordCutOverDay(noLaterThan: DateTime(2026, 10));
      h.registerForScreens();
      await arrange?.call();
    });
    addTearDown(() => tester.runAsync(h.dispose));
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => EnergyUnitProvider(usesKilojoules: usesKilojoules),
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: S.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute<void>(builder: (_) => child)),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await settle(tester);
  }

  Finder byId(String id) => find.bySemanticsIdentifier(id);

  Future<void> tap(WidgetTester tester, String id) async {
    await tester.tap(
      find
          .descendant(
            of: byId(id),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is ChoiceChip ||
                  w is Switch ||
                  w is ButtonStyleButton ||
                  w is DropdownButton<TargetDayType>,
            ),
          )
          .first,
    );
    await settle(tester);
  }

  Finder field(String id) =>
      find.descendant(of: byId(id), matching: find.byType(TextFormField));

  Future<void> type(WidgetTester tester, String id, String text) async {
    await tester.enterText(field(id), text);
    await tester.pump();
  }

  Future<TargetProfile?> saved(WidgetTester tester) async =>
      tester.runAsync<TargetProfile?>(() => h.targets.getProfile());

  TrackedDayDBO upstreamRow(DateTime day) => TrackedDayDBO(
    day: day,
    calorieGoal: 1900,
    caloriesTracked: 0,
    carbsGoal: 190,
    carbsTracked: 0,
    fatGoal: 60,
    fatTracked: 0,
    proteinGoal: 120,
    proteinTracked: 0,
  );

  final isClosed = find.text('open');

  TargetProfile fixed(double kcal, {DayTargets? training}) => TargetProfile(
    standard: DayTargets(
      kcal: FixedKcal(kcal),
      macros: const GramMacros(carbs: 250, fat: 60, protein: 160),
    ),
    training: training,
  );

  group('Targets screen', () {
    testWidgets('starts from the calculated goal, and leaving an untouched '
        'screen asks nothing', (tester) async {
      await show(tester, const TargetsScreen());

      expect(find.text(_strings.targetsCaloriesCalculatedHelp), findsOneWidget);
      expect(
        find.text(_strings.targetsMacrosPercentHelp(60, 25, 15)),
        findsOne,
      );
      await tester.pageBack();
      await settle(tester);
      expect(isClosed, findsOneWidget);
      expect(await saved(tester), isNull);
    });

    testWidgets('saves fixed calories and grams, and brings today up to '
        'date', (tester) async {
      await show(
        tester,
        const TargetsScreen(),
        arrange: () => h.logActivity(100),
      );

      await tap(tester, 'targets-standard-calories-fixed');
      await type(tester, 'targets-standard-calories', '2200');
      await tap(tester, 'targets-standard-macros-grams');
      await type(tester, 'targets-standard-carbs', '250');
      await type(tester, 'targets-standard-fat', '62,5');
      await type(tester, 'targets-standard-protein', '160');
      await tap(tester, 'targets-save');

      expect(isClosed, findsOneWidget);
      final profile = (await saved(tester))!;
      expect(
        profile.standard,
        const DayTargets(
          kcal: FixedKcal(2200),
          macros: GramMacros(carbs: 250, fat: 62.5, protein: 160),
        ),
      );
      expectGoals(
        h.stored(today),
        plus((kcal: 2200, carbs: 250, fat: 62.5, protein: 160), bonusOf100Kcal),
      );
    });

    testWidgets('saves body-weight macros, a rest day and the week', (
      tester,
    ) async {
      await show(tester, const TargetsScreen());

      await tap(tester, 'targets-standard-calories-fixed');
      await type(tester, 'targets-standard-calories', '2400');
      expect(byId('targets-weekday-3'), findsNothing);
      await tap(tester, 'targets-rest-enabled');
      await tap(tester, 'targets-rest-macros-body-weight');
      await type(tester, 'targets-rest-protein-per-kg', '2');
      await tap(tester, 'targets-rest-fat-percent');
      await type(tester, 'targets-rest-fat-share', '30');
      await tap(tester, 'targets-weekday-3');
      await tester.tap(find.text(_strings.targetsRest).last);
      await settle(tester);
      await tap(tester, 'targets-save');

      final profile = (await saved(tester))!;
      expect(profile.training, isNull);
      expect(
        profile.rest,
        const DayTargets(
          kcal: FixedKcal(2400), // taken over from the standard day
          macros: BodyWeightMacros(proteinPerKg: 2, fat: FatPercent(0.3)),
        ),
      );
      expect(profile.schedule, {DateTime.wednesday: TargetDayType.rest});
      expect(h.stored(today).protein, 160);
    });

    testWidgets('a value out of range is not saved', (tester) async {
      await show(tester, const TargetsScreen());

      await tap(tester, 'targets-standard-calories-fixed');
      for (final value in ['', '499', '15001', '.']) {
        await type(tester, 'targets-standard-calories', value);
        await tap(tester, 'targets-save');
        expect(
          find.text(_strings.targetsRangeError('500', '15000')),
          findsOneWidget,
          reason: value,
        );
        expect(await saved(tester), isNull);
      }
      await type(tester, 'targets-standard-calories', '500');
      await tap(tester, 'targets-save');
      expect(isClosed, findsOneWidget);
    });

    testWidgets('warns about low calories and macros that do not fit', (
      tester,
    ) async {
      await show(tester, const TargetsScreen());
      const low = 'targets-standard-warning-low';
      const differ = 'targets-standard-warning-differ';
      const exceed = 'targets-standard-warning-exceed';

      await tap(tester, 'targets-standard-calories-fixed');
      await type(tester, 'targets-standard-calories', '1500');
      expect(byId(low), findsNothing);
      await type(tester, 'targets-standard-calories', '1499');
      expect(byId(low), findsOneWidget);

      // 4 x 250 + 9 x 60 + 4 x 160 = 2180 kcal.
      await tap(tester, 'targets-standard-macros-grams');
      await type(tester, 'targets-standard-carbs', '250');
      await type(tester, 'targets-standard-fat', '60');
      await type(tester, 'targets-standard-protein', '160');
      await type(tester, 'targets-standard-calories', '2200');
      expect(byId(differ), findsNothing);
      await type(tester, 'targets-standard-calories', '2000');
      expect(byId(differ), findsOneWidget);

      await tap(tester, 'targets-standard-macros-body-weight');
      expect(byId(differ), findsNothing);
      expect(byId(exceed), findsNothing);
      await type(tester, 'targets-standard-protein-per-kg', '6');
      await type(tester, 'targets-standard-fat-per-kg', '2');
      expect(byId(exceed), findsOneWidget);
    });

    testWidgets('in kJ, a saved target left alone keeps its kcal', (
      tester,
    ) async {
      await show(
        tester,
        const TargetsScreen(),
        usesKilojoules: true,
        arrange: () => h.targets.saveProfile(fixed(2222)),
      );

      expect(
        find.descendant(
          of: byId('targets-standard-calories'),
          matching: find.text('9297'),
        ),
        findsOneWidget,
      );
      await type(tester, 'targets-standard-carbs', '260');
      await tap(tester, 'targets-save');
      expect((await saved(tester))!.standard.kcal, const FixedKcal(2222));
    });

    testWidgets('in kJ, a typed target is stored in kcal', (tester) async {
      await show(tester, const TargetsScreen(), usesKilojoules: true);
      await tap(tester, 'targets-standard-calories-fixed');
      await type(tester, 'targets-standard-calories', '8368');
      await tap(tester, 'targets-save');
      expect(
        ((await saved(tester))!.standard.kcal as FixedKcal).kcal,
        closeTo(2000, 1e-9),
      );
    });

    testWidgets('leaving with changes asks first', (tester) async {
      await show(
        tester,
        const TargetsScreen(),
        arrange: () => h.targets.saveProfile(fixed(2200)),
      );
      await type(tester, 'targets-standard-calories', '2300');

      await tester.pageBack();
      await settle(tester);
      expect(find.text(l10nEn.discardChangesTitle), findsOneWidget);
      await tester.tap(find.text(l10nEn.dialogCancelLabel));
      await settle(tester);
      expect(isClosed, findsNothing);

      await tester.pageBack();
      await settle(tester);
      await tester.tap(find.text(l10nEn.discardChangesConfirmLabel));
      await settle(tester);
      expect(isClosed, findsOneWidget);
      expect((await saved(tester))!.standard.kcal, const FixedKcal(2200));
    });

    testWidgets('switching a day type off and on keeps its values, and '
        'saving it off drops them', (tester) async {
      await show(
        tester,
        const TargetsScreen(),
        arrange: () => h.targets.saveProfile(
          TargetProfile(
            standard: fixed(2200).standard,
            training: fixed(2600).standard,
            schedule: const {DateTime.monday: TargetDayType.training},
          ),
        ),
      );

      await tap(tester, 'targets-training-enabled');
      expect(field('targets-training-calories'), findsNothing);
      await tap(tester, 'targets-training-enabled');
      expect(
        find.descendant(
          of: byId('targets-training-calories'),
          matching: find.text('2600'),
        ),
        findsOneWidget,
      );

      await tap(tester, 'targets-training-enabled');
      await tap(tester, 'targets-save');
      final profile = (await saved(tester))!;
      expect(profile.training, isNull);
      expect(profile.schedule, isEmpty);
    });

    testWidgets('Reset gives today back to the calculated goal', (
      tester,
    ) async {
      await show(
        tester,
        const TargetsScreen(),
        arrange: () async {
          await h.targets.saveProfile(fixed(2200));
          await h.logActivity(100);
        },
      );
      expect(h.stored(today).kcal, 2300);

      await tap(tester, 'targets-reset');
      await tap(tester, 'targets-save');

      expect((await saved(tester))!.followsUpstream, isTrue);
      final shown = (await tester.runAsync(h.shownOnHome))!;
      expectGoals(h.stored(today), shown);
      expect(shown.kcal, isNot(closeTo(2300, 1)));
    });

    testWidgets('a failed save says so and keeps the screen', (tester) async {
      await show(tester, const TargetsScreen());
      await tap(tester, 'targets-standard-calories-fixed');
      // The repository's boxes are open already, so close the way in.
      await tester.runAsync(() async {
        h.storageBroken = true;
        await h.db.switchProfile('', '');
      });
      await tap(tester, 'targets-save');

      expect(find.text(_strings.targetsSaveError), findsOneWidget);
      expect(isClosed, findsNothing);
    });

    testWidgets('a failed load can be retried', (tester) async {
      await show(
        tester,
        const TargetsScreen(),
        arrange: () async {
          h.storageBroken = true;
          await h.db.switchProfile('', '');
        },
      );
      expect(find.text(_strings.targetsLoadError), findsOneWidget);

      h.storageBroken = false;
      await tap(tester, 'targets-retry');
      expect(find.text(_strings.targetsIntro), findsOneWidget);
    });

    for (final (name, locale, scale) in [
      ('a narrow phone', const Locale('en'), 1.0),
      ('twice the text size', const Locale('en'), 2.0),
      ('German', const Locale('de'), 1.3),
      ('Arabic', const Locale('ar'), 1.3),
    ]) {
      testWidgets('fits on $name', (tester) async {
        final semantics = tester.ensureSemantics();
        await show(
          tester,
          const TargetsScreen(),
          locale: locale,
          textScale: scale,
          size: const Size(320, 6000),
          arrange: () => h.targets.saveProfile(
            fixed(
              1400,
              training: const DayTargets(
                kcal: CalculatedKcal(),
                macros: BodyWeightMacros(proteinPerKg: 2, fat: FatPercent(0.3)),
              ),
            ),
          ),
        );
        // An overflow fails the test by itself.
        expect(byId('targets-training-fat-share'), findsOneWidget);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        semantics.dispose();
      });
    }
  });

  group('Settings rows (S4)', () {
    var opened = 0;
    Widget goalRows() => Scaffold(
      body: StatefulBuilder(
        builder: (context, setState) => ListView(
          children: physiqueOSGoalTiles(AppPalette.light, [
            for (final id in [
              'settings-kcal-goal-info',
              'settings-kcal-adjustment',
              'settings-macro-split',
            ])
              SettingsTile(
                identifier: id,
                palette: AppPalette.light,
                icon: Icons.abc,
                title: id,
                onTap: () => opened++,
              ),
          ]),
        ),
      ),
    );

    setUp(() => opened = 0);

    testWidgets("without targets: Targets first, upstream's rows as they "
        'were', (tester) async {
      await show(tester, goalRows());

      expect(find.text(_strings.targetsTileCalculated), findsOneWidget);
      expect(find.text(_strings.targetsTileUsed), findsNothing);
      await tester.tap(find.text('settings-kcal-adjustment'));
      await tester.tap(find.text('settings-macro-split'));
      expect(opened, 2);
      await tester.tap(find.text(_strings.targetsTitle));
      await settle(tester);
      expect(find.byType(TargetsScreen), findsOneWidget);
    });

    testWidgets('a row no day uses opens Targets instead', (tester) async {
      await show(
        tester,
        goalRows(),
        arrange: () => h.targets.saveProfile(
          fixed(
            2200,
            training: const DayTargets(
              kcal: FixedKcal(2600),
              macros: PercentMacros(),
            ),
          ),
        ),
      );

      expect(find.text(_strings.targetsTileCustom), findsOneWidget);
      // Training days still use the macro split.
      expect(find.text(_strings.targetsTileUsed), findsOneWidget);
      await tester.tap(find.text('settings-macro-split'));
      expect(opened, 1);
      await tester.tap(find.text('settings-kcal-adjustment'));
      await settle(tester);
      expect(opened, 1);
      expect(find.byType(TargetsScreen), findsOneWidget);
    });
  });

  group('How your goal is calculated (S5)', () {
    testWidgets("without targets, upstream's explanation", (tester) async {
      await show(tester, const KcalGoalInfoScreen());
      expect(find.text(l10nEn.kcalGoalInfoTdeeSection), findsOneWidget);
      expect(find.text(_strings.targetsGoalIntro), findsNothing);
    });

    testWidgets('adds up to what Home shows', (tester) async {
      await show(
        tester,
        const KcalGoalInfoScreen(),
        arrange: () async {
          await h.targets.saveProfile(fixed(2200));
          await h.logActivity(100);
        },
      );

      final home = (await tester.runAsync(h.shownOnHome))!;
      expect(home.kcal, 2300);
      expect(find.text('2300 kcal'), findsOneWidget);
      expect(find.text('+100 kcal'), findsOneWidget);
      expect(find.text('250 g + 15 g = 265 g'), findsOneWidget);
      expect(home.carbs, 265);
      expect(find.text('60 g + 3 g = 63 g'), findsOneWidget);
      expect(home.fat.round(), 63);
      expect(find.text('160 g + 4 g = 164 g'), findsOneWidget);
      expect(home.protein.round(), 164);
      expect(find.text(l10nEn.kcalGoalInfoTdeeSection), findsNothing);
    });

    testWidgets('with calculated calories, shows where they come from', (
      tester,
    ) async {
      await show(
        tester,
        const KcalGoalInfoScreen(),
        arrange: () => h.targets.saveProfile(
          const TargetProfile(
            standard: DayTargets(
              kcal: CalculatedKcal(),
              macros: BodyWeightMacros(proteinPerKg: 2, fat: FatPerKg(1)),
            ),
          ),
        ),
      );
      expect(find.text(_strings.targetsGoalTdee), findsOneWidget);
      expect(find.text(_strings.targetsGoalFixed), findsNothing);
      expect(
        find.text(_strings.targetsGoalMacroBodyWeightHelp('80.0')),
        findsOneWidget,
      );
    });

    testWidgets('a day started without the targets says it keeps its goal, '
        'until they are saved again', (tester) async {
      await show(
        tester,
        const KcalGoalInfoScreen(),
        arrange: () async {
          await h.db.trackedDayBox.put('2026-10-14', upstreamRow(today));
          await h.targets.saveProfile(fixed(2200));
        },
      );
      expect(find.text(_strings.targetsGoalKeptIntro), findsOneWidget);
      expect(find.text('1900 kcal'), findsOneWidget);

      await tap(tester, 'goal-info-open-targets');
      await tap(tester, 'targets-save');

      expect(find.text(_strings.targetsGoalKeptIntro), findsNothing);
      expect(find.text(_strings.targetsGoalIntro), findsOneWidget);
      expect(h.stored(today).kcal, 2200);
    });

    testWidgets("onboarding explains upstream's goal, whatever is saved", (
      tester,
    ) async {
      await show(
        tester,
        KcalGoalInfoScreen(
          breakdown: KcalGoalBreakdownEntity.compute(
            user: GoalHarness.user,
            userKcalAdjustment: 0,
            totalKcalActivities: 0,
          ),
        ),
        arrange: () => h.targets.saveProfile(fixed(2200)),
      );
      expect(find.text(l10nEn.kcalGoalInfoTdeeSection), findsOneWidget);
    });

    testWidgets('without readable storage, falls back to upstream', (
      tester,
    ) async {
      await show(
        tester,
        const KcalGoalInfoScreen(),
        arrange: () async => h.storageBroken = true,
      );
      expect(find.text(l10nEn.kcalGoalInfoTdeeSection), findsOneWidget);
    });
  });

  group("Home's day type card (S3)", () {
    Widget home() => Scaffold(
      body: Builder(
        builder: (context) => ListView(children: physiqueOSTodayCards(context)),
      ),
    );
    final training = fixed(2600).standard;

    bool selected(WidgetTester tester, String id) => tester
        .widget<ChoiceChip>(
          find.descendant(of: byId(id), matching: find.byType(ChoiceChip)),
        )
        .selected;

    testWidgets('is not there without targets', (tester) async {
      await show(tester, home());
      final card = find.byType(DayTypeCard, skipOffstage: false);
      expect(tester.getSize(card).height, 0);
    });

    testWidgets('is not there with the same targets every day', (tester) async {
      await show(
        tester,
        home(),
        arrange: () => h.targets.saveProfile(fixed(2200)),
      );
      expect(find.text(_strings.targetsTodayTitle), findsNothing);
    });

    testWidgets('shows the type and changes it', (tester) async {
      await show(
        tester,
        home(),
        arrange: () async {
          await h.targets.saveProfile(fixed(2200, training: training));
          await h.logActivity(100);
        },
      );
      expect(selected(tester, 'home-day-type-standard'), isTrue);
      expect(byId('home-day-type-rest'), findsNothing);

      await tap(tester, 'home-day-type-training');

      expect(selected(tester, 'home-day-type-training'), isTrue);
      expect(selected(tester, 'home-day-type-standard'), isFalse);
      expect(h.stored(today).kcal, 2700);
    });

    testWidgets('offers the targets on a day that does not use them', (
      tester,
    ) async {
      await show(
        tester,
        home(),
        arrange: () async {
          await h.db.trackedDayBox.put('2026-10-14', upstreamRow(today));
          await h.targets.saveProfile(fixed(2200));
        },
      );
      expect(find.text(_strings.targetsTodayKept), findsOneWidget);
      expect(h.stored(today).kcal, 1900);

      await tap(tester, 'home-day-type-apply');

      expect(h.stored(today).kcal, 2200);
      expect(find.text(_strings.targetsTodayKept), findsNothing);
    });

    testWidgets('says so when the day could not be changed', (tester) async {
      await show(
        tester,
        home(),
        arrange: () => h.targets.saveProfile(fixed(2200, training: training)),
      );
      await tester.runAsync(() async {
        h.storageBroken = true;
        await h.db.switchProfile('', '');
      });
      await tap(tester, 'home-day-type-training');
      expect(find.text(_strings.targetsDayError), findsOneWidget);
    });

    testWidgets('fits a narrow phone with twice the text size', (tester) async {
      final semantics = tester.ensureSemantics();
      await show(
        tester,
        home(),
        size: const Size(320, 700),
        textScale: 2,
        arrange: () async {
          await h.db.trackedDayBox.put('2026-10-14', upstreamRow(today));
          await h.targets.saveProfile(fixed(2200, training: training));
        },
      );
      expect(byId('home-day-type-training'), findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  });

  group('Change a day', () {
    Future<void> tapTile(WidgetTester tester, String id) async {
      await tester.tap(
        find.descendant(of: byId(id), matching: find.byType(ListTile)),
      );
      await settle(tester);
    }

    testWidgets('puts a type on a past day, and only on that', (tester) async {
      await show(
        tester,
        const TargetsScreen(),
        arrange: () async {
          await h.db.trackedDayBox.put(
            '2026-10-13',
            upstreamRow(GoalHarness.yesterday),
          );
          await h.targets.saveProfile(
            fixed(2200, training: fixed(2600).standard),
          );
          await h.logMeal(today);
        },
      );
      await tap(tester, 'targets-change-day');
      expect(
        find.text('${_strings.targetsDaysKept} · 1900 kcal'),
        findsOneWidget,
      );
      expect(
        find.text('${_strings.targetsStandardDay} · 2200 kcal'),
        findsOneWidget,
      );

      await tapTile(tester, 'target-day-2026-10-13');
      expect(find.text('2600 kcal before activity'), findsOneWidget);
      await tapTile(tester, 'target-day-apply-training');

      expect(
        find.text('${_strings.targetsTrainingDay} · 2600 kcal'),
        findsOneWidget,
      );
      expect(h.stored(GoalHarness.yesterday).kcal, 2600);
      expect(h.stored(today).kcal, 2200);
    });

    testWidgets('dismissing the sheet changes nothing', (tester) async {
      await show(
        tester,
        const TargetDaysScreen(),
        arrange: () async {
          await h.db.trackedDayBox.put('2026-10-14', upstreamRow(today));
          await h.targets.saveProfile(fixed(2200));
        },
      );
      await tapTile(tester, 'target-day-2026-10-14');
      await tester.tapAt(const Offset(10, 10));
      await settle(tester);
      expect(h.stored(today).kcal, 1900);
    });

    testWidgets('is not offered without saved targets', (tester) async {
      await show(tester, const TargetsScreen());
      await tap(tester, 'targets-standard-calories-fixed');
      expect(byId('targets-change-day'), findsNothing);
    });

    testWidgets('waits for unsaved changes', (tester) async {
      await show(
        tester,
        const TargetsScreen(),
        arrange: () => h.targets.saveProfile(fixed(2200)),
      );
      await type(tester, 'targets-standard-calories', '2300');
      expect(find.text(_strings.targetsDaysSaveFirst), findsOneWidget);
      await tap(tester, 'targets-change-day');
      expect(find.byType(TargetDaysScreen), findsNothing);
    });

    testWidgets('a failed load can be retried', (tester) async {
      await show(
        tester,
        const TargetDaysScreen(),
        arrange: () async {
          await h.targets.saveProfile(fixed(2200));
          h.storageBroken = true;
          await h.db.switchProfile('', '');
        },
      );
      expect(find.text(_strings.targetsLoadError), findsOneWidget);
      h.storageBroken = false;
      await tap(tester, 'target-days-retry');
      expect(find.text(_strings.targetsDaysToday), findsOneWidget);
    });

    testWidgets('fits a narrow phone with twice the text size', (tester) async {
      await show(
        tester,
        const TargetDaysScreen(),
        size: const Size(320, 600),
        textScale: 2,
        arrange: () =>
            h.targets.saveProfile(fixed(2200, training: fixed(2600).standard)),
      );
      await tapTile(tester, 'target-day-2026-10-14');
      expect(byId('target-day-apply-training'), findsOneWidget);
    });
  });

  test("the rows S4 looks for are still in upstream's Settings", () {
    final source = File(
      'lib/features/settings/settings_screen.dart',
    ).readAsStringSync();
    for (final id in ['settings-kcal-adjustment', 'settings-macro-split']) {
      expect(source, contains("identifier: '$id'"));
    }
  });

  test('strings fall back to English for a language without them', () {
    expect(
      physiqueStringsFor(const Locale('de')).targetsTitle,
      _strings.targetsTitle,
    );
  });
}
