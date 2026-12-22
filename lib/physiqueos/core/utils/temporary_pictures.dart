// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:logging/logging.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

final _log = Logger('TemporaryPictures');

/// Deletes the copy the picker or the camera made. Never a file outside the
/// app's own temporary folder.
Future<void> deletePickedCopy(String path) async {
  try {
    final temporary = await getTemporaryDirectory();
    if (path.startsWith('${temporary.path}/')) await File(path).delete();
  } on Object catch (e) {
    // The error itself has the path in it.
    _log.fine('Could not delete the copy of a photo: ${e.runtimeType}');
  }
}

Future<Directory> _sharedFolder() async =>
    Directory('${(await getTemporaryDirectory()).path}/physiqueos_shared');

/// The picture shared last can show a photo or a weight.
Future<void> clearSharedPictures() async {
  final folder = await _sharedFolder();
  if (await folder.exists()) await folder.delete(recursive: true);
}

/// Hands what [picture] shows to the phone's share sheet, as a PNG called
/// [name]. The app itself posts nothing.
Future<void> sharePicture(
  GlobalKey picture, {
  required String name,
  GlobalKey? button,
  SharePlus? sharePlus,
}) async {
  final bytes = await pictureAsPng(
    picture.currentContext!.findRenderObject()! as RenderRepaintBoundary,
  );
  await clearSharedPictures();
  final folder = await _sharedFolder();
  await folder.create(recursive: true);
  final file = File('${folder.path}/$name.png');
  await file.writeAsBytes(bytes);
  final box = button?.currentContext?.findRenderObject() as RenderBox?;
  await (sharePlus ?? SharePlus.instance).share(
    ShareParams(
      files: [XFile(file.path, mimeType: 'image/png')],
      sharePositionOrigin: box == null
          ? null
          : box.localToGlobal(Offset.zero) & box.size,
    ),
  );
}

/// The picture inside [boundary] as a PNG, one pixel for each unit of its size.
@visibleForTesting
Future<Uint8List> pictureAsPng(RenderRepaintBoundary boundary) async {
  final image = await boundary.toImage();
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw StateError('Could not encode the picture');
    return data.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}
