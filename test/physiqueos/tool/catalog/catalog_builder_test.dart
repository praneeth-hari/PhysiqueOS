// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/physiqueos/features/indian_food/data/offline_catalog_food_data_source.dart';

import '../../../../tool/physiqueos/catalog/build_catalog.dart';
import '../../../../tool/physiqueos/catalog/catalog_builder.dart';
import '../../../../tool/physiqueos/catalog/catalog_checks.dart';
import '../../../../tool/physiqueos/catalog/indb_source.dart';
import '../../../../tool/physiqueos/catalog/xlsx.dart';

// Every food and value here is made up; none is from INDB.

/// A workbook with [rows] on its first sheet. Text goes to the shared
/// strings, as in INDB's files.
List<int> _xlsx(List<List<Object?>> rows) {
  final strings = <String>[];
  String escape(String s) => const HtmlEscape().convert(s);
  final sheet = StringBuffer('<worksheet xmlns="x"><sheetData>');
  for (final (r, row) in rows.indexed) {
    sheet.write('<row r="${r + 1}">');
    for (final (c, value) in row.indexed) {
      if (value == null) continue;
      final ref = '${String.fromCharCode(65 + c)}${r + 1}';
      if (value is num) {
        sheet.write('<c r="$ref"><v>$value</v></c>');
      } else {
        strings.add('$value');
        sheet.write('<c r="$ref" t="s"><v>${strings.length - 1}</v></c>');
      }
    }
    sheet.write('</row>');
  }
  sheet.write('</sheetData></worksheet>');
  final shared =
      '<sst xmlns="x">'
      '${strings.map((s) => '<si><t>${escape(s)}</t></si>').join()}</sst>';
  final archive = Archive();
  for (final (name, content) in [
    ('xl/sharedStrings.xml', shared),
    ('xl/worksheets/sheet1.xml', '$sheet'),
  ]) {
    final bytes = utf8.encode(content);
    archive.addFile(ArchiveFile(name, bytes.length, bytes));
  }
  return ZipEncoder().encode(archive);
}

const _foodHeader = [
  'food_code',
  'food_name',
  'energy_kcal',
  'protein_g',
  'carb_g',
  'fat_g',
  'sfa_mg',
  'servings_unit',
  'unit_serving_energy_kcal',
];
const _recipeHeader = [
  'recipe_code',
  'ingredient_name_org',
  'food_code',
  'food_name',
  'amount',
  'unit',
];

final _foods = _xlsx([
  _foodHeader,
  ['T2', 'Test dal  (Plain & simple )', 100, 6, 14, 2, 500, 'katori', 150],
  ['T1', 'Test roti', 200, 7, 34, 4, 900, 'roti', 80],
  ['T3', 'Test samosa', 300, 5, 30, 18, 900, 'samosa', 300],
  ['T4', 'Test soup', 90, 1, 2, 1, 10, 'bowl', 90],
  ['T5', 'Test sweet', 200, 7, 34, 4, 900, 'piece', 700],
]);
final _recipes = _xlsx([
  _recipeHeader,
  ['T1', 'Atta', 'A1', 'Wheat flour', 100, 'g'],
  ['T1', 'Fat', 'T9', 'Ghee', 1, 'tsp'],
  ['T2', 'Dal', 'B1', 'Lentils', 50, 'g'],
  ['T2', 'Coconut milk', 'H1', 'Coconut milk', 50, 'ml'],
  ['T2', 'Oil', 'T1', 'Oil', 1, 'tbsp'],
  ['T3', 'Oil', 'T1', 'Oil', 1, 'cup'],
  ['T4', 'Water', 'K1', 'Water', 900, 'ml'],
  ['T5', 'Milk', 'L1', 'Milk', 900, 'ml'],
]);

const _release = {
  'source': 'indb',
  'name': 'Test source',
  'version': 'test-1',
  'release': 'Test release 1',
  'url': 'https://example.com',
  'attribution': 'Somebody',
  'changes': 'Rounded',
  'licence': 'CC BY 4.0',
  'licence_url': 'https://example.com/licence',
  'permission': 'Test',
};

CatalogBuild _build({
  Map<String, dynamic> curation = const {},
  String lock = '# header\n',
  List<List<String>> searchWords = const [],
}) => buildCatalog(
  release: _release,
  foods: readIndb(readXlsx(_foods), readXlsx(_recipes)),
  curation: curation,
  searchWords: searchWords,
  lock: lock,
);

Map<String, dynamic> _food(CatalogBuild build, String code) =>
    (build.catalog['foods'] as List).cast<Map<String, dynamic>>().singleWhere(
      (f) => f['source_code'] == code,
    );

