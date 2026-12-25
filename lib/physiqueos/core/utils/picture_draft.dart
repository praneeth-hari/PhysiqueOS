// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:opennutritracker/core/utils/user_image_storage.dart';

/// The picture of a food, a recipe or a profile while it is edited. The stored
/// one is not touched before [save], so leaving the page does not lose it.
class PictureDraft {
  final UserImageKind kind;
  final String ownerId;

  /// The picture there was, if any.
  final String? stored;

  /// The file picked since then.
  String? _picked;
  bool _isRemoved = false;

  PictureDraft(this.kind, this.ownerId, this.stored);

  bool get hasChanges => _picked != null || _isRemoved;

  /// The picture to show while editing.
  String? get shown => _picked ?? path;

  /// The picture there will be after [save].
  String? get path => _picked != null
      ? UserImageStorage.relativePathFor(kind, ownerId)
      : _isRemoved
      ? null
      : stored;

  Future<void> pick(String sourcePath) async {
    final picked = await UserImageStorage.importFrom(
      kind: kind,
      ownerId: '$ownerId-draft',
      sourcePath: sourcePath,
    );
    await _evict(picked);
    _picked = picked;
    _isRemoved = false;
  }

  Future<void> remove() async {
    await drop();
    _isRemoved = stored != null;
  }

  /// Deletes what was picked, and keeps the picture there was.
  Future<void> drop() async {
    final picked = _picked;
    _picked = null;
    if (picked != null) await UserImageStorage.delete(picked);
  }

  /// Puts the change in place. After what it belongs to is stored.
  Future<void> save() async {
    final path = this.path;
    final picked = _picked;
    if (picked != null) {
      final target = await UserImageStorage.absolutePath(path!);
      await File(await UserImageStorage.absolutePath(picked)).rename(target);
      _picked = null;
      await _evict(path);
      // Of the picture that was there: the user's own has none.
      final credit = File('$target.credit.json');
      if (await credit.exists()) await credit.delete();
    }
    final old = stored;
    if (old != null && old != path) await UserImageStorage.delete(old);
  }

  /// Out of the memory, which knows a picture by its name only.
  static Future<void> _evict(String path) async =>
      FileImage(File(await UserImageStorage.absolutePath(path))).evict();
}
