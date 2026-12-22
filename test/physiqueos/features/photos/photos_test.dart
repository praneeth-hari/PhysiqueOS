// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/features/settings/domain/export_import_failure.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/photo_files.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/photo_repository.dart';
import 'package:opennutritracker/physiqueos/features/photos/domain/progress_photo.dart';

import '../../fake_path_provider.dart';
import '../../memory_store.dart';

ProgressPhoto _photo(
  String id,
  DateTime day, [
  PhotoAngle angle = PhotoAngle.front,
]) => ProgressPhoto(id: id, day: day, angle: angle);

void main() {
  group('the timeline', () {
    test('has the newest first, and front, side, back on a day', () {
      final day = DateTime(2026, 10, 14);
      expect(
        photosByDay([
          _photo('a', DateTime(2026, 9)),
          _photo('b', day, PhotoAngle.back),
          _photo('c', day),
          _photo('d', DateTime(2027)),
          _photo('e', day, PhotoAngle.side),
        ]).map((photo) => photo.id),
        ['d', 'c', 'e', 'b', 'a'],
      );
    });

    test('goes a month back also from the end of a long month', () {
      expect(monthsBefore(DateTime(2026, 3, 31), 1), DateTime(2026, 2, 28));
      expect(monthsBefore(DateTime(2026, 1, 15), 3), DateTime(2025, 10, 15));
    });

    test('finds the photo to compare with', () {
      final after = _photo('now', DateTime(2026, 10, 14));
      final photos = [
        after,
        _photo('side', DateTime(2026, 9, 14), PhotoAngle.side),
        _photo('near', DateTime(2026, 9, 20)),
        _photo('nearer', DateTime(2026, 9, 12)),
        _photo('start', DateTime(2026, 1, 2)),
      ];
      String? before(PhotoSpan span) => photoBefore(photos, after, span)?.id;
      expect(before(PhotoSpan.oneMonth), 'nearer');
      // The closest is two months off.
      expect(before(PhotoSpan.threeMonths), isNull);
      expect(before(PhotoSpan.first), 'start');
      expect(photoBefore([after], after, PhotoSpan.first), isNull);
    });
  });

  group('the photos', () {
    late Directory folder;
    late MemoryHive hive;
    late PhysiqueStore store;
    late PhotoRepository photos;
    late File original;
    var fails = false;

    setUp(() async {
      fails = false;
      folder = await useTemporaryAppFolder();
      hive = MemoryHive();
      store = PhysiqueStore(
        hive,
        activeBoxSuffix: () => hive.suffix,
        eraseFiles: PhotoFiles.deleteAll,
      );
      photos = PhotoRepository(
        store,
        PhotoFiles(
          encode: (path) async =>
              fails ? null : Uint8List.fromList(utf8.encode('small')),
        ),
      );
      original = File('${folder.path}/secret-place.jpg');
      await original.writeAsString('original');
    });

    Future<List<String>> ids() async => [
      for (final photo in (await photos.getAlbum()).photos) photo.id,
    ];
    List<String> filesOnDisk() => [
      for (final file in folder.listSync(recursive: true))
        if (file.path.endsWith('.webp')) file.path.split('/').last,
    ]..sort();
    Future<void> add(String id, DateTime day) =>
        photos.add(_photo(id, day), original.path);

    test('are stored as a copy, and come back by day', () async {
      await add('a', DateTime(2026, 9));
      await add('b', DateTime(2026, 10));
      final album = await photos.getAlbum();
      expect(album.photos.map((photo) => photo.id), ['b', 'a']);
      expect(album.photos.first.day, DateTime(2026, 10));
      expect(await album.fileOf(album.photos.first).readAsString(), 'small');
      expect(await original.readAsString(), 'original');
    });

    test('can change their day and angle', () async {
      await add('a', DateTime(2026, 9));
      await photos.update(_photo('a', DateTime(2026, 8), PhotoAngle.back));
      final photo = (await photos.getAlbum()).photos.single;
      expect(photo.day, DateTime(2026, 8));
      expect(photo.angle, PhotoAngle.back);
    });

    test('are deleted with their file, one at a time', () async {
      await add('a', DateTime(2026, 9));
      await add('b', DateTime(2026, 10));
      await photos.delete((await photos.getAlbum()).photos.last);
      expect(await ids(), ['b']);
      expect(filesOnDisk(), ['b.webp']);
      // A file that is gone already is no reason to keep the entry.
      final left = await photos.getAlbum();
      await left.fileOf(left.photos.single).delete();
      await photos.delete(left.photos.single);
      expect(await ids(), isEmpty);
    });

    test(
      'never fall back to the original, which has the place in it',
      () async {
        fails = true;
        await expectLater(
          add('a', DateTime(2026, 9)),
          throwsA(
            isA<PhotoFailure>().having(
              (failure) => '$failure',
              'text',
              isNot(contains('/')),
            ),
          ),
        );
        expect(await ids(), isEmpty);
        expect(filesOnDisk(), isEmpty);
      },
    );

    test('an error about a file does not say where it is', () async {
      // The compressor throws with the path, as the file system does.
      final broken = PhotoRepository(
        store,
        PhotoFiles(encode: (path) => File('$path.gone').readAsBytes()),
      );
      Object? error;
      try {
        await broken.add(_photo('a', DateTime(2026)), original.path);
      } on Object catch (e) {
        error = e;
      }
      expect(
        '$error',
        'PhotoFailure: could not save a photo '
            '(PathNotFoundException)',
      );
    });

    test('belong to one profile, and go with its data', () async {
      await add('a', DateTime(2026, 9));
      hive.switchTo('second');
      expect(await ids(), isEmpty);
      await add('b', DateTime(2026, 10));
      expect(filesOnDisk(), ['a.webp', 'b.webp']);

      await store.clearActiveProfile();
      expect(await ids(), isEmpty);
      expect(filesOnDisk(), ['a.webp']);
      hive.switchTo('');
      expect(await ids(), ['a']);
      await store.clearActiveProfile();
      expect(filesOnDisk(), isEmpty);
    });

    group('in a backup', () {
      Future<Archive> export() async {
        final zip = Archive();
        (await photos.backup.exportFiles()).forEach(zip.addFile);
        return zip;
      }

      test('are left out unless the user wants them there', () async {
        await add('a', DateTime(2026, 9));
        expect(await photos.isInBackup(), isFalse);
        expect((await export()).files, isEmpty);
      });

      test('come back, and twice is the same as once', () async {
        await add('a', DateTime(2026, 9));
        await add('b', DateTime(2026, 10));
        await photos.setInBackup(true);
        final zip = await export();
        expect(zip.files, hasLength(3));
        await store.clearActiveProfile();
        for (var i = 0; i < 2; i++) {
          await (await photos.backup.prepareImport(zip))!();
          expect(await ids(), ['b', 'a']);
          expect(filesOnDisk(), ['a.webp', 'b.webp']);
        }
      });

      test('leave out a photo whose file is gone', () async {
        await add('a', DateTime(2026, 9));
        await photos.setInBackup(true);
        final album = await photos.getAlbum();
        await album.fileOf(album.photos.single).delete();
        expect((await export()).files, isEmpty);
      });

      test('cannot write outside their folder', () async {
        final bytes = utf8.encode(
          jsonEncode([
            {'id': '../../evil', 'day': '2026-10-14', 'angle': 'front'},
          ]),
        );
        final zip = Archive()
          ..addFile(
            ArchiveFile(PhotoBackupContributor.fileName, bytes.length, bytes),
          );
        await expectLater(
          photos.backup.prepareImport(zip),
          throwsA(isA<ExportImportFailure>()),
        );
      });
    });
  });
}
