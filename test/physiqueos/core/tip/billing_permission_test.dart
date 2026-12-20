// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Seam B3a: the Play `BILLING` permission comes from the billing library
/// that `in_app_purchase_android` depends on, not from the app's manifest,
/// so the app has to remove it explicitly. The tip jar is off (NoopTipStore).
void main() {
  final usesPermission = RegExp(r'<uses-permission\b[^>]*?/?>', dotAll: true);
  final billing = RegExp(
    r'''\bandroid:name\s*=\s*["']com\.android\.vending\.BILLING["']''',
  );
  final nodeRemove = RegExp(r'''\btools:node\s*=\s*["']remove["']''');

  /// BILLING elements in [xml]: (kept, removed).
  (int, int) billingIn(String xml) {
    var kept = 0;
    var removed = 0;
    for (final m in usesPermission.allMatches(xml)) {
      final element = m.group(0)!;
      if (!billing.hasMatch(element)) continue;
      nodeRemove.hasMatch(element) ? removed++ : kept++;
    }
    return (kept, removed);
  }

  test('the app manifest removes BILLING and declares the tools namespace', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();

    expect(
      manifest,
      contains('xmlns:tools="http://schemas.android.com/tools"'),
    );
    expect(billingIn(manifest), (0, 1));
  });

  test('no flavor or build-type manifest adds BILLING back', () {
    final manifests = Directory('android/app/src')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('AndroidManifest.xml'))
        .where((f) => !f.path.endsWith('src/main/AndroidManifest.xml'));
    for (final manifest in manifests) {
      expect(
        billingIn(manifest.readAsStringSync()).$1,
        0,
        reason: manifest.path,
      );
    }
  });

  test('the merged manifest Gradle produced has no BILLING', () {
    final merged =
        [
              'build/app/intermediates/merged_manifest',
              'build/app/intermediates/merged_manifests',
            ]
            .map(Directory.new)
            .where((d) => d.existsSync())
            .expand((d) => d.listSync(recursive: true))
            .whereType<File>()
            .where((f) => f.path.endsWith('AndroidManifest.xml'))
            .toList();
    if (merged.isEmpty) {
      markTestSkipped(
        'No merged manifest under build/ — run '
        '`flutter build apk --debug --flavor develop` to exercise this. '
        'The source-manifest checks above still ran.',
      );
      return;
    }
    for (final manifest in merged) {
      expect(
        manifest.readAsStringSync(),
        isNot(contains('com.android.vending.BILLING')),
        reason: manifest.path,
      );
    }
  });
}
