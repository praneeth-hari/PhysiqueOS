// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/data/data_source/custom_activity_template_dbo.dart';
import 'package:opennutritracker/core/data/data_source/custom_meal_data_source.dart';
import 'package:opennutritracker/core/data/data_source/intake_data_source.dart';
import 'package:opennutritracker/core/data/data_source/water_intake_data_source.dart';
import 'package:opennutritracker/core/data/dbo/fasting_session_dbo.dart';
import 'package:opennutritracker/core/data/dbo/favourite_meal_dbo.dart';
import 'package:opennutritracker/core/data/dbo/meal_dbo.dart';
import 'package:opennutritracker/core/data/dbo/recipe_dbo.dart';
import 'package:opennutritracker/core/data/dbo/recipe_ingredient_dbo.dart';
import 'package:opennutritracker/core/data/dbo/water_intake_dbo.dart';
import 'package:opennutritracker/core/data/dbo/weight_log_dbo.dart';
import 'package:opennutritracker/core/data/repository/intake_repository.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/fasting/data/data_source/fasting_data_source.dart';
import 'package:opennutritracker/features/settings/domain/export_import_failure.dart';
import 'package:opennutritracker/physiqueos/core/backup/custom_meals_backup.dart';
import 'package:opennutritracker/physiqueos/core/backup/water_fasting_backup.dart';
import 'package:opennutritracker/physiqueos/features/diet/data/diet_repository.dart';
import 'package:opennutritracker/physiqueos/features/diet/domain/dairy_check.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/data/meal_template_repository.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/meal_template.dart';
import 'package:opennutritracker/physiqueos/features/steps/data/step_repository.dart';
import 'package:opennutritracker/physiqueos/features/steps/domain/daily_steps.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';

import '../../../fixture/meal_entity_fixtures.dart';
import '../../../helpers/hive_test_setup.dart';
import '../../fake_path_provider.dart';
import '../../features/meal_templates/log_intakes_usecase_test.dart'
    show oats, templateItems;
import '../../features/targets/goal_harness.dart';
import '../../features/workouts/workout_test.dart' show bench, done, session;

