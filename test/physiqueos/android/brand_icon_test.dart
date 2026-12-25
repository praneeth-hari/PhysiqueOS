// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Seam B4: the launcher and Android 12+ splash icons are the PhysiqueOS "P".
void main() {
  const res = 'android/app/src/main/res';

  String read(String path) => File(path).readAsStringSync();

  List<String> pathData(String xml) => RegExp(
    r'(?:android:pathData|\bd)="([^"]+)"',
  ).allMatches(xml).map((m) => m.group(1)!).toList();

  test('the manifest uses the PhysiqueOS launcher icon', () {
    final manifest = read('android/app/src/main/AndroidManifest.xml');
    expect(manifest, contains('android:icon="@mipmap/ic_launcher_physiqueos"'));
    expect(manifest, isNot(contains('@mipmap/ic_launcher"')));
  });

  test('the adaptive icon is the symbol on ink, with a themed layer', () {
    final icon = read('$res/mipmap-anydpi-v26/ic_launcher_physiqueos.xml');
    expect(
      icon,
      contains('<background android:drawable="@color/physiqueos_ink"'),
    );
    expect(
      icon,
      contains('<foreground android:drawable="@drawable/ic_physiqueos_symbol"'),
    );
    expect(
      icon,
      contains('<monochrome android:drawable="@drawable/ic_physiqueos_symbol"'),
    );
  });

  test('the brand colours match the brand board', () {
    final colors = read('$res/values/physiqueos_colors.xml');
    expect(colors, contains('<color name="physiqueos_ink">#0E1012</color>'));
    expect(colors, contains('<color name="physiqueos_lime">#C6FF00</color>'));
  });

  test('the Android symbol draws the master SVG paths', () {
    final master = pathData(
      read('assets/physiqueos/brand/physiqueos_symbol.svg'),
    );
    expect(master, hasLength(2));
    expect(pathData(read('$res/drawable/ic_physiqueos_symbol.xml')), master);
  });

  test('the symbol fits inside the 66dp safe zone of the 108dp canvas', () {
    final xml = read('$res/drawable/ic_physiqueos_symbol.xml');
    double attr(String name) => double.parse(
      RegExp('android:$name="([^"]+)"').firstMatch(xml)!.group(1)!,
    );
    final scale = attr('scaleX');
    expect(attr('scaleY'), scale);
    final dx = attr('translateX');
    final dy = attr('translateY');
    final points = RegExp(
      r'(-?[\d.]+),(-?[\d.]+)',
    ).allMatches(pathData(xml).join(' '));
    expect(points, isNotEmpty);
    for (final p in points) {
      final x = dx + double.parse(p.group(1)!) * scale - 54;
      final y = dy + double.parse(p.group(2)!) * scale - 54;
      expect(x * x + y * y, lessThanOrEqualTo(33 * 33), reason: p.group(0));
    }
  });

  test('the window behind the app is black, also on a light phone', () {
    for (final dir in [
      'values',
      'values-night',
      'values-v31',
      'values-night-v31',
    ]) {
      final styles = read('$res/$dir/styles.xml');
      for (final name in ['LaunchTheme', 'NormalTheme']) {
        expect(
          styles,
          contains(
            '<style name="$name" '
            'parent="@android:style/Theme.Black.NoTitleBar">',
          ),
          reason: dir,
        );
      }
    }
  });

  for (final dir in ['values-v31', 'values-night-v31']) {
    test('the $dir splash shows the symbol on an ink circle', () {
      final styles = read('$res/$dir/styles.xml');
      expect(
        styles,
        contains(
          '<item name="android:windowSplashScreenAnimatedIcon">'
          '@drawable/ic_physiqueos_symbol</item>',
        ),
      );
      expect(
        styles,
        contains(
          '<item name="android:windowSplashScreenIconBackgroundColor">'
          '@color/physiqueos_ink</item>',
        ),
      );
    });
  }
}
