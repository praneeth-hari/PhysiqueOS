// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:opennutritracker/physiqueos/core/utils/temporary_pictures.dart';
import 'package:path_provider/path_provider.dart';

/// Something went wrong with a photo's file. Says what and never where: these
/// errors end up in the log, and a photo's path must not.
class PhotoFailure implements Exception {
  final String action;
  final Type cause;

  const PhotoFailure(this.action, this.cause);

  @override
  String toString() => 'PhotoFailure: could not $action ($cause)';
}

/// The photos' files, in a folder for each profile inside the app's private
/// storage. Other apps and the gallery cannot see it, and Android's own backup
/// leaves the app out (AndroidManifest.xml).
class PhotoFiles {
  final Future<Uint8List?> Function(String path) _encode;

  const PhotoFiles({Future<Uint8List?> Function(String path) encode = _toWebP})
    : _encode = encode;

  static const _folder = 'physiqueos_progress_photos';
  static final _id = RegExp(r'^[A-Za-z0-9_-]+$');

  /// An id from a backup must not lead out of the folder.
  static bool isId(String id) => _id.hasMatch(id);

  static Future<Directory> folderOf(String profile) async => Directory(
    '${(await getApplicationSupportDirectory()).path}/$_folder/'
    '${profile.isEmpty ? 'default' : 'profile_$profile'}',
  );

  static File fileIn(Directory folder, String id) {
    if (!isId(id)) throw const PhotoFailure('name a photo', FormatException);
    return File('${folder.path}/$id.webp');
  }

  /// Stores a smaller copy of the picture at [path]. Only its size changes, and
  /// what the camera wrote into it, such as the place, is gone.
  Future<void> add(String profile, String id, String path) =>
      _guard('save a photo', () async {
        final bytes = await _encode(path);
        // Never the original instead: that has the place in it.
        if (bytes == null) throw const FormatException();
        await _write(profile, id, bytes);
      });

  Future<void> write(String profile, String id, List<int> bytes) =>
      _guard('save a photo', () => _write(profile, id, bytes));

  Future<void> _write(String profile, String id, List<int> bytes) async {
    final folder = await folderOf(profile);
    await folder.create(recursive: true);
    await fileIn(folder, id).writeAsBytes(bytes, flush: true);
  }

  /// Null when the file is gone.
  Future<Uint8List?> read(String profile, String id) =>
      _guard('read a photo', () async {
        final file = fileIn(await folderOf(profile), id);
        return await file.exists() ? await file.readAsBytes() : null;
      });

  Future<void> delete(String profile, String id) =>
      _guard('delete a photo', () async {
        final file = fileIn(await folderOf(profile), id);
        if (await file.exists()) await file.delete();
        await clearSharedPictures();
      });

  /// Every photo of a profile whose data is deleted.
  static Future<void> deleteAll(String profile) =>
      _guard('delete the photos', () async {
        final folder = await folderOf(profile);
        if (await folder.exists()) await folder.delete(recursive: true);
        await clearSharedPictures();
      });

  static Future<T> _guard<T>(
    String action,
    Future<T> Function() operation,
  ) async {
    try {
      return await operation();
    } on PhotoFailure {
      rethrow;
    } on Object catch (e) {
      throw PhotoFailure(action, e.runtimeType);
    }
  }

  static Future<Uint8List?> _toWebP(String path) =>
      FlutterImageCompress.compressWithFile(
        path,
        format: CompressFormat.webp,
        quality: 85,
        // The least it is made smaller to; the proportions stay.
        minWidth: 1080,
        minHeight: 1440,
      );
}
