// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/data/data_source/intake_data_source.dart';
import 'package:opennutritracker/core/data/data_source/recipe_data_source.dart';
import 'package:opennutritracker/core/data/data_source/tracked_day_data_source.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/data/repository/intake_repository.dart';
import 'package:opennutritracker/core/data/repository/recipe_repository.dart';
import 'package:opennutritracker/core/data/repository/tracked_day_repository.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/usecase/add_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_tracked_day_usecase.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/core/utils/tracked_day_reconciler.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_nutriments_entity.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/data/meal_template_repository.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/log_intakes_usecase.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/meal_template.dart';

import '../../../helpers/hive_test_setup.dart';
import '../../fake_path_provider.dart';
import '../targets/goal_harness.dart';

/// Fails from the call numbered [failAt] on.
class _AddIntake extends AddIntakeUsecase {
  final int? failAt;
  int calls = 0;

  _AddIntake(super.repository, this.failAt);

  @override
  Future<void> addIntake(IntakeEntity intakeEntity) {
    if (++calls == failAt) throw StateError('disk full');
    return super.addIntake(intakeEntity);
  }
}

LogIntakesUsecase logIntakes(GoalHarness h, {int? failAt}) {
  final intakes = IntakeRepository(IntakeDataSource(h.db));
  return LogIntakesUsecase(
    _AddIntake(intakes, failAt),
    DeleteIntakeUsecase(intakes),
    GetIntakeUsecase(intakes, RecipeRepository(RecipeDataSource(h.db))),
    h.addTrackedDay,
    GetTrackedDayUsecase(TrackedDayRepository(TrackedDayDataSource(h.db))),
    h.getKcalGoal,
    h.getMacroGoal,
    GetConfigUsecase(ConfigRepository(h.configDataSource)),
  );
}

final oats = MealEntity(
  code: 'oats',
  name: 'Oats',
  url: null,
  mealQuantity: null,
  mealUnit: 'g',
  servingQuantity: null,
  servingUnit: null,
  servingSize: null,
  nutriments: const MealNutrimentsEntity(
    energyKcal100: 380,
    carbohydrates100: 60,
    fat100: 7,
    proteins100: 13,
    sugars100: null,
    saturatedFat100: null,
    fiber100: null,
  ),
  source: MealSourceEntity.custom,
);

const items = [
  (IntakeTypeEntity.breakfast, 150.0),
  (IntakeTypeEntity.lunch, 200.0),
];

final templateItems = [
  for (final (type, amount) in items)
    TemplateItem(meal: oats, amount: amount, unit: 'g', type: type),
];

