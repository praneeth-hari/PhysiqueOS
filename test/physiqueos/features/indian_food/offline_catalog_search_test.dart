// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.
//
// Catalog foods through upstream's own search, unmodified, with every network
// connection made to fail (plan §7 "Offline search").

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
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
import 'package:opennutritracker/core/data/repository/intake_repository.dart';
import 'package:opennutritracker/core/data/repository/recipe_repository.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_intake_usecase.dart';
import 'package:opennutritracker/features/add_meal/data/data_sources/off_data_source.dart';
import 'package:opennutritracker/features/add_meal/data/repository/products_repository.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_nutriments_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/usecase/search_products_usecase.dart';
import 'package:opennutritracker/features/add_meal/util/meal_relevance_ranker.dart';
import 'package:opennutritracker/physiqueos/features/indian_food/data/catalog_attribution.dart';
import 'package:opennutritracker/physiqueos/features/indian_food/data/offline_catalog_food_data_source.dart';

import '../../../helpers/fake_hive_db_provider.dart';
import '../../../helpers/hive_test_setup.dart';

/// Counts every attempt to open a connection, and fails each one.
class _NoNetwork extends HttpOverrides {
  int attempts = 0;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    attempts++;
    throw const SocketException('PhysiqueOS test: network is off');
  }
}

/// Made-up foods in the shape the catalog builder writes.
String _catalog({bool empty = false}) => jsonEncode({
  'format': 1,
  'version': 'test',
  'source': {
    'name': 'Test foods',
    'attribution': 'Somebody (2026)',
    'licence': 'CC BY 4.0',
    'licence_url': 'https://example.com/licence',
    'changes': 'Values rounded',
  },
  'foods': [
    if (!empty)
      for (final (id, name, aliases, portion) in [
        (910000001, 'Chapati/Roti', ['chapati phulka'], ('1 roti', 36)),
        (910000002, 'Test poha', <String>[], ('1 bowl', 180)),
        (910000003, 'Dal makhani', ['daal makhani'], null),
      ])
        {
          'food_id': id,
          'source': 'indb',
          'source_code': 'T$id',
          'name': name,
          'state': 'prepared',
          'dairy': false,
          'energy_kcal_100': 200,
          'proteins_100': 7,
          'carbohydrates_100': 34,
          'fat_100': 4,
          'aliases': aliases,
          if (portion != null) ...{
            'serving_size': portion.$1,
            'serving_gram_weight': portion.$2,
          },
          'portions': [
            if (portion != null)
              {'label': portion.$1, 'gram_weight': portion.$2},
          ],
        },
  ],
});

MealEntity _meal(String code, String name, MealSourceEntity source) =>
    MealEntity(
      code: code,
      name: name,
      url: null,
      mealQuantity: null,
      mealUnit: 'g',
      servingQuantity: null,
      servingUnit: 'g',
      servingSize: null,
      nutriments: const MealNutrimentsEntity(
        energyKcal100: 130,
        carbohydrates100: 25,
        fat100: 2,
        proteins100: 3,
        sugars100: null,
        saturatedFat100: null,
        fiber100: null,
      ),
      source: source,
    );

