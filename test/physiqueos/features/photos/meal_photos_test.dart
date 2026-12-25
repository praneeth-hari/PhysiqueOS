// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/meal_photo_repository.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/photo_files.dart';
import 'package:opennutritracker/physiqueos/features/photos/domain/meal_photo.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import '../../memory_store.dart';

class _Folders extends PathProviderPlatform with MockPlatformInterfaceMixin {
  final String path;

  _Folders(this.path);

  @override
  Future<String?> getApplicationSupportPath() async => path;

  @override
  Future<String?> getTemporaryPath() async => '$path/temporary';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory folder;
  late File picked;

  MealPhotoRepository repository() => MealPhotoRepository(
    MemoryHive().store,
    PhotoFiles(encode: (path) => File(path).readAsBytes()),
  );

  setUp(() {
    folder = Directory.systemTemp.createTempSync('meal_photos');
    PathProviderPlatform.instance = _Folders(folder.path);
    picked = File('${folder.path}/picked.jpg')..writeAsBytesSync([1, 2, 3]);
  });

  tearDown(() => folder.deleteSync(recursive: true));

  MealPhoto photo(String id, int day, {String? meal}) =>
      MealPhoto(id: id, day: DateTime(2026, 10, day), meal: meal, name: 'Oats');

  test('keeps the pictures, the newest of a meal first', () async {
    final photos = repository();
    await photos.add(photo('a', 13, meal: 'oats'), picked.path);
    await photos.add(photo('b', 14, meal: 'oats'), picked.path);
    await photos.add(photo('c', 12), picked.path);

    var album = await photos.getAlbum();
    expect(album.photos.map((p) => p.id), ['b', 'a', 'c']);
    expect(album.latestOf('oats')!.id, 'b');
    expect(album.latestOf('rice'), isNull);

    await photos.delete(album.photos.first);
    album = await photos.getAlbum();
    expect(album.fileOf(album.latestOf('oats')!).readAsBytesSync(), [1, 2, 3]);
    expect(album.photos, hasLength(2));
  });

  test('can change their name and day', () async {
    final photos = repository();
    await photos.add(photo('a', 14, meal: 'oats'), picked.path);
    await photos.update(
      MealPhoto(id: 'a', day: DateTime(2026, 10, 12), meal: 'oats'),
    );
    final album = await photos.getAlbum();
    final [changed] = album.photos;
    expect((changed.name, changed.day.day, changed.meal), (null, 12, 'oats'));
    expect(album.fileOf(changed).readAsBytesSync(), [1, 2, 3]);
  });

  test('a backup brings them back', () async {
    final photos = repository();
    await photos.add(photo('a', 14, meal: 'oats'), picked.path);
    final archive = Archive();
    for (final file in await photos.backup.exportFiles()) {
      archive.addFile(file);
    }
    await photos.delete((await photos.getAlbum()).photos.single);

    final other = repository();
    await (await other.backup.prepareImport(archive))!();
    final album = await other.getAlbum();
    expect(album.photos.single.name, 'Oats');
    expect(album.fileOf(album.latestOf('oats')!).readAsBytesSync(), [1, 2, 3]);
  });
}
