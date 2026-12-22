// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/physiqueos/features/indian_food/data/offline_catalog_food_data_source.dart';

import '../../../../tool/physiqueos/catalog/catalog_checks.dart';
import '../../../../tool/physiqueos/ci_checks.dart';

const _lock = '# header\n910000001 indb A1\n910000002 indb A2\n';

Map<String, dynamic> _food([Map<String, Object?> changes = const {}]) => {
  'food_id': 910000001,
  'source': 'indb',
  'source_code': 'A1',
  'name': 'Test dal',
  'state': 'prepared',
  'dairy': false,
  'energy_kcal_100': 100,
  'proteins_100': 6,
  'carbohydrates_100': 14,
  'fat_100': 2,
  'portions': [
    {'label': '1 katori', 'gram_weight': 150},
  ],
  ...changes,
};

String _catalog(List<Map<String, dynamic>> foods, {Object? licence = 'x'}) =>
    jsonEncode({
      'format': 1,
      'source': {
        for (final field in catalogSourceFields) field: 'x',
        'licence': licence,
      },
      'foods': foods,
    });

void main() {
  test('the id range matches the one the app reads', () {
    expect(catalogMinId, offlineCatalogMinId);
    expect(catalogMaxId, offlineCatalogMaxId);
    expect(catalogFormat, offlineCatalogFormat);
  });

  test('a valid catalog and an empty one pass', () {
    expect(checkCatalog(_catalog([_food()]), _lock), isEmpty);
    expect(checkCatalog('{"format":1,"foods":[]}', '# none\n'), isEmpty);
  });

  test('foods without a stated licence fail', () {
    expect(checkCatalog(_catalog([_food()], licence: null), _lock), [
      contains("does not state its source's licence"),
    ]);
  });

  for (final (what, changes, message) in [
    ('an id the lock lacks', {'food_id': 910000003}, 'catalog_ids.txt'),
    ('another food\'s id', {'food_id': 910000002}, 'catalog_ids.txt'),
    ('no name', {'name': ' '}, 'has no name'),
    ('an unknown state', {'state': 'boiled'}, 'has no state'),
    ('no dairy answer', {'dairy': null}, 'has dairy'),
    ('no energy', {'energy_kcal_100': null}, 'has no energy'),
    (
      'a weightless portion',
      {
        'portions': [
          {'label': '1 bowl', 'gram_weight': 0},
        ],
      },
      'has a portion',
    ),
  ]) {
    test('a food with $what fails', () {
      expect(checkCatalog(_catalog([_food(changes)]), _lock), [
        contains(message),
      ]);
    });
  }

  test('two foods with one id or one name fail', () {
    expect(
      checkCatalog(_catalog([_food(), _food()]), _lock),
      containsAll([contains('listed twice'), contains('same name')]),
    );
  });

  test('a lock with a repeated, unordered or malformed line fails', () {
    expect(checkCatalog(_catalog([]), '${_lock}910000003 indb A1\n'), [
      contains('two ids'),
    ]);
    expect(checkCatalog(_catalog([]), '${_lock}910000002 indb A3\n'), [
      contains('not above'),
    ]);
    expect(checkCatalog(_catalog([]), '${_lock}910000003 A3\n'), [
      contains('unreadable'),
    ]);
  });

  test('implausible values are named', () {
    Map<String, num> values(num kcal, num p, num c, num f) => {
      'energy_kcal_100': kcal,
      'proteins_100': p,
      'carbohydrates_100': c,
      'fat_100': f,
    };
    expect(nutrientProblems(values(100, 6, 14, 2)), isEmpty);
    expect(nutrientProblems(values(400, 6, 14, 2)), hasLength(1));
    expect(nutrientProblems(values(490, 60, 50, 5)), [contains('100 g')]);
    expect(nutrientProblems(values(90, -1, 20, 2)), [contains('negative')]);
    expect(nutrientProblems({'fat_100': 1}), [contains('has no energy')]);
  });

  group('the id lock only gains lines', () {
    test('appending passes; changing, removing or reordering fails', () {
      expect(
        checkLockAppendOnly(_lock, '${_lock}910000003 indb A3\n'),
        isEmpty,
      );
      expect(checkLockAppendOnly(_lock, '# new\n$_lock'), isEmpty);
      for (final broken in [
        '910000001 indb A1\n',
        '910000001 indb A9\n910000002 indb A2\n',
        '910000002 indb A2\n910000001 indb A1\n',
      ]) {
        expect(checkLockAppendOnly(_lock, broken), [contains('append-only')]);
      }
    });

    test('compared with the branch a pull request merges into', () async {
      final dir = Directory.systemTemp.createTempSync('catalog_lock');
      addTearDown(() => dir.deleteSync(recursive: true));
      final origin = Directory('${dir.path}/origin')..createSync();
      void git(List<String> args, String at) {
        final result = Process.runSync('git', [
          '-c',
          'user.name=t',
          '-c',
          'user.email=t@example.com',
          '-c',
          'commit.gpgsign=false',
          ...args,
        ], workingDirectory: at);
        expect(result.exitCode, 0, reason: '${result.stderr}');
      }

      const path = 'assets/physiqueos/catalog/catalog_ids.txt';
      git(['init', '-q', '-b', 'main'], origin.path);
      File('${origin.path}/$path')
        ..createSync(recursive: true)
        ..writeAsStringSync(_lock);
      git(['add', '.'], origin.path);
      git(['commit', '-qm', 'x'], origin.path);
      git(['clone', '-q', origin.path, 'work'], dir.path);

      final work = '${dir.path}/work';
      final lock = File('$work/$path');
      lock.writeAsStringSync('${_lock}910000003 indb A3\n');
      expect(
        await checkCatalogIdsKept(baseBranch: 'main', directory: work),
        isEmpty,
      );
      lock.writeAsStringSync('910000001 indb A1\n');
      for (final base in ['main', '']) {
        expect(await checkCatalogIdsKept(baseBranch: base, directory: work), [
          contains('append-only'),
        ]);
      }
      expect(
        await checkCatalogIdsKept(baseBranch: 'missing', directory: work),
        [contains('cannot fetch missing')],
      );
    });
  });
}