void main() {
  setUpAll(registerHiveAdaptersOnce);

  late Directory dir;
  late FakeHiveDBProvider provider;
  late SearchProductsUseCase search;
  late _NoNetwork network;

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('physiqueos_catalog_search');
    Hive.init(dir.path);
    final cache = await Hive.openBox<MealDBO>('cache');
    provider = FakeHiveDBProvider(
      customMealBox: await Hive.openBox<MealDBO>('custom'),
      cachedOffMealBox: cache,
      intakeBox: await Hive.openBox<IntakeDBO>('intake'),
      recipeBox: await Hive.openBox<RecipeDBO>('recipe'),
      configBox: await Hive.openBox<ConfigDBO>('config'),
    );
    search = SearchProductsUseCase(
      ProductsRepository(
        OFFDataSource(),
        OfflineCatalogFoodDataSource(loadCatalog: () async => _catalog()),
      ),
      GetIntakeUsecase(
        IntakeRepository(IntakeDataSource(provider)),
        RecipeRepository(RecipeDataSource(provider)),
      ),
      CustomMealDataSource(provider),
      RemoteSearchCacheDataSource(cache, await Hive.openBox<int>('cache_ts')),
      RecipeDataSource(provider),
      GetConfigUsecase(ConfigRepository(ConfigDataSource(provider))),
    );
    network = _NoNetwork();
  });

  tearDown(() async {
    await Hive.close();
    dir.deleteSync(recursive: true);
  });

  Future<T> offline<T>(Future<T> Function() body) =>
      HttpOverrides.runZoned(body, createHttpClient: network.createHttpClient);

  test('the Food tab finds catalog foods with their household portion and '
      'opens no connection', () async {
    final result = await offline(() => search.searchFDCFoodByString('roti'));
    expect(result.remoteSourceFailed, isFalse);
    final roti = result.meals.single;
    expect(roti.name, 'Chapati/Roti');
    expect(roti.backendSource, 'indb');
    // What the food's detail screen opens with, and what the resolver reads.
    expect(roti.servingQuantity, 36);
    expect(roti.servingSize, '1 roti (36 g)');
    expect(roti.portions.single.gramWeight, 36);
    expect(network.attempts, 0);
  });

  test('the All tab shows catalog foods while Open Food Facts is '
      'unreachable', () async {
    final merged = await offline(() async {
      final products = await search.searchOFFProductsByString('phulka');
      final foods = await search.searchFDCFoodByString('phulka');
      expect(products.remoteSourceFailed, isTrue);
      return mergeAndRankMeals(products.meals, foods.meals, 'phulka');
    });
    expect(merged.map((m) => m.name), ['Chapati/Roti']);
  });

  test('a second search still finds the food after it was cached', () async {
    await offline(() => search.searchFDCFoodByString('poha'));
    final again = await offline(() => search.searchFDCFoodByString('poha'));
    expect(again.meals.map((m) => m.code), ['910000002']);
    expect(again.meals.single.portions, hasLength(1));
  });

  test('the user\'s own food comes first and is not written to the catalog '
      'or the search cache', () async {
    final catalogFiles = Directory('assets/physiqueos/catalog').listSync();
    final before = [
      for (final file in catalogFiles.cast<File>()) file.readAsBytesSync(),
    ];
    await CustomMealDataSource(provider).saveCustomMeal(
      MealDBO.fromMealEntity(
        _meal('mine', 'Homemade poha', MealSourceEntity.custom),
      ),
    );
    final merged = await offline(() async {
      final foods = await search.searchFDCFoodByString('poha');
      return mergeAndRankMeals(const [], foods.meals, 'poha');
    });
    expect(merged.map((m) => m.name), ['Homemade poha', 'Test poha']);
    expect(provider.cachedOffMealBox.values.map((m) => m.code), ['910000002']);
    expect(network.attempts, 0);
    expect([
      for (final file in catalogFiles.cast<File>()) file.readAsBytesSync(),
    ], before);
  });

  test('either name in a "Chapati/Roti" title ranks above a product that '
      'only mentions it', () {
    final catalogFood = _meal('1', 'Chapati/Roti', MealSourceEntity.fdc);
    final product = _meal(
      '2',
      'Frozen wheat roti chapati flatbread pack',
      MealSourceEntity.off,
    );
    for (final query in ['roti', 'chapati']) {
      expect(
        mergeAndRankMeals([product], [catalogFood], query).first.code,
        '1',
        reason: query,
      );
    }
  });

  group('attribution', () {
    test('the licence page names the source, licence and changes', () async {
      final entry = await catalogLicenses(
        OfflineCatalogFoodDataSource(loadCatalog: () async => _catalog()),
      ).single;
      expect(entry.packages, ['Test foods']);
      final text = entry.paragraphs.map((p) => p.text).join('\n');
      for (final part in [
        'Somebody (2026)',
        'CC BY 4.0',
        'https://example.com/licence',
        'Values rounded',
      ]) {
        expect(text, contains(part));
      }
    });

    test('an empty catalog claims no source or licence', () async {
      final empty = OfflineCatalogFoodDataSource(
        loadCatalog: () async => _catalog(empty: true),
      );
      expect(await catalogLicenses(empty).toList(), isEmpty);
    });

    test(
      'is on the licence page once, however often it is registered',
      () async {
        final source = OfflineCatalogFoodDataSource(
          loadCatalog: () async => _catalog(),
        );
        registerCatalogAttribution(() => source);
        registerCatalogAttribution(() => source);
        final names = await LicenseRegistry.licenses
            .expand((entry) => entry.packages)
            .where((name) => name == 'Test foods')
            .toList();
        expect(names, hasLength(1));
      },
    );
  });
}
