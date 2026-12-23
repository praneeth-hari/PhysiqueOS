// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/home/physiqueos_today_cards.dart';
import 'package:opennutritracker/physiqueos/features/recap/domain/recap_service.dart';
import 'package:opennutritracker/physiqueos/features/recap/presentation/recap_picture.dart';
import 'package:opennutritracker/physiqueos/features/recap/presentation/recap_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:share_plus/share_plus.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';

import '../../../helpers/hive_test_setup.dart';
import '../../fake_path_provider.dart';
import '../../physique_app.dart';
import 'recap_harness.dart';

final _l10n = physiqueStringsFor(const Locale('en'));

class _FakeShare extends SharePlatform with MockPlatformInterfaceMixin {
  final shared = <({String name, Uint8List bytes})>[];
  bool fails = false;

  @override
  Future<ShareResult> share(ShareParams params) async {
    if (fails) throw StateError('No app to share with');
    final file = File(params.files!.single.path);
    shared.add((
      name: file.uri.pathSegments.last,
      bytes: file.readAsBytesSync(),
    ));
    return const ShareResult('', ShareResultStatus.success);
  }
}

void main() {
  late RecapHarness r;
  late _FakeShare share;

  setUpAll(registerHiveAdaptersOnce);

  Future<void> show(
    WidgetTester tester, {
    Future<void> Function()? arrange,
    Widget? home,
    Future<XFile?> Function()? pickPhoto,
    Size size = const Size(420, 1400),
    double textScale = 1,
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    share = _FakeShare();
    await tester.runAsync(() async {
      r = await RecapHarness.create();
      r.h.registerForScreens();
      locator.registerSingleton<RecapService>(r.recaps);
      RecapHarness.setNow(DateTime(2026, 10, 18, 20));
      await arrange?.call();
    });
    addTearDown(() => tester.runAsync(r.h.dispose));
    await tester.pumpWidget(
      physiqueApp(
        home ??
            RecapScreen(
              sharePlus: SharePlus.custom(share),
              pickPhoto: pickPhoto,
            ),
        locale: locale,
        textScale: textScale,
      ),
    );
    await settleStorage(tester);
  }

  Future<void> fill() => r.fillWeek(RecapHarness.monday);

  Future<void> tapShare(WidgetTester tester) async {
    await tester.tap(find.text(_l10n.recapShare));
    for (var i = 0; i < 40; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump();
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      if (button.onPressed != null) break;
    }
    await tester.pump();
  }

  testWidgets('from Today on Sunday to this week\'s recap', (tester) async {
    await show(
      tester,
      arrange: fill,
      home: Scaffold(
        body: Builder(
          builder: (context) =>
              ListView(children: physiqueOSTodayCards(context)),
        ),
      ),
    );
    expect(find.text(_l10n.recapReady), findsOneWidget);
    await tester.tapId('home-recap');
    expect(find.text('12 – 18 October'), findsNWidgets(2));
    expect(find.text(_l10n.recapSoFar), findsOneWidget);
    for (final text in ['5', 'workouts', '4 h 48 min', '8,410']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    await tester.tapId('recap-template-nutrition');
    expect(find.text('2,016'), findsOneWidget);
    // 2000 kcal, and what the workouts burned.
    expect(find.text('Goal 2,329'), findsOneWidget);
  });

  testWidgets('no card on Saturday', (tester) async {
    await show(
      tester,
      arrange: () async {
        await fill();
        RecapHarness.setNow(DateTime(2026, 10, 17, 20));
      },
      home: Scaffold(
        body: Builder(
          builder: (context) =>
              ListView(children: physiqueOSTodayCards(context)),
        ),
      ),
    );
    expect(find.text(_l10n.recapReady), findsNothing);
  });

  testWidgets('starts at the last whole week, and moves by week', (
    tester,
  ) async {
    await show(
      tester,
      arrange: () async {
        await r.fillWeek(DateTime(2026, 10, 5));
        RecapHarness.setNow(DateTime(2026, 10, 14, 13));
      },
    );
    expect(find.text('5 – 11 October'), findsNWidgets(2));
    await tester.tapId('recap-next');
    expect(find.text(_l10n.recapNothing), findsOneWidget);
    expect(find.text(_l10n.recapShare), findsNothing);
    // There is no week after this one.
    await tester.tapId('recap-next');
    expect(find.text('12 – 18 October'), findsOneWidget);
    await tester.tapId('recap-previous');
    await tester.tapId('recap-previous');
    expect(find.text('28 Sep – 4 Oct'), findsOneWidget);
  });

  testWidgets('says which part of the week is missing', (tester) async {
    await show(tester, arrange: () => r.eat(DateTime(2026, 10, 13), 1900));
    expect(find.text(_l10n.recapNoWorkouts), findsOneWidget);
    await tester.tapId('recap-template-nutrition');
    expect(find.text('Nutrition · 1 day logged'), findsOneWidget);
    expect(find.text('of 1 day', findRichText: true), findsNothing);
    await tester.tapId('recap-template-complete');
    expect(find.text(_l10n.progressWeight), findsNothing);
    expect(find.text(_l10n.recapBurned), findsNothing);
  });

  testWidgets('shares every picture as a PNG of the exact size', (
    tester,
  ) async {
    await show(tester, arrange: fill);
    final folder = (await tester.runAsync(useTemporaryAppFolder))!;
    for (final template in RecapTemplate.values) {
      await tester.tapId('recap-template-${template.name}');
      for (final format in RecapFormat.values) {
        await tester.tapId('recap-format-${format.name}');
        await tapShare(tester);
        final picture = share.shared.removeLast();
        expect(
          picture.name,
          'physiqueos-2026-10-12-${template.name}-${format.name}.png',
        );
        final size = await tester.runAsync(() async {
          final codec = await ui.instantiateImageCodec(picture.bytes);
          final image = (await codec.getNextFrame()).image;
          return Size(image.width.toDouble(), image.height.toDouble());
        });
        expect(size, format.size);
      }
    }
    // Only the last one is kept.
    expect(
      Directory('${folder.path}/physiqueos_shared').listSync(),
      hasLength(1),
    );
  });

  testWidgets('says so when sharing fails', (tester) async {
    await show(tester, arrange: fill);
    await tester.runAsync(useTemporaryAppFolder);
    share.fails = true;
    await tapShare(tester);
    expect(find.text(_l10n.recapShareFailed), findsOneWidget);
  });

  testWidgets('the weight can be left out, and photos put in; the picked copy '
      'is deleted', (tester) async {
    late File copy;
    await show(tester, arrange: fill, pickPhoto: () async => XFile(copy.path));
    await tester.runAsync(() async {
      final folder = await useTemporaryAppFolder();
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawColor(Colors.teal, BlendMode.src);
      final image = await recorder.endRecording().toImage(8, 8);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      copy = File('${folder.path}/picked.png')
        ..writeAsBytesSync(png!.buffer.asUint8List());
    });
    await tester.tapId('recap-template-complete');
    expect(find.text(_l10n.progressWeight), findsOneWidget);
    await tester.tapId('recap-weight');
    expect(find.text(_l10n.progressWeight), findsNothing);

    Finder photos() => find.descendant(
      of: find.byType(RecapPicture),
      matching: find.byType(Image),
    );
    expect(photos(), findsNothing);
    await tester.tapId('recap-photo-1');
    await settleStorage(tester);
    expect(photos(), findsOneWidget);
    expect(copy.existsSync(), isFalse);
    await tester.tap(find.byTooltip(_l10n.recapPhotoRemove));
    await tester.pump();
    expect(photos(), findsNothing);
  });

  testWidgets('a file that is no photo is refused', (tester) async {
    late File file;
    await show(tester, arrange: fill, pickPhoto: () async => XFile(file.path));
    await tester.runAsync(() async {
      final folder = await useTemporaryAppFolder();
      file = File('${folder.path}/x.png')..writeAsStringSync('not a photo');
    });
    await tester.tapId('recap-template-complete');
    await tester.tapId('recap-photo-1');
    await settleStorage(tester);
    expect(find.text(_l10n.recapPhotoFailed), findsOneWidget);
  });

  testWidgets('no picture overflows, with much, little or long content', (
    tester,
  ) async {
    await show(tester);
    final recaps = await tester.runAsync(() async {
      final little = r.eat(DateTime(2026, 9, 29), 800);
      await little;
      await r.train('short', DateTime(2026, 9, 30, 8), minutes: 1);
      await fill();
      for (var day = 5; day < 12; day++) {
        await r.eat(DateTime(2026, 10, day), 123456, protein: 12345);
        await r.train('$day', DateTime(2026, 10, day), minutes: 1439);
        await r.logActivity(
          'long $day',
          DateTime(2026, 10, day, 1),
          99999,
          minutes: 1400,
        );
        await r.weigh(DateTime(2026, 10, day), 200.0 + 3 * day);
      }
      return [
        for (final day in [30, 35, 42])
          await r.recaps.weekOf(DateTime(2026, 9, day)),
      ];
    });
    tester.view.physicalSize = const Size(1080, 1920);
    final photo = MemoryImage(Uint8List.fromList(kTransparentImage));
    for (final recap in recaps!) {
      for (final template in RecapTemplate.values) {
        for (final format in RecapFormat.values) {
          for (final photos in [
            <ImageProvider>[],
            [photo],
            [photo, photo],
          ]) {
            await tester.pumpWidget(
              physiqueApp(
                Align(
                  alignment: Alignment.topLeft,
                  child: RecapPicture(
                    recap: recap,
                    template: template,
                    format: format,
                    style: RecapStyle.light,
                    weightUnit: LiftUnit.lb,
                    usesFluidOunces: true,
                    photos: photos,
                  ),
                ),
              ),
            );
            await tester.pump();
            expect(
              tester.takeException(),
              isNull,
              reason: '${recap.monday} $template $format ${photos.length}',
            );
            expect(
              tester.renderObject<RenderBox>(find.byType(RecapPicture)).size,
              format.size,
            );
          }
        }
      }
    }
  });

  for (final (name, locale, scale) in [
    ('twice the text size', const Locale('en'), 2.0),
    ('Arabic', const Locale('ar'), 1.0),
  ]) {
    testWidgets('fits a narrow phone with $name', (tester) async {
      await show(
        tester,
        arrange: fill,
        locale: locale,
        textScale: scale,
        size: const Size(320, 640),
      );
      await tester.tapId('recap-template-complete');
      expect(tester.takeException(), isNull);
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -900),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}

const kTransparentImage = <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
];
