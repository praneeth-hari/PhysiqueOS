// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_nutriments_entity.dart';
import 'package:opennutritracker/physiqueos/features/diet/data/diet_repository.dart';
import 'package:opennutritracker/physiqueos/features/diet/data/off_dairy_data_source.dart';
import 'package:opennutritracker/physiqueos/features/diet/domain/dairy_check.dart';
import 'package:opennutritracker/physiqueos/features/diet/domain/diet_service.dart';

import '../../memory_store.dart';

MealEntity food(
  String name, {
  String? code,
  MealSourceEntity source = MealSourceEntity.custom,
}) => MealEntity(
  code: code ?? name,
  name: name,
  url: null,
  mealQuantity: null,
  mealUnit: 'g',
  servingQuantity: null,
  servingUnit: null,
  servingSize: null,
  nutriments: MealNutrimentsEntity.empty(),
  source: source,
);

void main() {
  late MemoryHive hive;
  late DietRepository repository;
  late DietService diet;
  late DateTime now;
  late List<http.Request> requests;
  late http.Response Function() answer;

  final product = food('Oat bar', code: '4001', source: MealSourceEntity.off);

  setUp(() async {
    now = DateTime(2026, 12, 1);
    hive = MemoryHive();
    requests = [];
    answer = () => http.Response(
      jsonEncode({
        'product': {
          'allergens_tags': ['en:milk'],
        },
      }),
      200,
    );
    repository = DietRepository(hive.store, now: () => now);
    diet = DietService(
      repository,
      OffDairyDataSource(
        client: () => MockClient((request) async {
          requests.add(request);
          return answer();
        }),
        userAgent: () async => 'test',
        now: () => now,
      ),
      () async => const {1001: false, 1002: true},
    );
    await diet.reload();
  });

  test('is off until the user turns it on, per profile', () async {
    expect(diet.avoidsDairy, isFalse);
    await diet.setPreferences(avoidDairy: true, hideDairy: true);
    expect(diet.hidesDairy, isTrue);

    hive.switchTo('_b');
    await diet.reload();
    expect(diet.avoidsDairy, isFalse);
    expect(diet.hidesDairy, isFalse);
  });

  test('shows nothing of the last profile while reading the next', () async {
    await diet.setPreferences(avoidDairy: true);
    hive.switchTo('_b');
    diet.onProfileChanged();
    expect(diet.avoidsDairy, isFalse);
  });

  test(
    'the user, then the catalog, then Open Food Facts, then the name',
    () async {
      final catalogFood = food(
        'Paneer tikka',
        code: '1001',
        source: MealSourceEntity.fdc,
      );
      expect(diet.check(catalogFood), (
        status: DairyStatus.likelyFree,
        source: DairySource.catalog,
      ));
      await diet.correct(catalogFood, DairyStatus.contains);
      expect(diet.check(catalogFood), (
        status: DairyStatus.contains,
        source: DairySource.user,
      ));
      await diet.correct(catalogFood, null);
      expect(diet.check(catalogFood).source, DairySource.catalog);

      final milk = food(
        'Oat milk drink',
        code: '4002',
        source: MealSourceEntity.off,
      );
      await repository.saveOffAnswer('4002', DairyStatus.mayContain);
      await diet.reload();
      expect(diet.check(milk), (
        status: DairyStatus.mayContain,
        source: DairySource.openFoodFacts,
      ));

      expect(diet.check(food('Paneer')).source, DairySource.name);
      expect(diet.check(food('Rice')), (
        status: DairyStatus.unknown,
        source: DairySource.none,
      ));
    },
  );

  test('a catalog id means nothing for another source', () {
    expect(diet.check(food('Rice', code: '1002')).status, DairyStatus.unknown);
  });

  test('when Open Food Facts cannot tell, the name still counts', () async {
    await repository.saveOffAnswer('4003', DairyStatus.unknown);
    await diet.reload();
    expect(
      diet.check(food('Cheese', code: '4003', source: MealSourceEntity.off)),
      (status: DairyStatus.contains, source: DairySource.name),
    );
  });

  test('hides contains and may contain, never the unknown', () async {
    final cheese = food('Cheese');
    expect(diet.hides(cheese), isFalse);
    await diet.setPreferences(avoidDairy: true, hideDairy: true);
    expect(diet.hides(cheese), isTrue);
    expect(diet.hides(food('Rice')), isFalse);
    expect(diet.hides(food('Vegan cheese')), isFalse);
    await repository.saveOffAnswer('4001', DairyStatus.mayContain);
    await diet.reload();
    expect(diet.hides(product), isTrue);
    await diet.setPreferences(avoidDairy: false);
    expect(diet.hides(cheese), isFalse);
  });

  group('looking a product up', () {
    test('only for someone who avoids dairy, and only products', () async {
      await diet.lookUp(product);
      expect(requests, isEmpty);
      await diet.setPreferences(avoidDairy: true);
      await diet.lookUp(food('Rice', code: '4001'));
      expect(requests, isEmpty);
    });

    test('asks once and remembers', () async {
      await diet.setPreferences(avoidDairy: true);
      await Future.wait([diet.lookUp(product), diet.lookUp(product)]);
      await diet.lookUp(product);
      expect(requests, hasLength(1));
      expect(requests.single.url.path, '/api/v2/product/4001');
      expect(diet.check(product).status, DairyStatus.contains);

      now = now.add(const Duration(days: 61));
      await diet.reload();
      expect(diet.check(product).status, DairyStatus.unknown);
      await diet.lookUp(product);
      expect(requests, hasLength(2));
    });

    test('a refusal is not an answer, and is not repeated at once', () async {
      answer = () => http.Response('', 429);
      await diet.setPreferences(avoidDairy: true);
      await diet.lookUp(product);
      await diet.lookUp(product);
      expect(requests, hasLength(1));
      expect(await repository.getOffAnswers(), isEmpty);

      now = now.add(const Duration(minutes: 6));
      await diet.lookUp(product);
      expect(requests, hasLength(2));
    });
  });

  test('a backup restores preferences and corrections', () async {
    await diet.setPreferences(avoidDairy: true, hideDairy: true);
    await diet.correct(food('Rice'), DairyStatus.contains);
    final archive = Archive();
    (await repository.backup.exportFiles()).forEach(archive.addFile);

    final other = MemoryHive();
    final restored = DietRepository(other.store);
    var announced = 0;
    other.store.replaced.addListener(() => announced++);
    await (await restored.backup.prepareImport(archive))!();
    expect(await restored.getPreferences(), (
      avoidDairy: true,
      hideDairy: true,
    ));
    expect(await restored.getCorrections(), {
      'custom:Rice': DairyStatus.contains,
    });
    expect(announced, 1);
  });

  test('a backup without a diet, or a newer one, changes nothing', () async {
    expect(await repository.backup.prepareImport(Archive()), isNull);
    final bytes = utf8.encode('{"version":2,"records":[]}');
    await (await repository.backup.prepareImport(
      Archive()..addFile(
        ArchiveFile(DietRepository.backupFileName, bytes.length, bytes),
      ),
    ))!();
    expect(await repository.getCorrections(), isEmpty);
  });

  test(
    'a damaged record stops the import before anything is written',
    () async {
      final bytes = utf8.encode(
        '{"version":1,"records":{"diet":{"preferences":'
        '{"avoidDairy":true,"hideDairy":true}},'
        '"dietCorrection":{"x":{"dairy":"nonsense"}}}}',
      );
      await expectLater(
        repository.backup.prepareImport(
          Archive()..addFile(
            ArchiveFile(DietRepository.backupFileName, bytes.length, bytes),
          ),
        ),
        throwsA(anything),
      );
      expect((await repository.getPreferences()).avoidDairy, isFalse);
    },
  );
}
