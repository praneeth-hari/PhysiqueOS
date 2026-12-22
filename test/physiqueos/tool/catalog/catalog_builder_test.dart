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
import '../../../../tool/physiqueos/catalog/usda_source.dart';

// Every food and value here is made up; none is from USDA.

List<int> _zip(Map<String, String> tables) {
  final archive = Archive();
  for (final MapEntry(key: name, value: text) in tables.entries) {
    final bytes = utf8.encode(text);
    archive.addFile(ArchiveFile('release/$name', bytes.length, bytes));
  }
  return ZipEncoder().encode(archive);
}

/// `food_nutrient.csv`: food code → nutrient → amount.
String _values(Map<String, Map<String, num>> foods) => [
  'id,fdc_id,nutrient_id,amount',
  for (final MapEntry(key: code, value: values) in foods.entries)
    for (final MapEntry(:key, :value) in values.entries) '1,$code,$key,$value',
].join('\n');

/// Shaped like the survey release: nutrients by number, whole portion labels,
/// and ingredients.
final _survey = _zip({
  'food.csv': '''
"fdc_id","data_type","description"
"1","survey_fndds_food","Test bread, ""flat"""
"2","survey_fndds_food","Test curry"
"3","survey_fndds_food","Test sauce"
"4","survey_fndds_food","Test soup"
"5","survey_fndds_food","Test beans, with coconut milk"
''',
  'survey_fndds_food.csv': '''
fdc_id,food_code
1,11111111
2,22222222
3,33333333
''',
  'input_food.csv': '''
fdc_id,sr_code,sr_description
1,20080,"Flour, whole wheat"
2,11282,"Onions, raw"
2,33333333,Test sauce
3,1001,"Butter, stick"
5,12118,"Nuts, coconut milk"
''',
  'nutrient.csv': 'id,name,nutrient_nbr\n1008,Energy,208\n',
  'food_nutrient.csv': _values({
    '1': {'208': 200, '203': 7, '205': 34, '204': 4, '606': 1.23456, '999': 9},
    '2': {'208': 100, '203': 6, '205': 14, '204': 2},
    '4': {'208': 90, '203': 1, '205': 2, '204': 1},
    '5': {'208': 100, '203': 6, '205': 14, '204': 2},
  }),
  'food_portion.csv': '''
fdc_id,seq_num,amount,measure_unit_id,portion_description,modifier,gram_weight
1,3,,9999,"1 large (8"")",1,52
1,1,,9999,1 small,1,27
1,2,,9999,1 medium,1,40
1,4,,9999,Quantity not specified,1,40
1,5,,9999,1 surface inch,1,1
1,6,,9999,1 fl oz,1,28.35
2,1,,9999,"1 cup, NS as to form",1,240
''',
});

/// Shaped like SR Legacy: nutrients by id, and portions in parts.
final _legacy = _zip({
  'food.csv': 'fdc_id,data_type,description\n7,sr_legacy_food,"Test, raw"\n',
  'nutrient.csv': '''
id,name,nutrient_nbr
1008,Energy,208
1003,Protein,203
1005,Carbohydrate,205
1004,Fat,204
''',
  'food_nutrient.csv': _values({
    '7': {'1008': 350, '1003': 24, '1005': 62, '1004': 1},
  }),
  'measure_unit.csv': 'id,name\n1000,cup\n9999,undetermined\n',
  'food_portion.csv': '''
fdc_id,seq_num,amount,measure_unit_id,portion_description,modifier,gram_weight
7,1,1.0,1000,,,192
7,2,0.5,1000,,sliced,90
7,3,3.0,9999,,pods,30
''',
});

Map<String, dynamic> _pick(
  String code,
  String usda,
  String name, {
  String source = 'fdc_survey',
  String? serving,
}) => {
  'source': source,
  'code': code,
  'usda': usda,
  'name': name,
  'state': 'cooked',
  'serving': ?serving,
};

final _bread = _pick('1', 'Test bread, "flat"', 'Test  roti');
final _curry = _pick('2', 'Test curry', 'Test dal (plain)');
final _raw = _pick('7', 'Test, raw', 'Test raw', source: 'fdc_sr_legacy');

const _release = {
  'name': 'Test source',
  'version': 'test-1',
  'release': 'Test release 1',
  'url': 'https://example.com',
  'attribution': 'Somebody',
  'changes': 'Rounded',
  'licence': 'CC0 1.0',
  'licence_url': 'https://example.com/licence',
  'permission': 'Test',
};

CatalogBuild _build({
  List<Map<String, dynamic>>? selection,
  String lock = '# header\n',
  List<List<String>> searchWords = const [],
}) => buildCatalog(
  release: _release,
  foods: readUsda({
    'fdc_survey': _survey,
    'fdc_sr_legacy': _legacy,
  }, selection ?? [_bread, _curry, _raw]),
  searchWords: searchWords,
  lock: lock,
);

Map<String, dynamic> _food(CatalogBuild build, String code) =>
    (build.catalog['foods'] as List).cast<Map<String, dynamic>>().singleWhere(
      (f) => f['source_code'] == code,
    );

Matcher _fails(String text) => throwsA(
  isA<FormatException>().having((e) => e.message, 'message', contains(text)),
);

