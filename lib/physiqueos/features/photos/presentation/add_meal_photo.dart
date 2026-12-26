// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/utils/id_generator.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/utils/temporary_pictures.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/meal_photo_repository.dart';
import 'package:opennutritracker/physiqueos/features/photos/domain/meal_photo.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/photos_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

final _log = Logger('addMealPhoto');

/// Asks for pictures, one from the camera or any number from the gallery, and
/// keeps them. False when none was kept.
Future<bool> addMealPhoto(
  BuildContext context, {
  required DateTime day,
  String? meal,
  String? name,
  required ProfileStamp startedOn,
  PickPhoto? pick,
}) async {
  final source = await askPhotoSource(context);
  if (source == null || !context.mounted) return false;
  final messenger = ScaffoldMessenger.of(context);
  final failed = physiqueStringsOf(context).photosPickFailed;
  var isKept = false;
  try {
    final List<XFile> picked;
    if (pick == null && source == ImageSource.gallery) {
      picked = await ImagePicker().pickMultiImage();
    } else {
      final one = await (pick ?? (s) => ImagePicker().pickImage(source: s))(
        source,
      );
      picked = [?one];
    }
    for (final picture in picked) {
      await locator<MealPhotoRepository>().add(
        MealPhoto(
          id: IdGenerator.getUniqueID(),
          day: day,
          meal: meal,
          name: name,
        ),
        picture.path,
        startedOn: startedOn,
      );
      isKept = true;
      await deletePickedCopy(picture.path);
    }
  } on Object catch (e) {
    // The error can have the picture's path in it.
    _log.warning('Could not keep a meal picture: ${e.runtimeType}');
    messenger.showSnackBar(SnackBar(content: Text(failed)));
  }
  return isKept;
}
