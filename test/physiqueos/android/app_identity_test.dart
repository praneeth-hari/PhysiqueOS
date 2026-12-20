// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/utils/widget/calorie_widget_snapshot.dart';

/// Seams B1, B4 and C1: PhysiqueOS has its own Android app ID and name, so
/// it installs alongside OpenNutriTracker. Only `applicationId` changes:
/// `namespace`, the Kotlin package and the manifests' `package` stay
/// upstream's (plan D1, R1).
void main() {
  const appId = 'com.praneethhari.physiqueos';
  const upstreamPackage = 'com.opennutritracker.ont.opennutritracker';

  String read(String path) => File(path).readAsStringSync();

  String? appName(String path) => RegExp(
    r'<string name="app_name">([^<]*)</string>',
  ).firstMatch(read(path))?.group(1);

  group('build.gradle', () {
    final gradle = read('android/app/build.gradle');

    test('sets the PhysiqueOS application ID once', () {
      final ids = RegExp(
        r'''^\s*applicationId\s+["']([^"']+)["']''',
        multiLine: true,
      ).allMatches(gradle).map((m) => m.group(1)).toList();
      expect(ids, [appId]);
    });

    test('keeps the upstream namespace', () {
      expect(gradle, contains('namespace "$upstreamPackage"'));
    });

    test('keeps the develop flavor suffix', () {
      expect(gradle, contains('applicationIdSuffix ".develop"'));
    });
  });

  test('the manifests keep the upstream package attribute', () {
    final manifests = Directory('android/app/src')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('AndroidManifest.xml'))
        .toList();
    expect(manifests, isNotEmpty);
    final package = RegExp(r'''\bpackage\s*=\s*["']([^"']+)["']''');
    for (final f in manifests) {
      for (final m in package.allMatches(f.readAsStringSync())) {
        expect(m.group(1), upstreamPackage, reason: f.path);
      }
    }
  });

  test('the widget provider stays in the upstream Kotlin package', () {
    final dir = upstreamPackage.replaceAll('.', '/');
    final provider = File(
      'android/app/src/main/kotlin/$dir/CalorieWidgetProvider.kt',
    );
    expect(provider.existsSync(), isTrue);
    expect(provider.readAsStringSync(), contains('package $upstreamPackage'));
    expect(
      CalorieWidgetSnapshot.androidWidgetQualifiedName,
      '$upstreamPackage.CalorieWidgetProvider',
    );
  });

  test('fastlane uses the PhysiqueOS application ID', () {
    expect(
      read('android/fastlane/Appfile'),
      contains("package_name('$appId')"),
    );
  });

  test('the app is named PhysiqueOS, and PhysiqueOS Develop for develop', () {
    expect(
      appName('android/app/src/main/res/values/strings.xml'),
      'PhysiqueOS',
    );
    expect(
      appName('android/app/src/develop/res/values/strings.xml'),
      'PhysiqueOS Develop',
    );
  });
}
