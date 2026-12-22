// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/data/data_source/config_data_source.dart';
import 'package:opennutritracker/core/data/data_source/intake_data_source.dart';
import 'package:opennutritracker/core/data/data_source/recipe_data_source.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/data/repository/intake_repository.dart';
import 'package:opennutritracker/core/data/repository/recipe_repository.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_intake_usecase.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/diet/data/diet_repository.dart';
import 'package:opennutritracker/physiqueos/features/diet/data/off_dairy_data_source.dart';
import 'package:opennutritracker/physiqueos/features/diet/domain/diet_service.dart';
import 'package:opennutritracker/physiqueos/features/home/physiqueos_today_cards.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/data/meal_ideas_repository.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/domain/idea_foods.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/domain/meal_ideas.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/domain/meal_ideas_service.dart';
import 'package:opennutritracker/physiqueos/features/meal_ideas/presentation/meal_ideas_screen.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/log_intakes_usecase.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

import '../../../helpers/hive_test_setup.dart';
import '../../memory_store.dart';
import '../../physique_app.dart';
import '../meal_templates/log_intakes_usecase_test.dart'
    show logIntakes, templateItems;
import '../targets/goal_harness.dart';
import 'meal_ideas_test.dart' show bundledCatalog;

final _l10n = physiqueStringsFor(const Locale('en'));

/// Registers what the screen needs on top of [h].
MealIdeasRepository registerMealIdeas(GoalHarness h) {
  final repository = MealIdeasRepository(h.store);
  final diet = DietService(
    DietRepository(h.store),
    OffDairyDataSource(),
    () async => bundledCatalog.dairy,
  );
  final intakes = GetIntakeUsecase(
    IntakeRepository(IntakeDataSource(h.db)),
    RecipeRepository(RecipeDataSource(h.db)),
  );
  locator
    ..registerSingleton(repository)
    ..registerSingleton(diet)
    ..registerSingleton(intakes)
    ..registerSingleton<LogIntakesUsecase>(logIntakes(h))
    ..registerSingleton(
      MealIdeasService(
        GetConfigUsecase(ConfigRepository(ConfigDataSource(h.db))),
        intakes,
        h.getKcalGoal,
        h.getMacroGoal,
        repository,
        diet,
        () async => bundledCatalog,
        now: () => DateTime(2026, 10, 14, 13),
      ),
    );
  return repository;
}

