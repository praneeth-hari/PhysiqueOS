// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:opennutritracker/core/utils/user_image_storage.dart';

/// The files of a profile's picture: the round one that is shown, and beside it
/// the whole photo it was cut from, to move and zoom it again later.
abstract final class ProfilePictureFiles {
  static const _whole = '-whole';

  /// The whole photo of the picture at [path], whether or not there is one.
  static String wholeOf(String path) =>
      path.replaceFirst(RegExp(r'(?=\.[^./]*$)'), _whole);

  /// A new name for a picture: with the old one, the old picture would stay in
  /// memory. It belongs to the profile with this [id].
  static ({String shown, String whole}) newNames(String id) {
    final name = '$id-${DateTime.now().millisecondsSinceEpoch}';
    return (shown: name, whole: '$name$_whole');
  }

  /// Deletes the pictures of the profile with this [id] other than the one at
  /// [path]. Upstream's page leaves ours when it adds or removes one.
  static Future<void> deleteOthers(String id, {String? path}) async {
    final kept = {
      if (path != null)
        for (final each in [path, wholeOf(path)]) each.split('/').last,
    };
    final folder = await UserImageStorage.ensureDirectory(
      UserImageKind.profile,
    );
    for (final file in await folder.list().toList()) {
      final name = file.uri.pathSegments.last;
      final isOfProfile = name.startsWith('$id-') || name.startsWith('$id.');
      if (isOfProfile && !kept.contains(name) && await file.exists()) {
        await file.delete();
      }
    }
  }

  /// The photo to cut from again: the whole one, or else what is shown.
  static Future<File> toAdjust(String path) async {
    final whole = File(await UserImageStorage.absolutePath(wholeOf(path)));
    return await whole.exists()
        ? whole
        : File(await UserImageStorage.absolutePath(path));
  }
}