void main() {
  test('reads quotes, commas, line breaks and gaps from a CSV', () {
    expect(readCsv('a,b,c\r\n"x, ""y""\nz",,1.5\r\n"","2",'), [
      {'a': 'x, "y"\nz', 'b': '', 'c': '1.5'},
      {'a': '', 'b': '2', 'c': ''},
    ]);
  });

  group('building from USDA', () {
    test('takes the values, state, name and portions of a survey food', () {
      final build = _build();
      final bread = _food(build, '1');
      expect(bread['source'], 'fdc_survey');
      expect(bread['name'], 'Test roti');
      expect(bread['state'], 'cooked');
      expect(bread['energy_kcal_100'], 200);
      expect(bread['saturated_fat_100'], 1.235);
      // The usual amount first, then USDA's order; no areas or ounces.
      expect(bread['serving_size'], '1 medium');
      expect(bread['serving_gram_weight'], 40);
      expect(bread['portions'], [
        {'label': '1 medium', 'gram_weight': 40},
        {'label': '1 small', 'gram_weight': 27},
        {'label': '1 large (8")', 'gram_weight': 52},
      ]);
      expect(_food(build, '2')['serving_size'], '1 cup');
      expect(checkCatalog(jsonEncode(build.catalog), build.lock), isEmpty);
    });

    test('takes nutrient ids and portions in parts from SR Legacy', () {
      final raw = _food(_build(), '7');
      expect(raw['proteins_100'], 24);
      expect(raw['portions'], [
        {'label': '1 cup', 'gram_weight': 192},
        {'label': '1/2 cup sliced', 'gram_weight': 90},
        {'label': '3 pods', 'gram_weight': 30},
      ]);
    });

    test('finds dairy in an ingredient of an ingredient', () {
      final build = _build(
        selection: [
          _bread,
          _curry,
          _pick('5', 'Test beans, with coconut milk', 'Test beans'),
        ],
      );
      expect(_food(build, '1')['dairy'], false);
      expect(_food(build, '2')['dairy'], true);
      expect(_food(build, '5')['dairy'], false);
    });

    test('a chosen serving comes first, and must exist', () {
      Map<String, dynamic> bread(String serving) =>
          _pick('1', 'Test bread, "flat"', 'Test roti', serving: serving);
      final build = _build(selection: [bread('1 small')]);
      expect(_food(build, '1')['serving_gram_weight'], 27);
      expect(_food(build, '1')['portions'], hasLength(3));
      expect(
        () => _build(selection: [bread('1 huge')]),
        _fails('has no portion "1 huge"'),
      );
    });

    test('refuses a code that is another food, or comes twice', () {
      expect(
        () => _build(selection: [_pick('2', 'Test bread', 'Test')]),
        _fails('fdc_survey 2 is "Test curry", not "Test bread"'),
      );
      expect(
        () => _build(selection: [_pick('99', 'Test', 'Test')]),
        _fails('fdc_survey 99'),
      );
      expect(
        () => _build(selection: [_pick('1', 'Test', 'Test', source: 'x')]),
        _fails('no release for x'),
      );
      expect(
        () => _build(selection: [_bread, _bread]),
        _fails('selected twice'),
      );
    });

    test('refuses values that cannot be right', () {
      expect(
        () => _build(selection: [_pick('4', 'Test soup', 'Test soup')]),
        _fails('has energy that does not match its macros'),
      );
      expect(
        () => _build(selection: [_pick('3', 'Test sauce', 'Test sauce')]),
        _fails('has no energy_kcal_100'),
      );
    });
  });

  group('ids', () {
    test('a rebuild keeps every id, and new foods come after the last', () {
      final first = _build(selection: [_curry, _raw]);
      expect(
        first.lock,
        '# header\n910000001 fdc_survey 2\n910000002 fdc_sr_legacy 7\n',
      );
      final second = _build(lock: first.lock);
      expect(second.lock, '${first.lock}910000003 fdc_survey 1\n');
      expect(_food(second, '2')['food_id'], 910000001);
      expect(_food(second, '1')['food_id'], 910000003);
      expect(_build(lock: second.lock).lock, second.lock);
    });

    test('a food that leaves the catalog keeps its id reserved', () {
      final first = _build();
      expect(_build(lock: first.lock, selection: [_raw]).lock, first.lock);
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
      expect(found.map((f) => f.sourceCode), ['2'], reason: query);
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
      File('${download.path}/survey.zip').writeAsBytesSync(_survey);
      File('${download.path}/legacy.zip').writeAsBytesSync(_legacy);
      File(
        '${root.path}/assets/physiqueos/catalog/$lockFile',
      ).writeAsStringSync('# header\n');
      for (final (name, content) in [
        ('foods.json', jsonEncode([_bread, _curry, _raw])),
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
              'fdc_survey': {
                'name': 'survey.zip',
                'sha256': '${sha256.convert(_survey)}',
              },
              'fdc_sr_legacy': {
                'name': 'legacy.zip',
                'sha256': '${sha256.convert(_legacy)}',
              },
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
      expect(OfflineCatalog.parse(json).source['licence'], 'CC0 1.0');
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
      File('${download.path}/survey.zip').writeAsBytesSync([..._survey, 0]);
      expect(
        () => run(['--from', download.path, '--publish'], root),
        refuses('survey.zip is not the pinned release'),
      );
    });
  });
}
