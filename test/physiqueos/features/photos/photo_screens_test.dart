// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/photo_files.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/photo_repository.dart';
import 'package:opennutritracker/physiqueos/features/photos/domain/progress_photo.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/compare_photos_screen.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/photo_screen.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/photo_widgets.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/photos_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';
import 'package:share_plus/share_plus.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';

import '../../../helpers/hive_test_setup.dart';
import '../../fake_path_provider.dart';
import '../../physique_app.dart';
import '../targets/goal_harness.dart';

final _l10n = physiqueStringsFor(const Locale('en'));

class _FakeShare extends SharePlatform {
  final shared = <String>[];

  @override
  Future<ShareResult> share(ShareParams params) async {
    final file = params.files!.single;
    expect(await File(file.path).exists(), isTrue);
    shared.add(file.path.split('/').last);
    return const ShareResult('', ShareResultStatus.success);
  }
}

/// A plain picture of one color.
Future<File> _picture(Directory folder, String name, Color color) async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawColor(color, BlendMode.src);
  final image = await recorder.endRecording().toImage(30, 40);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return File('${folder.path}/$name.png')
    ..writeAsBytesSync(data!.buffer.asUint8List());
}

void main() {
  late GoalHarness h;
  late PhotoRepository photos;
  late Directory folder;

  setUpAll(registerHiveAdaptersOnce);

  Future<void> show(
    WidgetTester tester,
    Widget Function(PhotoAlbum album) page, {
    List<(DateTime, PhotoAngle)> taken = const [],
    Size size = const Size(420, 2400),
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late PhotoAlbum album;
    await tester.runAsync(() async {
      folder = await useTemporaryAppFolder();
      h = await GoalHarness.create(physiqueOS: true);
      h.registerForScreens();
      photos = PhotoRepository(
        h.store,
        PhotoFiles(encode: (path) => File(path).readAsBytes()),
      );
      locator
        ..registerSingleton<HiveDBProvider>(h.db)
        ..registerSingleton(photos);
      final picture = await _picture(folder, 'any', Colors.teal);
      for (final (index, (day, angle)) in taken.indexed) {
        await photos.add(
          ProgressPhoto(id: 'photo$index', day: day, angle: angle),
          picture.path,
        );
      }
      album = await photos.getAlbum();
    });
    addTearDown(() => tester.runAsync(h.dispose));
    await tester.pumpWidget(physiqueApp(page(album), textScale: textScale));
    await settleStorage(tester);
  }

  /// Writing a file takes more turns than the store alone.
  Future<void> settleFiles(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await settleStorage(tester);
    }
  }

  Future<List<ProgressPhoto>> stored(WidgetTester tester) async {
    await settleFiles(tester);
    // Inside runAsync it would wait forever for an app that still holds the
    // store, as on a busy computer: the app only goes on when it is pumped.
    PhotoAlbum? album;
    unawaited(photos.getAlbum().then((read) => album = read));
    for (var i = 0; i < 200 && album == null; i++) {
      await settleStorage(tester);
    }
    return album!.photos;
  }

  final september = DateTime(2026, 9, 14);
  final october = DateTime(2026, 10, 14);

  testWidgets('a photo is added with its angle, and the copy goes', (
    tester,
  ) async {
    late File picked;
    ImageSource? asked;
    await show(
      tester,
      (_) => PhotosScreen(
        pick: (source) async {
          asked = source;
          return XFile(picked.path);
        },
      ),
    );
    await tester.runAsync(
      () async => picked = await _picture(folder, 'picked', Colors.red),
    );
    expect(find.text(_l10n.photosEmpty), findsOneWidget);
    expect(find.text(_l10n.photosPrivate), findsOneWidget);
    await tester.tapId('photos-add');
    await tester.tapId('photos-camera');
    await settleFiles(tester);
    expect(asked, ImageSource.camera);
    await tester.tapId('photo-angle-side');
    await tester.tapId('photo-save');

    final [photo] = await stored(tester);
    expect(photo.angle, PhotoAngle.side);
    expect(photo.day, october);
    expect(picked.existsSync(), isFalse);
    expect(find.text('October 2026'), findsOneWidget);
    expect(find.byType(PhotoTile), findsOneWidget);
  });

  testWidgets('leaving without saving keeps nothing', (tester) async {
    late File picked;
    await show(
      tester,
      (_) => PhotosScreen(pick: (_) async => XFile(picked.path)),
    );
    await tester.runAsync(
      () async => picked = await _picture(folder, 'picked', Colors.red),
    );
    await tester.tapId('photos-add');
    await tester.tapId('photos-gallery');
    await settleFiles(tester);
    await tester.pageBack();
    await settleStorage(tester);
    // It could not be taken again.
    await tester.tapId('physique-confirm-discard');
    expect(await stored(tester), isEmpty);
    expect(picked.existsSync(), isFalse);
  });

  /// How large the picture of [photo] is.
  Future<Size> sizeOf(WidgetTester tester, ProgressPhoto photo) async =>
      (await tester.runAsync(() async {
        final album = await photos.getAlbum();
        final image = (await (await ui.instantiateImageCodec(
          await album.fileOf(photo).readAsBytes(),
        )).getNextFrame()).image;
        return Size(image.width.toDouble(), image.height.toDouble());
      }))!;

  testWidgets('a photo is cut to the part in the window, turned, or kept as it '
      'was', (tester) async {
    await show(
      tester,
      (album) => PhotoScreen(album: album, photo: album.photos.single),
      taken: [(october, PhotoAngle.side)],
    );
    final before = (await stored(tester)).single;
    expect(await sizeOf(tester, before), const Size(30, 40));

    Future<void> adjust() async {
      await tester.tapId('photo-adjust');
      await settleFiles(tester);
      expect(find.text(_l10n.photoAdjustHelp), findsOneWidget);
    }

    await tester.tapId('photo-edit');
    await adjust();
    final slider = tester.getRect(find.byType(Slider));
    await tester.tapAt(slider.centerRight - const Offset(24, 0));
    await tester.pump();
    await tester.tapId('adjust-save');
    await settleFiles(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tapId('physique-confirm-discard');
    expect((await stored(tester)).single.id, before.id);
    expect(await sizeOf(tester, before), const Size(30, 40));

    await tester.tapId('photo-edit');
    await adjust();
    await tester.tapId('adjust-turn');
    await settleFiles(tester);
    await tester.tapId('adjust-save');
    await settleFiles(tester);
    await tester.tapId('photo-save');
    final [turned] = await stored(tester);
    expect(await sizeOf(tester, turned), const Size(40, 30));
    expect((turned.day, turned.angle), (before.day, before.angle));
    // The one there was is gone, and so is what was made on the way.
    expect(
      folder
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => !file.path.endsWith('any.png')),
      hasLength(1),
    );

    await tester.tapId('photo-edit');
    await adjust();
    await tester.tapAt(slider.centerRight - const Offset(24, 0));
    await tester.pump();
    await tester.tapId('adjust-save');
    await settleFiles(tester);
    await tester.tapId('photo-save');
    final cut = await sizeOf(tester, (await stored(tester)).single);
    expect(cut.width, lessThan(20));
    expect(cut.width, greaterThan(cut.height));
  });

  testWidgets('a photo gives way to another one, with its day and angle', (
    tester,
  ) async {
    late File picked;
    await show(
      tester,
      (album) => PhotoScreen(
        album: album,
        photo: album.photos.single,
        pick: (_) async => XFile(picked.path),
      ),
      taken: [(september, PhotoAngle.back)],
    );
    await tester.runAsync(
      () async => picked = await _picture(folder, 'picked', Colors.red),
    );
    final [before] = await stored(tester);
    await tester.tapId('photo-edit');
    await tester.tapId('photo-another');
    await tester.tapId('photos-gallery');
    await settleFiles(tester);
    await tester.tapId('photo-save');
    final [photo] = await stored(tester);
    expect(photo.id, isNot(before.id));
    expect((photo.day, photo.angle), (september, PhotoAngle.back));
    expect(picked.existsSync(), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a photo that cannot be opened says so', (tester) async {
    await show(
      tester,
      (_) => PhotosScreen(pick: (_) async => throw const FormatException()),
    );
    await tester.tapId('photos-add');
    await tester.tapId('photos-camera');
    await settleFiles(tester);
    expect(find.text(_l10n.photosPickFailed), findsOneWidget);
  });

  testWidgets('photos are filtered, changed and deleted', (tester) async {
    await show(
      tester,
      (_) => const PhotosScreen(),
      taken: [(october, PhotoAngle.front), (september, PhotoAngle.back)],
    );
    expect(find.byType(PhotoTile), findsNWidgets(2));
    await tester.tapId('photos-angle-side');
    expect(find.text(_l10n.photosNone), findsOneWidget);
    await tester.tapId('photos-angle-back');
    await tester.tapId('photos-photo-1');
    expect(find.byType(PhotoScreen), findsOneWidget);

    await tester.tapId('photo-edit');
    await tester.tapId('photo-angle-front');
    await tester.tapId('photo-save');
    expect((await stored(tester)).last.angle, PhotoAngle.front);

    await tester.tapId('photo-delete');
    expect(find.text(_l10n.photoDeleteAsk), findsOneWidget);
    await tester.tap(find.byType(TextButton).last);
    await settleFiles(tester);
    expect(find.byType(PhotoScreen), findsNothing);
    expect((await stored(tester)).single.day, october);
  });

  testWidgets('photos go into a backup only when turned on', (tester) async {
    await show(tester, (_) => const PhotosScreen());
    bool isOn() => tester.widget<Switch>(find.byType(Switch)).value;
    expect(isOn(), isFalse);
    await tester.tapId('photos-backup');
    expect(isOn(), isTrue);
    expect(await tester.runAsync(photos.isInBackup), isTrue);
  });

  final year = [
    (october, PhotoAngle.front),
    (september, PhotoAngle.front),
    (DateTime(2026, 7, 10), PhotoAngle.front),
    (DateTime(2026, 1, 3), PhotoAngle.front),
    (october, PhotoAngle.back),
    (october, PhotoAngle.side),
    (september, PhotoAngle.side),
  ];
  ComparisonPicture compared(WidgetTester tester) =>
      tester.widget(find.byType(ComparisonPicture));

  testWidgets('compares the first with the latest, and what is chosen', (
    tester,
  ) async {
    await show(
      tester,
      (album) => ComparePhotosScreen(album: album),
      taken: year,
    );
    expect(compared(tester).before.day, DateTime(2026, 1, 3));
    expect(compared(tester).after.day, october);
    // The only photo from the back has nothing to be compared with.
    expect(find.bySemanticsIdentifier('compare-angle-back'), findsNothing);

    await tester.tapId('compare-span-1');
    expect(compared(tester).before.day, september);
    expect(find.text('30 days apart'), findsOneWidget);
    expect(find.bySemanticsIdentifier('compare-span-6'), findsNothing);

    await tester.tapId('compare-before');
    expect(find.byType(PhotoTile), findsNWidgets(3), reason: 'only earlier');
    await tester.tapId('compare-photo-2');
    expect(compared(tester).before.day, DateTime(2026, 7, 10));

    await tester.tapId('compare-angle-side');
    expect(compared(tester).before.angle, PhotoAngle.side);
  });

  testWidgets('both frames have the same shape', (tester) async {
    await show(
      tester,
      (album) => ComparePhotosScreen(album: album),
      taken: year,
    );
    final [before, after] = find
        .descendant(
          of: find.byType(ComparisonPicture),
          matching: find.byType(PhotoView),
        )
        .evaluate()
        .map((element) => element.size!)
        .toList();
    expect(before, after);
    expect(before.aspectRatio, closeTo(3 / 4, 0.01));
  });

  testWidgets('a zoomed photo moves up and down, not the page', (tester) async {
    await show(
      tester,
      (album) => ComparePhotosScreen(album: album),
      taken: year,
      size: const Size(360, 640),
    );
    final frame = find.byType(InteractiveViewer).first;
    final center = tester.getCenter(frame);
    double top() => tester.getTopLeft(find.byType(PhotoView).first).dy;

    final one = await tester.startGesture(center - const Offset(10, 0));
    final two = await tester.startGesture(center + const Offset(10, 0));
    await one.moveBy(const Offset(-40, 0));
    await two.moveBy(const Offset(40, 0));
    await one.up();
    await two.up();
    await tester.pumpAndSettle();
    final zoomed = top();
    await tester.drag(frame, const Offset(0, 60));
    await tester.pumpAndSettle();
    expect(top(), greaterThan(zoomed + 10));
    expect(tester.getCenter(frame), center);
  });

  testWidgets('a comparison is shared only after a yes', (tester) async {
    final platform = _FakeShare();
    await show(
      tester,
      (album) => ComparePhotosScreen(
        album: album,
        sharePlus: SharePlus.custom(platform),
      ),
      taken: year,
    );
    await tester.tapId('compare-share');
    expect(find.text(_l10n.photosShareAsk), findsOneWidget);
    await tester.tap(find.byType(TextButton).first);
    await settleStorage(tester);
    expect(platform.shared, isEmpty);

    await tester.tapId('compare-share');
    await tester.tapId('compare-share-yes');
    await settleFiles(tester);
    expect(platform.shared, ['physiqueos-progress.png']);
    // Deleting a photo also deletes the picture made of it.
    final shared = Directory('${folder.path}/physiqueos_shared');
    expect(shared.existsSync(), isTrue);
    await tester.runAsync(
      () async => photos.delete((await photos.getAlbum()).photos.first),
    );
    expect(shared.existsSync(), isFalse);
  });

  testWidgets('says what is missing for a comparison', (tester) async {
    await show(
      tester,
      (album) => ComparePhotosScreen(album: album),
      taken: [
        (october, PhotoAngle.front),
        (october, PhotoAngle.front),
        (september, PhotoAngle.back),
      ],
    );
    expect(find.text(_l10n.photosCompareNeed), findsOneWidget);
  });

  testWidgets('a missing file shows an icon, and no error', (tester) async {
    await show(tester, (album) {
      for (final photo in album.photos) {
        album.fileOf(photo).deleteSync();
      }
      return const PhotosScreen();
    }, taken: [(october, PhotoAngle.front)]);
    expect(find.byIcon(Icons.broken_image_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (name, page) in <(String, Widget Function(PhotoAlbum))>[
    ('the timeline', (_) => const PhotosScreen()),
    ('the comparison', (album) => ComparePhotosScreen(album: album)),
  ]) {
    testWidgets('$name fits a narrow phone with twice the text size', (
      tester,
    ) async {
      await show(
        tester,
        page,
        taken: year,
        size: const Size(320, 6000),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
