// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/data/data_source/intake_data_source.dart';
import 'package:opennutritracker/core/data/data_source/recipe_data_source.dart';
import 'package:opennutritracker/core/data/repository/intake_repository.dart';
import 'package:opennutritracker/core/data/repository/recipe_repository.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_intake_usecase.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/data/meal_template_repository.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/log_intakes_usecase.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/meal_template.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/presentation/meal_templates_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

import '../../../helpers/hive_test_setup.dart';
import '../../physique_app.dart';
import '../targets/goal_harness.dart';
import 'log_intakes_usecase_test.dart' show logIntakes, templateItems;

final _l10n = physiqueStringsFor(const Locale('en'));

void main() {
  final today = GoalHarness.day;
  late GoalHarness h;
  late MealTemplateRepository templates;

  setUpAll(registerHiveAdaptersOnce);

  Future<void> show(
    WidgetTester tester,
    Widget home, {
    Future<void> Function()? arrange,
    Locale locale = const Locale('en'),
    double textScale = 1,
    Size size = const Size(420, 1200),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      h = await GoalHarness.create(physiqueOS: true);
      await h.targets.recordCutOverDay(noLaterThan: DateTime(2026, 10));
      h.registerForScreens();
      templates = MealTemplateRepository(h.store);
      locator
        ..registerSingleton(templates)
        ..registerSingleton<LogIntakesUsecase>(logIntakes(h))
        ..registerSingleton(
          GetIntakeUsecase(
            IntakeRepository(IntakeDataSource(h.db)),
            RecipeRepository(RecipeDataSource(h.db)),
          ),
        );
      await arrange?.call();
    });
    addTearDown(() => tester.runAsync(h.dispose));
    await tester.pumpWidget(
      physiqueApp(home, locale: locale, textScale: textScale),
    );
    await settleStorage(tester);
  }

  Future<void> save({bool isDay = false}) => templates.save(
    MealTemplate(id: 't', name: 'Oats', isDay: isDay, items: templateItems),
  );

  testWidgets('a logged meal becomes a template', (tester) async {
    await show(
      tester,
      MealTemplatesScreen(day: today),
      arrange: () => logIntakes(
        h,
      ).logItems(templateItems, day: today, operationId: 'earlier'),
    );
    expect(find.text(_l10n.templatesEmpty), findsOneWidget);

    await tester.tapId('meal-template-new');
    await tester.tapId('new-template-lunch');
    await tester.enterId('new-template-name', ' Lunch box ');
    await tester.tapId('new-template-save');

    final [saved] = (await tester.runAsync(templates.getAll))!;
    expect((saved.name, saved.isDay), ('Lunch box', false));
    expect(saved.items.single.type, IntakeTypeEntity.lunch);
    expect(saved.items.single.amount, 200);
    expect(find.text('Lunch box'), findsOneWidget);
  });

  testWidgets('the whole day keeps each food in its meal', (tester) async {
    await show(
      tester,
      MealTemplatesScreen(day: today),
      arrange: () => logIntakes(
        h,
      ).logItems(templateItems, day: today, operationId: 'earlier'),
    );
    await tester.tapId('meal-template-new');
    await tester.enterId('new-template-name', 'Rest day');
    await tester.tapId('new-template-save');
    final [saved] = (await tester.runAsync(templates.getAll))!;
    expect(saved.isDay, isTrue);
    expect(saved.items.map((item) => item.type), [
      IntakeTypeEntity.breakfast,
      IntakeTypeEntity.lunch,
    ]);
  });

  testWidgets('a day without food cannot be saved', (tester) async {
    await show(tester, MealTemplatesScreen(day: today));
    await tester.tapId('meal-template-new');
    expect(find.text(_l10n.templatesNewEmpty), findsOneWidget);
    expect(find.bySemanticsIdentifier('new-template-save'), findsNothing);
  });

  testWidgets('a meal template is logged into the chosen meal', (tester) async {
    await show(tester, MealTemplatesScreen(day: today), arrange: save);
    await tester.tapId('meal-template-1');
    await tester.tapId('meal-template-as-dinner');
    await tester.tapId('meal-template-log');
    expect(h.db.intakeBox.values.map((i) => i.type.name), ['dinner', 'dinner']);
  });

  testWidgets('a day template keeps its meals', (tester) async {
    await show(
      tester,
      MealTemplatesScreen(day: today),
      arrange: () => save(isDay: true),
    );
    await tester.tapId('meal-template-1');
    expect(find.text(_l10n.templatesLogAs), findsNothing);
    await tester.tapId('meal-template-log');
    expect(h.db.intakeBox.values.map((i) => i.type.name), [
      'breakfast',
      'lunch',
    ]);
  });

  testWidgets('name, amounts and foods can be changed', (tester) async {
    await show(tester, MealTemplatesScreen(day: today), arrange: save);
    await tester.tapId('meal-template-1');

    await tester.tapId('meal-template-rename');
    await tester.enterId('physique-text-input', 'Porridge');
    await tester.tapId('physique-text-ok');

    await tester.tapId('meal-template-food-1');
    await tester.enterId('physique-text-input', '0');
    await tester.tapId('physique-text-ok');
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.enterId('physique-text-input', '80,5');
    await tester.tapId('physique-text-ok');

    await tester.tap(find.byTooltip(_l10n.templatesRemoveFood).last);
    await settleStorage(tester);

    final [saved] = (await tester.runAsync(templates.getAll))!;
    expect(saved.name, 'Porridge');
    expect(saved.items.map((item) => item.amount), [80.5]);

    // What was changed since then stays.
    await tester.tapId('meal-template-food-1');
    await tester.enterId('physique-text-input', '90');
    await tester.tapId('physique-text-ok');
    await tester.tap(find.text(_l10n.undo));
    await settleStorage(tester);
    final [again] = (await tester.runAsync(templates.getAll))!;
    expect(again.name, 'Porridge');
    expect(
      again.items.map((item) => item.meal.name),
      templateItems.map((item) => item.meal.name),
    );
    expect(again.items.first.amount, 90);
  });

  testWidgets('foods get another order', (tester) async {
    await show(tester, MealTemplatesScreen(day: today), arrange: save);
    await tester.tapId('meal-template-1');
    await tester.tapId('meal-template-order');
    final gesture = await tester.startGesture(
      tester.getCenter(find.byIcon(Icons.drag_handle_rounded).last),
    );
    await tester.pump(const Duration(milliseconds: 100));
    for (var step = 0; step < 10; step++) {
      await gesture.moveBy(const Offset(0, -12));
      await tester.pump(const Duration(milliseconds: 20));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    await tester.tapId('change-order-save');
    final [saved] = (await tester.runAsync(templates.getAll))!;
    expect(
      saved.items.map((item) => item.meal.name),
      templateItems.reversed.map((item) => item.meal.name),
    );
  });

  testWidgets('deleting asks first', (tester) async {
    await show(tester, MealTemplatesScreen(day: today), arrange: save);
    await tester.tapId('meal-template-1');
    await tester.tapId('meal-template-delete');
    await tester.tapId('physique-confirm-delete');
    expect(await tester.runAsync(templates.getAll), isEmpty);
    expect(find.text(_l10n.templatesEmpty), findsOneWidget);
  });

  for (final (name, locale, scale) in [
    ('twice the text size', const Locale('en'), 2.0),
    ('Arabic', const Locale('ar'), 1.0),
  ]) {
    testWidgets('fits a narrow phone with $name', (tester) async {
      await show(
        tester,
        MealTemplatesScreen(day: today),
        arrange: save,
        locale: locale,
        textScale: scale,
        size: const Size(320, 640),
      );
      await tester.tapId('meal-template-1');
      expect(tester.takeException(), isNull);
      expect(find.bySemanticsIdentifier('meal-template-log'), findsOneWidget);
    });
  }
}