void main() {
  test('reads text, numbers and gaps from a workbook', () {
    expect(
      readXlsx(
        _xlsx([
          ['a', 'b', 'c'],
          ['x & y', null, 1.5],
          [null, null, null],
        ]),
      ),
      [
        {'a': 'x & y', 'c': '1.5'},
      ],
    );
  });

  group('building from INDB', () {
    test('keeps sound foods with units, dairy, state and portion', () {
      final build = _build();
      final dal = _food(build, 'T2');
      expect(dal['name'], 'Test dal (Plain & simple)');
      expect(dal['state'], 'prepared');
      // Coconut milk is not dairy; ghee is.
      expect(dal['dairy'], false);
      expect(_food(build, 'T1')['dairy'], true);
      // Milligrams of saturated fat become grams.
      expect(dal['saturated_fat_100'], 0.5);
      // 150 kcal a serving at 100 kcal per 100 g.
      expect(dal['serving_size'], '1 katori');
      expect(dal['serving_gram_weight'], 150);
      expect(dal['portions'], [
        {'label': '1 katori', 'gram_weight': 150},
      ]);
      expect(checkCatalog(jsonEncode(build.catalog), build.lock), isEmpty);
    });

    test('leaves out frying oil and energy that does not add up', () {
      expect(_build().leftOut, {
        'T3': 'counts frying oil as eaten',
        'T4': 'has energy that does not match its macros',
      });
    });

    test('drops a "piece" that is a whole serving', () {
      expect(_food(_build(), 'T5')['portions'], isEmpty);
      expect(_food(_build(), 'T5'), isNot(contains('serving_gram_weight')));
    });

    test('curation excludes, includes and renames; a typo fails', () {
      final build = _build(
        curation: {
          'T1': {'exclude': 'made of dust'},
          'T3': {'include': 'checked'},
          'T2': {
            'name': 'Better dal',
            'aliases': ['varan'],
          },
        },
      );
      expect(build.leftOut['T1'], 'made of dust');
      expect(_food(build, 'T3')['name'], 'Test samosa');
      expect(_food(build, 'T2')['name'], 'Better dal');
      expect(_food(build, 'T2')['aliases'], ['varan']);
      expect(
        () => _build(
          curation: {
            'T99': {'exclude': 'x'},
          },
        ),
        throwsFormatException,
      );
    });
  });

  group('ids', () {
    test('a rebuild keeps every id, and new foods come after the last', () {
      final first = _build(
        curation: {
          'T1': {'exclude': 'not yet'},
        },
      );
      expect(first.lock, startsWith('# header\n910000001 indb T2\n'));
      final second = _build(lock: first.lock);
      expect(second.lock, startsWith(first.lock));
      expect(_food(second, 'T2')['food_id'], 910000001);
      expect(_food(second, 'T1')['food_id'], 910000003);
      expect(_build(lock: second.lock).lock, second.lock);
    });

    test('a food that leaves the catalog keeps its id reserved', () {
      final first = _build();
      final without = _build(
        lock: first.lock,
        curation: {
          'T5': {'exclude': 'gone'},
        },
      );
      expect(without.lock, first.lock);
    });
  });

  test('other spellings match, alone and mixed', () async {
    final build = _build(
      searchWords: [
        ['dal', 'daal'],
        ['plain', 'sada'],
      ],
    );
    final source = OfflineCatalogFoodDataSource(
      loadCatalog: () async => jsonEncode(build.catalog),
    );
    for (final query in ['dal', 'daal', 'test daal', 'sada dal', 'sada daal']) {
      final found = await source.fetchSearchWordResults(query);
      expect(found.map((f) => f.sourceCode), ['T2'], reason: query);
    }
  });

  group('the tool', () {
    late Directory root;
    late Directory download;
    late Directory preview;

    setUp(() {
      root = Directory.systemTemp.createTempSync('catalog_repo');
      download = Directory.systemTemp.createTempSync('catalog_download');
      preview = Directory.systemTemp.createTempSync('catalog_preview');
      for (final path in [
        'tool/physiqueos/catalog',
        'assets/physiqueos/catalog',
      ]) {
        Directory('${root.path}/$path').createSync(recursive: true);
      }
      File('${download.path}/INDB.xlsx').writeAsBytesSync(_foods);
      File('${download.path}/recipes.xlsx').writeAsBytesSync(_recipes);
      File(
        '${root.path}/assets/physiqueos/catalog/$lockFile',
      ).writeAsStringSync('# header\n');
      for (final (name, content) in [
        ('curation.json', '{}'),
        ('search_words.json', '[]'),
      ]) {
        File(
          '${root.path}/tool/physiqueos/catalog/$name',
        ).writeAsStringSync(content);
      }
    });

    tearDown(() {
      for (final dir in [root, download, preview]) {
        dir.deleteSync(recursive: true);
      }
    });

    void release([Map<String, Object?> changes = const {}]) =>
        File(
          '${root.path}/tool/physiqueos/catalog/release.json',
        ).writeAsStringSync(
          jsonEncode({
            ..._release,
            'files': {
              'INDB.xlsx': '${sha256.convert(_foods)}',
              'recipes.xlsx': '${sha256.convert(_recipes)}',
            },
            ...changes,
          }),
        );

    final published = 'assets/physiqueos/catalog/$catalogFile';

    Matcher refuses(String text) => throwsA(
      isA<CatalogToolException>().having(
        (e) => e.message,
        'message',
        contains(text),
      ),
    );

    test('publishes a catalog the app can read once the licence is stated', () {
      release();
      run(['--from', download.path, '--publish'], root);
      final json = File('${root.path}/$published').readAsStringSync();
      expect(OfflineCatalog.parse(json).foods, hasLength(3));
      expect(OfflineCatalog.parse(json).source['licence'], 'CC BY 4.0');
    });

    test('refuses to publish without a licence, but still previews', () {
      release({'licence': null, 'permission': ' '});
      expect(
        () => run(['--from', download.path, '--publish'], root),
        refuses('licence, permission'),
      );
      expect(File('${root.path}/$published').existsSync(), isFalse);

      final summary = run([
        '--from',
        download.path,
        '--preview',
        preview.path,
      ], root);
      expect(summary, contains('Not publishable yet'));
      expect(File('${preview.path}/$catalogFile').existsSync(), isTrue);
    });

    test('refuses a preview inside the repository', () {
      release();
      expect(
        () => run([
          '--from',
          download.path,
          '--preview',
          '${root.path}/build/preview',
        ], root),
        refuses('outside the repository'),
      );
    });

    test('refuses files that are not the pinned release', () {
      release();
      File('${download.path}/INDB.xlsx').writeAsBytesSync([..._foods, 0]);
      expect(
        () => run(['--from', download.path, '--publish'], root),
        refuses('INDB.xlsx is not the pinned release'),
      );
    });
  });
}