/// Every kind of data the app keeps, through upstream's real export and
/// import with the contributors `registerPhysiqueOS` registers, onto a phone
/// that never ran the app.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GoalHarness h;
  late Directory dir;

  Future<GoalHarness> phone() async {
    final phone = await GoalHarness.create(physiqueOS: true);
    phone.contributors
      ..insertAll(0, [
        WaterIntakeBackupContributor(WaterIntakeDataSource(phone.db)),
        FastingBackupContributor(FastingDataSource(phone.db)),
        CustomMealsBackupContributor(CustomMealDataSource(phone.db)),
      ])
      ..addAll([
        DietRepository(phone.store).backup,
        MealTemplateRepository(phone.store).backup,
        WorkoutRepository(phone.store).backup,
        StepRepository(phone.store).backup,
      ]);
    return phone;
  }

  setUpAll(registerHiveAdaptersOnce);
  setUp(() async {
    dir = await useTemporaryAppFolder();
    h = await phone();
  });
  tearDown(() => h.dispose());

  MealDBO meal(String name, {String? code, String? photo}) => MealDBO.fromJson({
    ...jsonDecode(jsonEncode(MealDBO.fromMealEntity(oats)))
        as Map<String, dynamic>,
    'name': name,
    'code': code,
    'localImagePath': photo,
  });

  File photo(String path) => File('${dir.path}/$path');

  Future<void> addPhoto(String path) async {
    await photo(path).create(recursive: true);
    await photo(path).writeAsString('photo of $path');
  }

  Future<void> fill() async {
    final db = h.db;
    await h.targets.recordCutOverDay(noLaterThan: DateTime(2026, 10));
    await h.targets.saveProfile(
      const TargetProfile(
        standard: DayTargets(kcal: FixedKcal(2200), macros: PercentMacros()),
      ),
    );
    await h.targets.saveDayMark('2026-10-20', TargetDayType.training);
    for (final day in [GoalHarness.yesterday, GoalHarness.day]) {
      // Only counts it on the day, so the entry itself is added too.
      await h.logMeal(day);
      await IntakeRepository(IntakeDataSource(db)).addIntake(
        IntakeEntity(
          id: 'intake-${day.day}',
          unit: 'g',
          amount: 100,
          type: IntakeTypeEntity.lunch,
          meal: MealEntityFixtures.mealOne,
          dateTime: day.add(const Duration(hours: 12)),
        ),
      );
    }
    await h.logActivity(100);

    await db.waterIntakeBox.add(
      WaterIntakeDBO(id: 'w', dateTime: GoalHarness.day, amountMl: 250),
    );
    await FastingDataSource(db).addSession(
      FastingSessionDBO(
        id: 'f',
        startedAt: DateTime(2026, 10, 12, 20),
        targetDurationMinutes: 960,
        completedAt: DateTime(2026, 10, 13, 12),
      ),
    );
    await db.weightLogBox.put(
      '2026-10-13',
      WeightLogDBO(date: GoalHarness.yesterday, weightKg: 80.5, note: 'am'),
    );
    await db.customMealBox.addAll([
      meal('Gran’s dal', code: 'own-1', photo: 'meal_images/own-1.webp'),
      meal('No code'),
    ]);
    await addPhoto('meal_images/own-1.webp');
    await db.favouriteMealBox.put(
      'custom:own-1',
      FavouriteMealDBO(
        meal: meal('Gran’s dal', code: 'own-1'),
        addedAt: GoalHarness.yesterday,
      ),
    );
    await db.customActivityTemplateBox.add(
      CustomActivityTemplateDBO('Gardening', 180),
    );
    await db.recipeBox.put(
      'r',
      RecipeDBO(
        id: 'r',
        name: 'Porridge',
        description: null,
        ingredients: [
          RecipeIngredientDBO(
            snapshotMeal: meal('Oats', code: 'oats'),
            amount: 50,
            unit: 'g',
            convertedAmountG: 50,
          ),
        ],
        totalWeightG: 50,
        aggregatedNutrimentsPer100: meal('Oats').nutriments,
        createdAt: GoalHarness.yesterday,
        updatedAt: GoalHarness.yesterday,
        servingsCount: 1,
        tags: const [],
        imagePath: null,
      ),
    );

    await DietRepository(
      h.store,
    ).savePreferences((avoidDairy: true, hideDairy: true));
    await DietRepository(
      h.store,
    ).saveCorrection('oats', DairyStatus.likelyFree);
    // The meal it was made from was never saved, and is not in the diary.
    await addPhoto('meal_images/template-only.webp');
    await MealTemplateRepository(h.store).save(
      MealTemplate(
        id: 't',
        name: 'Training day',
        isDay: true,
        items: [
          ...templateItems,
          TemplateItem(
            meal: MealEntity.fromMealDBO(
              meal('Shake', photo: 'meal_images/template-only.webp'),
            ),
            amount: 1,
            unit: 'g',
            type: IntakeTypeEntity.snack,
          ),
        ],
      ),
    );
    final workouts = WorkoutRepository(h.store);
    const own = Exercise('own', 'Sled push', MuscleGroup.legs);
    await workouts.saveExercise(own);
    await workouts.saveSession(
      session('s', {
        bench: [done(60, 8)],
        own: [done(100, 20)],
      }),
    );
    await workouts.saveRoutine(
      const Routine(
        id: 'r',
        name: 'Push',
        exercises: [
          SessionExercise(bench, [WorkoutSet(weightKg: 60, count: 8)]),
        ],
      ),
    );
    final steps = StepRepository(h.store);
    await steps.set('2026-10-13', StepSource.manual, 9000);
    await steps.set('2026-10-14', StepSource.sensor, 4000);
  }

  /// Rows sorted: Hive gives no order a restore has to keep.
  Map<String, Object?> contentOf(Archive archive) => {
    for (final file in archive.files)
      file.name: file.name.endsWith('.json')
          ? switch (jsonDecode(utf8.decode(file.content as List<int>))) {
              final List<dynamic> rows => rows.map(jsonEncode).toList()..sort(),
              // The import works today's goal out again and notes that.
              {'snapshots': final Map<String, dynamic> snapshots} &&
                  final Map<String, dynamic> targets =>
                targets
                  ..['snapshots'] = snapshots.map(
                    (day, snapshot) =>
                        MapEntry(day, snapshot..remove('reason')),
                  ),
              final other => other,
            }
          : utf8.decode(file.content as List<int>),
  };

  /// File by file: a failure names the file. Upstream adds a note of the day
  /// boundary once it knows it, which an import teaches it.
  Future<void> expectSame(Map<String, Object?> before) async {
    final after = contentOf(await h.exportBackup());
    expect(
      after.keys.toSet().difference(before.keys.toSet()),
      everyElement('tracked_day_boundary.json'),
    );
    for (final MapEntry(:key, :value) in before.entries) {
      expect(after[key], value, reason: key);
    }
  }

  test('everything comes back on a new phone, and twice changes '
      'nothing', () async {
    await fill();
    final backup = await h.exportBackup();
    final before = contentOf(backup);
    // Nothing is empty, or the comparison below would prove nothing.
    for (final MapEntry(:key, :value) in before.entries) {
      if (value is List) expect(value, isNotEmpty, reason: key);
    }
    expect(before.keys, contains('meal_images/template-only.webp'));

    await h.dispose();
    await Directory('${dir.path}/meal_images').delete(recursive: true);
    h = await phone();
    await h.importBackup(backup, dir);

    await expectSame(before);
    expect(await h.targets.getDayMarks(), {
      '2026-10-20': TargetDayType.training,
    });
    expect(h.stored(GoalHarness.day).kcal, 2300);
    expect(photo('meal_images/own-1.webp').existsSync(), isTrue);
    expect(photo('meal_images/template-only.webp').existsSync(), isTrue);

    await h.importBackup(backup, dir);
    await expectSame(before);
  });

  test("the zip's own foods replace the same ones and leave others", () async {
    await h.db.customMealBox.add(meal('New', code: 'own-1'));
    final backup = await h.exportBackup();
    await h.dispose();
    h = await phone();
    await h.db.customMealBox.addAll([
      meal('Old', code: 'own-1'),
      meal('Only here'),
    ]);

    await h.importBackup(backup, dir);

    expect(
      h.db.customMealBox.values.map((m) => m.name),
      unorderedEquals(['New', 'Only here']),
    );
  });

  test('a damaged file of any kind changes nothing at all', () async {
    await fill();
    final backup = await h.exportBackup();
    await h.dispose();
    h = await phone();
    final empty = contentOf(await h.exportBackup());

    for (final name in backup.files.map((f) => f.name).toList()) {
      if (!name.endsWith('.json')) continue;
      final damaged = Archive();
      for (final file in backup.files) {
        if (file.name != name) damaged.addFile(file);
      }
      damaged.addFile(ArchiveFile(name, 7, utf8.encode('[{"a":1')));
      await expectLater(
        h.importBackup(damaged, dir),
        throwsA(isA<ExportImportFailure>()),
        reason: name,
      );
      expect(contentOf(await h.exportBackup()), empty, reason: name);
    }
  });

  test('a mark of a type this build does not know is left out', () async {
    final bytes = utf8.encode(
      '{"version":1,"snapshots":{},'
      '"marks":{"2026-10-20":"rest","2026-10-21":"refeed"}}',
    );
    final backup = await h.exportBackup();
    final changed = Archive();
    for (final file in backup.files) {
      changed.addFile(
        file.name == 'physiqueos/targets.json'
            ? ArchiveFile(file.name, bytes.length, bytes)
            : file,
      );
    }
    await h.importBackup(changed, dir);
    expect(await h.targets.getDayMarks(), {'2026-10-20': TargetDayType.rest});
  });
}