void main() {
  late GoalHarness h;
  late MealIdeasRepository repository;

  setUpAll(registerHiveAdaptersOnce);

  Future<void> show(
    WidgetTester tester, {
    Eats? eats = Eats.vegetarian,
    Set<Pantry> pantry = const {},
    Future<void> Function()? arrange,
    Widget home = const MealIdeasScreen(),
    Locale locale = const Locale('en'),
    double textScale = 1,
    Size size = const Size(420, 2400),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      h = await GoalHarness.create(physiqueOS: true);
      await h.targets.recordCutOverDay(noLaterThan: DateTime(2026, 10));
      h.registerForScreens();
      repository = registerMealIdeas(h);
      await repository.save((eats: eats, pantry: pantry));
      await arrange?.call();
    });
    addTearDown(() => tester.runAsync(h.dispose));
    await tester.pumpWidget(
      physiqueApp(home, locale: locale, textScale: textScale),
    );
    await settleStorage(tester);
  }

  Future<MealIdeasToday> today(WidgetTester tester) async =>
      (await tester.runAsync(() => locator<MealIdeasService>().today()))!;

  Finder id(String identifier) => find.bySemanticsIdentifier(identifier);

  testWidgets('asks what the user eats before it suggests anything', (
    tester,
  ) async {
    await show(tester, eats: null);
    expect(find.text(_l10n.ideasEatsAsk), findsOneWidget);
    expect(id('idea-add-1'), findsNothing);
    await tester.tapId('ideas-eats-eggs');
    expect(id('idea-add-3'), findsOneWidget);
    expect((await tester.runAsync(repository.get))!.eats, Eats.eggs);
  });

  testWidgets('adds an idea to the meal of this time, once', (tester) async {
    await show(tester);
    final before = await today(tester);
    expect(before.suggested, IntakeTypeEntity.lunch);
    final idea = before.ideasFor(IntakeTypeEntity.lunch).first;

    // Twice, before the first has finished.
    final add = tester.widget<FilledButton>(
      find.descendant(
        of: id('idea-add-1'),
        matching: find.byType(FilledButton),
      ),
    );
    add.onPressed!();
    add.onPressed!();
    await settleStorage(tester);

    final after = await today(tester);
    expect(after.logged, {IntakeTypeEntity.lunch});
    expect(after.nutrition.eaten.kcal, closeTo(idea.nutrition.kcal, 1e-6));
    expect(
      after.nutrition.left.protein,
      closeTo(before.nutrition.left.protein - idea.nutrition.protein, 1e-6),
    );
    final intakes = await tester.runAsync(
      () => locator<GetIntakeUsecase>().getTodayLunchIntake(),
    );
    expect(
      intakes!.map((intake) => intake.meal.name).toSet(),
      idea.items.map((item) => item.meal.name).toSet(),
    );
    expect(intakes, hasLength(idea.items.length));
  });

  testWidgets('replaces an idea by one that is not shown', (tester) async {
    await show(tester);
    final ideas = (await today(tester)).ideasFor(IntakeTypeEntity.lunch);
    String card(int number) => tester
        .widgetList<Text>(
          find.descendant(
            of: find
                .ancestor(
                  of: id('idea-add-$number'),
                  matching: find.byType(Column),
                )
                .first,
            matching: find.byType(Text),
          ),
        )
        .map((text) => text.data)
        .join('|');
    final first = card(1), second = card(2), third = card(3);
    expect({first, second, third}, hasLength(3));
    final seen = {first, second, third};
    for (var i = 3; i < ideas.length; i++) {
      await tester.tapId('idea-replace-1');
      expect(seen.add(card(1)), isTrue);
      expect((card(2), card(3)), (second, third));
    }
    await tester.tapId('idea-replace-1');
    expect(card(1), first);
  });

  testWidgets('takes another meal, and what is at home', (tester) async {
    await show(tester);
    await tester.tapId('ideas-meal-breakfast');
    expect(find.text(_l10n.ideasAdd('Breakfast')), findsNWidgets(3));

    await tester.tapId('ideas-preferences');
    expect(id('ideas-pantry-chicken'), findsNothing);
    await tester.tapId('ideas-pantry-oats');
    expect((await tester.runAsync(repository.get))!.pantry, {Pantry.oats});
    expect(find.textContaining('Oats porridge'), findsWidgets);
    expect(find.text('Idli'), findsNothing);
    await tester.tapId('ideas-pantry-clear');
    expect((await tester.runAsync(repository.get))!.pantry, isEmpty);
  });

  testWidgets('changing to vegetarian drops foods no longer offered', (
    tester,
  ) async {
    await show(
      tester,
      eats: Eats.everything,
      pantry: {Pantry.chicken, Pantry.rice},
    );
    await tester.tapId('ideas-preferences');
    await tester.tapId('ideas-eats-vegetarian');
    final saved = (await tester.runAsync(repository.get))!;
    expect(saved.eats, Eats.vegetarian);
    expect(saved.pantry, {Pantry.rice});
  });

  testWidgets('says so when nothing fits', (tester) async {
    await show(tester, pantry: {Pantry.fruit});
    expect(find.text(_l10n.ideasNone), findsOneWidget);
  });

  testWidgets('avoids dairy when the user does', (tester) async {
    await show(
      tester,
      arrange: () => locator<DietService>().setPreferences(avoidDairy: true),
    );
    for (final meal in IntakeTypeEntity.values) {
      final ideas = (await today(tester)).ideasFor(meal);
      expect(ideas, isNotEmpty);
      for (final idea in ideas) {
        for (final item in idea.items) {
          expect(bundledCatalog.dairy[item.food.id], isFalse);
        }
      }
    }
  });

  testWidgets('suggests nothing once the calories are used up', (tester) async {
    await show(
      tester,
      arrange: () => logIntakes(h).logItems(
        [templateItems.first.copyWith(amount: 900)],
        day: GoalHarness.day,
        operationId: 'big',
      ),
    );
    expect(find.text(_l10n.ideasDone), findsOneWidget);
    expect(find.textContaining('over'), findsWidgets);
    expect(id('idea-add-1'), findsNothing);
  });

  testWidgets('the card on Today shows what is left, and opens the ideas', (
    tester,
  ) async {
    await show(
      tester,
      home: Scaffold(
        body: Builder(
          builder: (context) => ListView(
            children: physiqueOSTodayCards(context).where((card) {
              return card.runtimeType.toString() == 'MealIdeasCard';
            }).toList(),
          ),
        ),
      ),
    );
    final left = (await today(tester)).nutrition.left;
    expect(
      find.text(
        _l10n.ideasCard('${left.kcal.round()} kcal', '${left.protein.round()}'),
      ),
      findsOneWidget,
    );
    await tester.tapId('home-meal-ideas');
    expect(find.text(_l10n.ideasLeft), findsOneWidget);
  });

  testWidgets('each profile has its own answers', (tester) async {
    await show(tester);
    await tester.runAsync(() => h.switchTo('_b'));
    expect((await tester.runAsync(repository.get))!.eats, isNull);
  });

  test('a backup brings the answers back', () async {
    final from = MemoryHive(), to = MemoryHive();
    await MealIdeasRepository(
      from.store,
    ).save((eats: Eats.eggs, pantry: {Pantry.eggs, Pantry.rice}));
    final archive = Archive();
    (await MealIdeasRepository(
      from.store,
    ).backup.exportFiles()).forEach(archive.addFile);
    final restored = MealIdeasRepository(to.store);
    await (await restored.backup.prepareImport(archive))!();
    final saved = await restored.get();
    expect(saved.eats, Eats.eggs);
    expect(saved.pantry, {Pantry.eggs, Pantry.rice});
    expect(utf8.decode(archive.files.single.content), contains('eggs'));
  });

  for (final (name, locale, scale) in [
    ('twice the text size', const Locale('en'), 2.0),
    ('Arabic', const Locale('ar'), 1.0),
  ]) {
    testWidgets('fits a narrow phone with $name', (tester) async {
      await show(
        tester,
        locale: locale,
        textScale: scale,
        size: const Size(320, 12000),
      );
      expect(tester.takeException(), isNull);
      expect(id('idea-add-3'), findsOneWidget);
      await tester.tapId('ideas-preferences');
      expect(tester.takeException(), isNull);
    });
  }
}
