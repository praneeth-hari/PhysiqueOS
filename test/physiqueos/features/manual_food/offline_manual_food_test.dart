// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.
//
// Plan §7 "Offline manual food creation": upstream's own custom-meal path,
// unmodified, with every network connection made to fail. PhysiqueOS adds no
// manual-food code; these tests pin that upstream's flow keeps working on a
// device with no backend and no connection. Upstream's own tests
// (custom_meal_data_source_test, edit_meal_save_previous_meal_test,
// edit_meal_remap_intakes_test, merge_custom_meals_usecase_test) stay as
// they are.

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_ce/hive.dart';
import 'package:opennutritracker/core/data/data_source/config_data_source.dart';
import 'package:opennutritracker/core/data/data_source/custom_meal_data_source.dart';
import 'package:opennutritracker/core/data/data_source/intake_data_source.dart';
import 'package:opennutritracker/core/data/data_source/recipe_data_source.dart';
import 'package:opennutritracker/core/data/data_source/remote_search_cache_data_source.dart';
import 'package:opennutritracker/core/data/dbo/config_dbo.dart';
import 'package:opennutritracker/core/data/dbo/intake_dbo.dart';
import 'package:opennutritracker/core/data/dbo/meal_dbo.dart';
import 'package:opennutritracker/core/data/dbo/recipe_dbo.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/data/repository/favourite_meal_repository.dart';
import 'package:opennutritracker/core/data/repository/intake_repository.dart';
import 'package:opennutritracker/core/data/repository/recipe_repository.dart';
import 'package:opennutritracker/core/domain/entity/app_theme_entity.dart';
import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_intake_usecase.dart';
import 'package:opennutritracker/core/utils/energy_unit_provider.dart';
import 'package:opennutritracker/core/utils/food_name_validator.dart';
import 'package:opennutritracker/features/add_meal/data/data_sources/off_data_source.dart';
import 'package:opennutritracker/features/add_meal/data/repository/products_repository.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_nutriments_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/usecase/search_products_usecase.dart';
import 'package:opennutritracker/features/edit_meal/presentation/bloc/edit_meal_bloc.dart';
import 'package:opennutritracker/features/edit_meal/presentation/edit_meal_screen.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/features/indian_food/data/offline_catalog_food_data_source.dart';
import 'package:provider/provider.dart';

import '../../../helpers/fake_hive_db_provider.dart';
import '../../../helpers/hive_test_setup.dart';
import '../../../helpers/test_l10n.dart';

/// Counts every attempt to open a connection, and fails each one.
class _NoNetwork extends HttpOverrides {
  int attempts = 0;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    attempts++;
    throw const SocketException('PhysiqueOS test: network is off');
  }
}

class _IntakeMoves implements IntakeRepository {
  final moves = <String>[];

  @override
  Future<int> moveCustomMealInEveryProfile({
    required String fromMealKey,
    required MealDBO toMeal,
  }) async {
    moves.add(fromMealKey);
    return 0;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('Unexpected call: ${invocation.memberName}');
}

class _Config implements GetConfigUsecase {
  @override
  Future<ConfigEntity> getConfig() async =>
      const ConfigEntity(true, true, false, AppThemeEntity.system);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('Unexpected call: ${invocation.memberName}');
}

class _FormModeConfig implements ConfigRepository {
  _FormModeConfig(this.mode);

  String mode;

  @override
  Future<String?> getCustomMealFormMode() async => mode;

