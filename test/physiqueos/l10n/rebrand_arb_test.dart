// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../../tool/physiqueos/rebrand_arb.dart';

/// Seam B6: every user-facing string says PhysiqueOS, in every language.
/// After an upstream sync brings the old name back, this fails until
/// `dart run tool/physiqueos/rebrand_arb.dart` is run again.
void main() {
  final files = arbFiles(Directory('lib/l10n'));

  test('there are ARB files to check', () {
    expect(files.length, greaterThanOrEqualTo(16));
  });

  for (final file in files) {
    final name = file.uri.pathSegments.last;

    test('$name is rebranded (the script would change nothing)', () {
      final text = file.readAsStringSync();
      expect(rebrandArb(text), text);
    });

    test('$name has no user-facing "OpenNutriTracker"', () {
      final arb = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      final leftovers = [
        for (final e in arb.entries)
          if (!e.key.startsWith('@') &&
              e.value is String &&
              (e.value as String).contains(upstreamName))
            e.key,
      ];
      expect(leftovers, isEmpty);
      if (arb.containsKey('appTitle')) {
        expect(arb['appTitle'], physiqueOSName);
      }
    });
  }

  group('rebrandArb', () {
    const before = '''
{
  "@@locale": "en",
  "appTitle": "OpenNutriTracker",
  "@appTitle": {
    "description": "OpenNutriTracker's name"
  },
  "OpenNutriTrackerKey": "Use OpenNutriTracker and OpenNutriTracker again",
  "other": "unchanged"
}
''';

    test('replaces the name in top-level values only', () {
      final after = rebrandArb(before);
      expect(after, contains('"appTitle": "PhysiqueOS",'));
      expect(
        after,
        contains(
          '"OpenNutriTrackerKey": "Use PhysiqueOS and PhysiqueOS again",',
        ),
      );
      // Keys and @-metadata are not user-facing and stay as they are.
      expect(after, contains('"description": "OpenNutriTracker\'s name"'));
      expect(after, contains('"other": "unchanged"'));
      expect(jsonDecode(after), isA<Map<String, dynamic>>());
    });

    test('is idempotent', () {
      final once = rebrandArb(before);
      expect(rebrandArb(once), once);
    });
  });
}
