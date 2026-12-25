// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:archive/archive.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/backup/backup_contributor.dart';
import 'package:opennutritracker/physiqueos/core/store/json_records.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/photo_files.dart';
import 'package:opennutritracker/physiqueos/features/photos/domain/progress_photo.dart';

/// The active profile's photos, newest first, and where their files are.
class PhotoAlbum {
  final List<ProgressPhoto> photos;
  final Directory _folder;

  const PhotoAlbum(this.photos, this._folder);

  File fileOf(ProgressPhoto photo) => PhotoFiles.fileIn(_folder, photo.id);
}

/// The active profile's progress photos.
///
/// They stay on the phone: nothing here uploads one, no AI feature reads them,
/// and a backup has them only if the user turned that on.
class PhotoRepository {
  static const _settingsId = 'settings';

  final PhysiqueStore _store;
  final PhotoFiles _files;
  final JsonRecords<ProgressPhoto> _photos;
  final JsonRecords<bool> _inBackup;

  PhotoRepository(this._store, [this._files = const PhotoFiles()])
    : _photos = JsonRecords(
        _store,
        prefix: 'progressPhoto',
        fromJson: ProgressPhoto.fromJson,
        toJson: (photo) => photo.toJson(),
      ),
      _inBackup = JsonRecords(
        _store,
        prefix: 'progressPhotos',
        fromJson: (_, json) => json['inBackup'] == true,
        toJson: (isIncluded) => {'inBackup': isIncluded},
      );

  BackupContributor get backup => PhotoBackupContributor(this);

  Future<PhotoAlbum> getAlbum() => _run(
    (profile) async => PhotoAlbum(
      photosByDay((await _photos.getAll()).values),
      await PhotoFiles.folderOf(profile),
    ),
  );

  /// Adds the picture at [path], which stays as it is.
  Future<void> add(
    ProgressPhoto photo,
    String path, {
    ProfileStamp? startedOn,
  }) => _run<void>((profile) async {
    await _files.add(profile, photo.id, path);
    try {
      await _photos.put(photo.id, photo).orThrow;
    } on Object {
      // Nobody would find the file again.
      await _files.delete(profile, photo.id);
      rethrow;
    }
  }, startedOn: startedOn);

  Future<void> update(ProgressPhoto photo, {ProfileStamp? startedOn}) =>
      _photos.put(photo.id, photo, startedOn: startedOn).orThrow;

  /// Puts [photo] with the picture at [path] in the place of [old]. It needs an
  /// id of its own: under the old name, the old picture would stay in memory.
  Future<void> replace(
    ProgressPhoto old,
    ProgressPhoto photo,
    String path, {
    ProfileStamp? startedOn,
  }) async {
    assert(old.id != photo.id);
    await add(photo, path, startedOn: startedOn);
    await delete(old, startedOn: startedOn);
  }

  /// The file goes first: if that fails the photo is still listed, and can be
  /// deleted again.
  Future<void> delete(ProgressPhoto photo, {ProfileStamp? startedOn}) =>
      _run<void>((profile) async {
        await _files.delete(profile, photo.id);
        await _photos.delete(photo.id).orThrow;
      }, startedOn: startedOn);

  /// Whether a backup has the photos. Not unless the user says so.
  Future<bool> isInBackup() async => await _inBackup.get(_settingsId) ?? false;

  Future<void> setInBackup(bool isIncluded, {ProfileStamp? startedOn}) =>
      _inBackup.put(_settingsId, isIncluded, startedOn: startedOn).orThrow;

  /// One profile's photos from start to end: its lock is held meanwhile.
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

/// The photos in a backup (seam S6), if the user wants them there.
class PhotoBackupContributor implements BackupContributor {
  static const fileName = 'physiqueos/progress_photos.json';
  static const _folder = 'physiqueos/progress_photos';

  /// What the names of its files start with.
  static const prefix = _folder;

  final PhotoRepository _repository;

  const PhotoBackupContributor(this._repository);

  @override
  Future<List<ArchiveFile>> exportFiles() async {
    if (!await _repository.isInBackup()) return const [];
    return _repository._run((profile) async {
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
  }

  @override
  Future<Future<void> Function()?> prepareImport(Archive archive) async {
    final file = archive.findFile(fileName);
    if (file == null) return null;
    final photos = decodeJsonList(file, (row) {
      final id = row['id'] as String;
      if (!PhotoFiles.isId(id)) throw const FormatException();
      return ProgressPhoto.fromJson(id, row);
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