  @override
  Future<void> setCustomMealFormMode(String value) async => mode = value;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('Unexpected call: ${invocation.memberName}');
}

class _NoFavourites implements FavouriteMealRepository {
  @override
  Future<void> moveFavourite(MealEntity previous, MealEntity updated) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('Unexpected call: ${invocation.memberName}');
}

MealEntity _customMeal({double kcal = 130, double protein = 3}) => MealEntity(
  code: 'custom-poha',
  name: 'Homemade poha',
  url: null,
  mealQuantity: '150',
  mealUnit: 'g',
  servingQuantity: 150,
  servingUnit: 'g',
  servingSize: '',
  nutriments: MealNutrimentsEntity(
    energyKcal100: kcal,
    carbohydrates100: 25,
    fat100: 2,
    proteins100: protein,
    sugars100: null,
    saturatedFat100: null,
    fiber100: null,
  ),
  source: MealSourceEntity.custom,
);

void main() {
  setUpAll(registerHiveAdaptersOnce);

  group('creating and editing in upstream\'s editor, offline', () {
    final getIt = GetIt.instance;
    late Box<MealDBO> box;
    late CustomMealDataSource library;
    late _FormModeConfig formMode;
    late _NoNetwork network;

    setUp(() async {
      Hive.init(Directory.systemTemp.path);
      box = await Hive.openBox<MealDBO>(
        'physiqueos_manual_${DateTime.now().microsecondsSinceEpoch}',
        bytes: Uint8List(0),
      );
      library = CustomMealDataSource(FakeHiveDBProvider(customMealBox: box));
      formMode = _FormModeConfig(CustomMealFormMode.simple.name);
      getIt.registerFactory<EditMealBloc>(
        () => EditMealBloc(
          _Config(),
          library,
          formMode,
          _NoFavourites(),
          _IntakeMoves(),
        ),
      );
    });

    tearDown(() async {
      await getIt.reset();
      await box.close();
    });

    Future<void> pumpEditor(
      WidgetTester tester,
      MealEntity meal, {
      bool editOnly = false,
      bool kilojoules = false,
    }) async {
      // Installed here, after the test binding put in its own fake.
      final previous = HttpOverrides.current;
      network = _NoNetwork();
      HttpOverrides.global = network;
      addTearDown(() => HttpOverrides.global = previous);
      tester.view.physicalSize = const Size(1080, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ChangeNotifierProvider<EnergyUnitProvider>(
          create: (_) => EnergyUnitProvider(usesKilojoules: kilojoules),
          child: MaterialApp(
            localizationsDelegates: const [S.delegate],
            supportedLocales: S.supportedLocales,
            onGenerateInitialRoutes: (_) => [
              MaterialPageRoute<void>(
                builder: (_) => const Scaffold(body: Text('custom meals')),
              ),
              MaterialPageRoute<void>(
                settings: RouteSettings(
                  arguments: EditMealScreenArguments(
                    DateTime(2026, 10, 18),
                    meal,
                    IntakeTypeEntity.breakfast,
                    false,
                    editOnly: editOnly,
                  ),
                ),
                builder: (_) => const EditMealScreen(),
              ),
            ],
            onGenerateRoute: (settings) => MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => Scaffold(body: Text('route ${settings.name}')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Finder field(String labelPrefix) => find.byWidgetPredicate(
      (w) =>
          w is TextField &&
          (w.decoration?.labelText?.startsWith(labelPrefix) ?? false),
    );

    Future<void> enter(WidgetTester tester, String label, String text) async {
      final finder = field(label);
      expect(finder, findsOneWidget, reason: label);
      await tester.enterText(finder, text);
    }

    Future<void> save(WidgetTester tester) async {
      await tester.tap(
        find.widgetWithText(FilledButton, l10nEn.buttonSaveLabel),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('(1) Advanced: per-100 g values and a serving size are stored '
        'as entered', (tester) async {
      await pumpEditor(tester, MealEntity.empty());
      await tester.tap(find.text(l10nEn.customMealFormAdvanced));
      await tester.pumpAndSettle();

      await enter(tester, l10nEn.mealNameLabel, 'Homemade poha');
      await enter(tester, l10nEn.mealSizeLabel, '150');
      await enter(tester, l10nEn.servingSizeLabelMetric, '150');
      await enter(tester, l10nEn.baseQuantityLabel, '100');
      await enter(tester, l10nEn.mealEnergyLabel, '130');
      await enter(tester, l10nEn.mealCarbsLabel, '25');
      await enter(tester, l10nEn.mealFatLabel, '2');
      await enter(tester, l10nEn.mealProteinLabel, '3');
      await save(tester);

      final saved = box.values.single;
      expect(saved.source, MealSourceDBO.custom);
      expect(saved.name, 'Homemade poha');
      expect(saved.nutriments.energyKcal100, 130);
      expect(saved.nutriments.carbohydrates100, 25);
      expect(saved.nutriments.fat100, 2);
      expect(saved.nutriments.proteins100, 3);
      expect(saved.servingQuantity, 150);
      // Per serving = per 100 g × serving ÷ 100.
      final perServing = MealEntity.fromMealDBO(saved);
      expect(
        perServing.nutriments.energyKcal100! *
            perServing.servingQuantity! /
            100,
        closeTo(195, 1e-9),
      );
      expect(find.textContaining('route '), findsOneWidget);
      expect(network.attempts, 0);
    });

    testWidgets('(2) Simple: per-serving totals come back unchanged', (
      tester,
    ) async {
      await pumpEditor(tester, MealEntity.empty());

      await enter(tester, l10nEn.mealNameLabel, 'Dal tadka bowl');
      await enter(tester, l10nEn.mealEnergyLabel, '250');
      await enter(tester, l10nEn.mealCarbsLabel, '30');
      await enter(tester, l10nEn.mealFatLabel, '8');
      await enter(tester, l10nEn.mealProteinLabel, '14');
      await save(tester);

      final meal = MealEntity.fromMealDBO(box.values.single);
      final serving = meal.servingQuantity!;
      double perServing(double? per100) => per100! * serving / 100;
      expect(perServing(meal.nutriments.energyKcal100), closeTo(250, 0.05));
      expect(perServing(meal.nutriments.carbohydrates100), closeTo(30, 0.05));
      expect(perServing(meal.nutriments.fat100), closeTo(8, 0.05));
      expect(perServing(meal.nutriments.proteins100), closeTo(14, 0.05));
      expect(network.attempts, 0);
    });

    testWidgets('(3) energy typed in kJ is stored as the same kcal', (
      tester,
    ) async {
      await pumpEditor(tester, MealEntity.empty(), kilojoules: true);

      await enter(tester, l10nEn.mealNameLabel, 'Dal tadka bowl');
      await enter(tester, l10nEn.mealEnergyLabel, '1046');
      await save(tester);

      expect(box.values.single.nutriments.energyKcal100, 250.0);
    });

    testWidgets('(4) upstream\'s name check still refuses an empty name', (
      tester,
    ) async {
      await pumpEditor(tester, MealEntity.empty());

      await enter(tester, l10nEn.mealEnergyLabel, '250');
      await save(tester);

      expect(box.values, isEmpty);
      expect(find.text(l10nEn.mealNameValidationError), findsOneWidget);
      expect(FoodNameValidator.isValid(''), isFalse);
      expect(FoodNameValidator.isValid('   '), isFalse);
      expect(FoodNameValidator.isValid('Poha'), isTrue);
    });

    testWidgets('(5) editing from the custom meal list replaces the food', (
      tester,
    ) async {
      await library.saveCustomMeal(MealDBO.fromMealEntity(_customMeal()));
      await pumpEditor(tester, _customMeal(), editOnly: true);

      await enter(tester, l10nEn.mealEnergyLabel, '140');
      await enter(tester, l10nEn.mealProteinLabel, '5');
      await save(tester);

      final saved = box.values.single;
      expect(saved.code, 'custom-poha');
      // Simple mode (the remembered form mode) saves the typed values for
      // one serving on a 100 g base: replaced, not added alongside.
      expect(saved.nutriments.energyKcal100, 140);
      expect(saved.nutriments.proteins100, 5);
      expect(saved.servingQuantity, 100);
      expect(find.text('custom meals'), findsOneWidget);
      expect(network.attempts, 0);
    });
  });

  group('reusing a manual food, offline', () {
    late Directory dir;
    late FakeHiveDBProvider provider;
    late List<Box<dynamic>> boxes;
    late _NoNetwork network;
    late List<int> lockBefore;

    const lockPath = 'assets/physiqueos/catalog/catalog_ids.txt';

    setUp(() async {
      dir = Directory.systemTemp.createTempSync('physiqueos_manual_reuse');
      Hive.init(dir.path);
      final customMeal = await Hive.openBox<MealDBO>('custom');
      final cache = await Hive.openBox<MealDBO>('cache');
      final timestamps = await Hive.openBox<int>('cache_ts');
      final intake = await Hive.openBox<IntakeDBO>('intake');
      final recipe = await Hive.openBox<RecipeDBO>('recipe');
      final config = await Hive.openBox<ConfigDBO>('config');
      boxes = [customMeal, cache, timestamps, intake, recipe, config];
      provider = FakeHiveDBProvider(
        customMealBox: customMeal,
        cachedOffMealBox: cache,
        intakeBox: intake,
        recipeBox: recipe,
        configBox: config,
      );
      network = _NoNetwork();
      lockBefore = File(lockPath).readAsBytesSync();
    });

    tearDown(() async {
      await Hive.close();
      dir.deleteSync(recursive: true);
    });

    SearchProductsUseCase search() => SearchProductsUseCase(
      ProductsRepository(
        OFFDataSource(),
        OfflineCatalogFoodDataSource(
          loadCatalog: () async => '{"format":1,"foods":[]}',
        ),
      ),
      GetIntakeUsecase(
        IntakeRepository(IntakeDataSource(provider)),
        RecipeRepository(RecipeDataSource(provider)),
      ),
      CustomMealDataSource(provider),
      RemoteSearchCacheDataSource(
        boxes[1] as Box<MealDBO>,
        boxes[2] as Box<int>,
      ),
      RecipeDataSource(provider),
      GetConfigUsecase(ConfigRepository(ConfigDataSource(provider))),
    );

    test('(6) found by search with the network down, and logging 150 g '
        'counts 1.5 × its per-100 g values', () async {
      await HttpOverrides.runZoned(() async {
        await CustomMealDataSource(
          provider,
        ).saveCustomMeal(MealDBO.fromMealEntity(_customMeal()));

        for (final result in [
          await search().searchOFFProductsByString('poha'),
          await search().searchFDCFoodByString('poha'),
        ]) {
          expect(result.meals.map((m) => m.name), contains('Homemade poha'));
        }

        final meal = (await search().searchOFFProductsByString(
          'poha',
        )).meals.firstWhere((m) => m.code == 'custom-poha');
        final logged = IntakeEntity(
          id: 'i1',
          unit: 'g',
          amount: 150,
          type: IntakeTypeEntity.breakfast,
          meal: meal,
          dateTime: DateTime(2026, 10, 18, 8),
        );
        expect(logged.totalKcal, closeTo(195, 1e-9));
        expect(logged.totalCarbsGram, closeTo(37.5, 1e-9));
        expect(logged.totalFatsGram, closeTo(3, 1e-9));
        expect(logged.totalProteinsGram, closeTo(4.5, 1e-9));

        await IntakeRepository(IntakeDataSource(provider)).addIntake(logged);
        final recent = await GetIntakeUsecase(
          IntakeRepository(IntakeDataSource(provider)),
          RecipeRepository(RecipeDataSource(provider)),
        ).getRecentIntake();
        expect(recent.single.meal.code, 'custom-poha');
      }, createHttpClient: network.createHttpClient);
    });

    test(
      '(7) survives closing and reopening its box (an app restart)',
      () async {
        await CustomMealDataSource(
          provider,
        ).saveCustomMeal(MealDBO.fromMealEntity(_customMeal()));
        await Hive.close();

        final reopened = await Hive.openBox<MealDBO>('custom');
        final meal = CustomMealDataSource(
          FakeHiveDBProvider(customMealBox: reopened),
        ).getAllCustomMeals().single;
        expect(meal.name, 'Homemade poha');
        expect(meal.nutriments.energyKcal100, 130);
      },
    );

    test('(8) the whole flow opens no connection and leaves the catalog '
        'lock file alone', () async {
      await HttpOverrides.runZoned(() async {
        await CustomMealDataSource(
          provider,
        ).saveCustomMeal(MealDBO.fromMealEntity(_customMeal()));
        await search().searchFDCFoodByString('poha');
      }, createHttpClient: network.createHttpClient);

      // Upstream's OFF tab tries the network; the Food tab (catalog) and the
      // custom meal path never do.
      expect(network.attempts, 0);
      expect(File(lockPath).readAsBytesSync(), lockBefore);
    });
  });
}
