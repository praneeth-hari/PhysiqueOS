// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/features/add_meal/data/data_sources/off_data_source.dart';
import 'package:opennutritracker/features/add_meal/data/repository/products_repository.dart';
import 'package:opennutritracker/physiqueos/features/indian_food/data/offline_catalog_food_data_source.dart';

/// Test-only rows: shaped like real catalog rows, values made up.
Map<String, dynamic> _food(
  int id,
  String name, {
  List<String> aliases = const [],
  List<Map<String, dynamic>> portions = const [],
}) => {
  'food_id': id,
  'source': 'fdc_survey',
  'source_code': 'TEST$id',
  'name': name,
  'energy_kcal_100': 100.0,
  'carbohydrates_100': 15.0,
  'fat_100': 2.0,
  'proteins_100': 6.0,
  'aliases': aliases,
  'portions': portions,
};

String _catalog(List<Map<String, dynamic>> foods, {Object format = 1}) =>
    jsonEncode({'format': format, 'version': 'test', 'foods': foods});

final _fixture = _catalog([
  _food(
    910000001,
    'Dal, toor, cooked',
    aliases: ['arhar dal', 'tuvar dal'],
    portions: [
      {'label': '1 katori', 'gram_weight': 150},
    ],
  ),
  _food(910000002, 'Moong dal, cooked'),
  _food(910000003, 'Roti, whole wheat', aliases: ['chapati', 'phulka']),
  _food(910000004, 'Paneer'),
]);

/// Fails the test if anything opens an HTTP connection.
class _NoNetwork extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      throw StateError('offline catalog must not open a network connection');
}

class _UnusedOff extends Fake implements OFFDataSource {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  OfflineCatalogFoodDataSource source([String? catalog]) =>
      OfflineCatalogFoodDataSource(
        loadCatalog: () async => catalog ?? _fixture,
      );

  Future<List<String?>> names(String query) async => [
    for (final food in await source().fetchSearchWordResults(query)) food.name,
  ];

  test('the bundled catalog asset is declared, valid and in range', () async {
    final raw = await rootBundle.loadString(offlineCatalogAsset);
    final catalog = OfflineCatalog.parse(raw);
    for (final food in catalog.foods) {
      expect(
        food.foodId,
        inInclusiveRange(offlineCatalogMinId, offlineCatalogMaxId),
      );
    }
  });

  test('every bundled catalog id is in the id lock', () {
    final lock = File('assets/physiqueos/catalog/catalog_ids.txt')
        .readAsLinesSync()
        .where((l) => l.trim().isNotEmpty && !l.startsWith('#'))
        .map((l) => int.parse(l.split(RegExp(r'\s+')).first))
        .toSet();
    final catalog = OfflineCatalog.parse(
      File(offlineCatalogAsset).readAsStringSync(),
    );
    for (final food in catalog.foods) {
      expect(lock, contains(food.foodId));
    }
  });

  test('everyday Indian foods are found in the bundled catalog', () async {
    final bundled = OfflineCatalogFoodDataSource();
    for (final MapEntry(key: query, value: name) in {
      'roti': 'Roti / Chapati',
      'phulka': 'Roti / Chapati',
      'idly': 'Idli',
      'dal': 'Dal, cooked with ghee',
      'arhar dal': 'Toor dal (pigeon peas), raw',
      'curd': 'Curd / Dahi (plain yogurt), low fat',
      'chole': 'Chickpeas (chole / kabuli chana), boiled',
      'bhindi': 'Okra (bhindi), raw',
      'atta': 'Atta (whole wheat flour)',
      'chai': 'Chai (tea with milk and sugar)',
      'chicken breast raw': 'Chicken breast, without skin, raw',
    }.entries) {
      final found = await bundled.fetchSearchWordResults(query);
      expect(found.firstOrNull?.name, name, reason: query);
    }
  });

  test('matches names and aliases, prefix matches first', () async {
    expect(await names('dal'), ['Dal, toor, cooked', 'Moong dal, cooked']);
    expect(await names('arhar'), ['Dal, toor, cooked']);
    expect(await names('CHAPATI'), ['Roti, whole wheat']);
    expect(await names('moong dal'), ['Moong dal, cooked']);
    expect(await names('pizza'), isEmpty);
    expect(await names('  '), isEmpty);
  });

  test(
    'a food\'s own name comes first, and whole words before parts',
    () async {
      final foods = _catalog([
        _food(910000001, 'Dalma'),
        _food(910000002, 'Mixed dal'),
        _food(910000003, 'Dal makhani'),
        _food(910000004, 'Soya roti'),
        _food(910000005, 'Chapati/Roti', aliases: ['phulka']),
      ]);
      Future<List<String?>> search(String query) async => [
        for (final food in await source(foods).fetchSearchWordResults(query))
          food.name,
      ];
      expect(await search('dal'), ['Dal makhani', 'Mixed dal', 'Dalma']);
      expect(await search('roti'), ['Chapati/Roti', 'Soya roti']);
      expect(await search('phulka'), ['Chapati/Roti']);
    },
  );

  test('returns at most 20 rows', () async {
    final many = _catalog([
      for (var i = 0; i < 30; i++) _food(910000100 + i, 'Idli $i'),
    ]);
    expect(await source(many).fetchSearchWordResults('idli'), hasLength(20));
  });

  test('serves household portions and no translated labels', () async {
    final data = source();
    final portions = await data.fetchPortions([910000001, 910000004]);
    expect(portions!.keys, [910000001]);
    expect(portions[910000001]!.single.label, '1 katori');
    expect(portions[910000001]!.single.gramWeight, 150);
    expect(await data.fetchPortionLabels([910000001]), isEmpty);
    expect(await data.fetchPortions(const []), isEmpty);
  });

  test('rejects invalid catalogs', () {
    expect(
      () => OfflineCatalog.parse(_catalog([_food(42, 'Out of range')])),
      throwsFormatException,
    );
    expect(
      () => OfflineCatalog.parse(
        _catalog([_food(910000001, 'A'), _food(910000001, 'B')]),
      ),
      throwsFormatException,
    );
    expect(
      () => OfflineCatalog.parse(_catalog(const [], format: 2)),
      throwsFormatException,
    );
  });

  test('an unreadable catalog searches as empty instead of failing', () async {
    final broken = OfflineCatalogFoodDataSource(
      loadCatalog: () async => '{not json',
    );
    expect(await broken.fetchSearchWordResults('dal'), isEmpty);
  });

  test('ProductsRepository serves catalog rows with no network', () async {
    await HttpOverrides.runZoned(() async {
      final repository = ProductsRepository(_UnusedOff(), source());
      final meals = await repository.getSupabaseFoodsByString('dal');
      expect(meals.map((m) => m.name), [
        'Dal, toor, cooked',
        'Moong dal, cooked',
      ]);
      final toor = meals.first;
      expect(toor.code, '910000001');
      expect(toor.portions.single.label, '1 katori');
      expect(toor.nutriments.energyKcal100, 100);
    }, createHttpClient: _NoNetwork().createHttpClient);
  });
}
