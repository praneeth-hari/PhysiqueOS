// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:archive/archive.dart';
import 'package:collection/collection.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/backup/backup_contributor.dart';
import 'package:opennutritracker/physiqueos/core/store/json_records.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/photo_files.dart';
import 'package:opennutritracker/physiqueos/features/photos/domain/meal_photo.dart';

/// The active profile's meal pictures, newest first, and where their files are.
class MealAlbum {
  final List<MealPhoto> photos;
  final Directory _folder;

  const MealAlbum(this.photos, this._folder);

  File fileOf(MealPhoto photo) => PhotoFiles.fileIn(_folder, photo.id);

  /// The newest picture of [meal].
  MealPhoto? latestOf(String meal) =>
      photos.firstWhereOrNull((photo) => photo.meal == meal);
}

/// The active profile's meal pictures. They stay on the phone and are in its
/// backup: nothing here uploads one and no AI feature reads them. Their files
/// are kept with the progress photos', so they are deleted with a profile.
class MealPhotoRepository {
  final PhysiqueStore _store;
  final PhotoFiles _files;
  final JsonRecords<MealPhoto> _photos;

  MealPhotoRepository(this._store, [this._files = const PhotoFiles()])
    : _photos = JsonRecords(
        _store,
        prefix: 'mealPhoto',
        fromJson: MealPhoto.fromJson,
        toJson: (photo) => photo.toJson(),
      );

  BackupContributor get backup => MealPhotoBackupContributor(this);

  Future<MealAlbum> getAlbum() => _run(
    (profile) async => MealAlbum(
      (await _photos.getAll()).values.sorted((a, b) {
        final byDay = b.day.compareTo(a.day);
        return byDay != 0 ? byDay : b.id.compareTo(a.id);
      }),
      await PhotoFiles.folderOf(profile),
    ),
  );

  /// Adds the picture at [path], which stays as it is.
  Future<void> add(MealPhoto photo, String path, {ProfileStamp? startedOn}) =>
      _run<void>((profile) async {
        await _files.add(profile, photo.id, path);
        try {
          await _photos.put(photo.id, photo).orThrow;
        } on Object {
          await _files.delete(profile, photo.id);
          rethrow;
        }
      }, startedOn: startedOn);

  Future<void> update(MealPhoto photo, {ProfileStamp? startedOn}) =>
      _photos.put(photo.id, photo, startedOn: startedOn).orThrow;

  Future<void> delete(MealPhoto photo, {ProfileStamp? startedOn}) =>
      _run<void>((profile) async {
        await _files.delete(profile, photo.id);
        await _photos.delete(photo.id).orThrow;
      }, startedOn: startedOn);

  /// One profile's pictures from start to end: its lock is held meanwhile.
  Future<T> _run<T>(
    Future<T> Function(String profile) operation, {
    ProfileStamp? startedOn,
  }) async {
    final result = await _store.run(
      (boxes) async => (value: await operation(boxes.suffix)),
      startedOn: startedOn,
    );
    if (result == null) throw StateError('The profile changed meanwhile');
    return result.value;
  }
}

/// The meal pictures in a backup (seam S6).
class MealPhotoBackupContributor implements BackupContributor {
  static const fileName = 'physiqueos/meal_photos.json';
  static const _folder = 'physiqueos/meal_photos';

  /// What the names of its files start with.
  static const prefix = _folder;

  final MealPhotoRepository _repository;

  const MealPhotoBackupContributor(this._repository);

  @override
  Future<List<ArchiveFile>> exportFiles() => _repository._run((profile) async {
    final rows = <Map<String, dynamic>>[];
    final files = <ArchiveFile>[];
    for (final MapEntry(key: id, value: photo)
        in (await _repository._photos.getAll()).entries) {
      final bytes = await _repository._files.read(profile, id);
      if (bytes == null) continue;
      rows.add({'id': id, ...photo.toJson()});
      files.add(ArchiveFile('$_folder/$id.webp', bytes.length, bytes));
    }
    return [if (rows.isNotEmpty) jsonListFile(fileName, rows), ...files];
  });

  @override
  Future<Future<void> Function()?> prepareImport(Archive archive) async {
    final file = archive.findFile(fileName);
    if (file == null) return null;
    final photos = decodeJsonList(file, (row) {
      final id = row['id'] as String;
      if (!PhotoFiles.isId(id)) throw const FormatException();
      return MealPhoto.fromJson(id, row);
    });
    return () => _repository._run((profile) async {
      for (final photo in photos) {
        final picture = archive.findFile('$_folder/${photo.id}.webp');
        if (picture == null) continue;
        await _repository._files.write(
          profile,
          photo.id,
          picture.content as List<int>,
        );
        await _repository._photos.put(photo.id, photo).orThrow;
      }
      _repository._store.announceReplaced();
    });
  }
}