void main() {
  final today = GoalHarness.day;
  late GoalHarness h;

  setUpAll(registerHiveAdaptersOnce);
  setUp(() async {
    h = await GoalHarness.create(physiqueOS: true);
    await h.targets.recordCutOverDay(noLaterThan: DateTime(2026, 10));
  });
  tearDown(() => h.dispose());

  double tracked() => h.db.trackedDayBox.values.single.caloriesTracked;
  double kcalOf(double amount) => amount * oats.nutriments.energyPerUnit!;

  test('logs every food in its meal, and the day agrees', () async {
    expect(kcalOf(1), greaterThan(0));
    expect(
      await logIntakes(h).logItems(templateItems, day: today, operationId: 'a'),
      isTrue,
    );
    expect(h.db.intakeBox.values.map((i) => (i.type.name, i.amount)), [
      ('breakfast', 150.0),
      ('lunch', 200.0),
    ]);
    expect(tracked(), closeTo(kcalOf(350), 1e-6));
    expect(await reconcileTrackedDays(h.db, offsetMinutes: 0), 0);
  });

  test('adds to what the day already has', () async {
    final log = logIntakes(h);
    await log.logItems(templateItems, day: today, operationId: 'a');
    await log.logItems(templateItems, day: today, operationId: 'b');
    expect(h.db.intakeBox, hasLength(4));
    expect(tracked(), closeTo(kcalOf(700), 1e-6));
  });

  test('the same operation twice, or at once, logs once', () async {
    final log = logIntakes(h);
    await Future.wait([
      log.logItems(templateItems, day: today, operationId: 'a'),
      log.logItems(templateItems, day: today, operationId: 'a'),
    ]);
    await log.logItems(templateItems, day: today, operationId: 'a');
    expect(h.db.intakeBox, hasLength(2));
    expect(tracked(), closeTo(kcalOf(350), 1e-6));
  });

  test('a repeat after a crash adds only what is missing', () async {
    final log = logIntakes(h);
    await log.logItems(
      templateItems.take(1).toList(),
      day: today,
      operationId: 'a',
    );
    await log.logItems(templateItems, day: today, operationId: 'a');
    expect(h.db.intakeBox, hasLength(2));
    expect(tracked(), closeTo(kcalOf(350), 1e-6));
  });

  test('a failure half way takes everything back out', () async {
    await logIntakes(
      h,
    ).logItems(templateItems, day: today, operationId: 'before');
    await expectLater(
      logIntakes(
        h,
        failAt: 2,
      ).logItems(templateItems, day: today, operationId: 'a'),
      throwsStateError,
    );
    expect(h.db.intakeBox, hasLength(2));
    expect(tracked(), closeTo(kcalOf(350), 1e-6));
    expect(await reconcileTrackedDays(h.db, offsetMinutes: 0), 0);
  });

  test('an entry is replaced, or stays when that fails', () async {
    final [breakfast, lunch] = templateItems;
    await logIntakes(h).logItems([breakfast], day: today, operationId: 'a');
    IntakeEntity logged() =>
        IntakeEntity.fromIntakeDBO(h.db.intakeBox.values.single);
    final before = logged();
    await expectLater(
      logIntakes(
        h,
        failAt: 1,
      ).logItems([lunch], day: today, operationId: 'b', replacing: before),
      throwsStateError,
    );
    expect(logged().id, before.id);
    expect(tracked(), closeTo(kcalOf(150), 1e-6));

    await logIntakes(
      h,
    ).logItems([lunch], day: today, operationId: 'b', replacing: before);
    expect(logged().amount, 200);
    expect(tracked(), closeTo(kcalOf(200), 1e-6));
    expect(await reconcileTrackedDays(h.db, offsetMinutes: 0), 0);
  });

  test('nothing is written into another profile', () async {
    final stamp = ProfileStamp.now();
    await h.switchTo('_b');
    expect(
      await logIntakes(
        h,
      ).logItems(templateItems, day: today, operationId: 'a', startedOn: stamp),
      isFalse,
    );
    expect(h.db.intakeBox, isEmpty);
    expect(h.db.trackedDayBox, isEmpty);
  });

  test('a time before the day starts belongs to the day before', () async {
    await h.configDataSource.setConfigDayStartOffsetHours(6);
    await logIntakes(
      h,
    ).logItems(templateItems, day: DateTime(2026, 10, 14, 2), operationId: 'a');
    expect(h.db.trackedDayBox.values.single.day, GoalHarness.yesterday);
    expect(await reconcileTrackedDays(h.db, offsetMinutes: 360), 0);
  });

  test('templates survive a backup, and older backups still import', () async {
    final templates = MealTemplateRepository(h.store);
    final dir = await useTemporaryAppFolder();

    final old = await h.exportBackup();
    h.contributors.add(templates.backup);
    final template = MealTemplate(
      id: 't1',
      name: 'Training day',
      isDay: true,
      items: templateItems,
    );
    await templates.save(template);
    await templates.setLeftOut(today, {'x|8:00 am'});
    final archive = await h.exportBackup();

    await templates.delete(template.id);
    await templates.setLeftOut(today, const {});
    expect(await templates.leftOutOn(today), isEmpty);
    await h.importBackup(old, dir);
    expect(await templates.getAll(), isEmpty);

    await h.importBackup(archive, dir);
    await h.importBackup(archive, dir);
    final [restored] = await templates.getAll();
    expect(jsonEncode(restored.toJson()), jsonEncode(template.toJson()));
    expect(restored.kcal, closeTo(kcalOf(350), 1e-6));
    expect(await templates.leftOutOn(today), {'x|8:00 am'});
    expect(await templates.leftOutOn(GoalHarness.yesterday), isEmpty);
  });

  test('a template with a broken amount is refused', () {
    final json = MealTemplate(
      id: 't',
      name: 'x',
      isDay: false,
      items: templateItems,
    ).toJson();
    for (final amount in [0, -1]) {
      (json['items'] as List).first['amount'] = amount;
      expect(() => MealTemplate.fromJson('t', json), throwsFormatException);
    }
  });
}
