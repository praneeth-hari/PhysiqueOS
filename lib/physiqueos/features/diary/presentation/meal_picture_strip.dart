// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/meal_photo_repository.dart';
import 'package:opennutritracker/physiqueos/features/photos/domain/meal_photo.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/meal_photos_screen.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/photo_widgets.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

final _log = Logger('MealPictureStrip');

/// The pictures of one meal on one day, small, in a row. A tap shows one large.
class MealPictureStrip extends StatefulWidget {
  final DateTime day;
  final String? meal;
  final ProfileStamp stamp;

  /// Another number each time pictures were added.
  final int revision;

  const MealPictureStrip({
    super.key,
    required this.day,
    required this.meal,
    required this.stamp,
    required this.revision,
  });

  @override
  State<MealPictureStrip> createState() => _MealPictureStripState();
}

class _MealPictureStripState extends State<MealPictureStrip> {
  MealAlbum? _album;
  List<MealPhoto> _photos = const [];

  @override
  void initState() {
    super.initState();
    unawaited(_read());
  }

  @override
  void didUpdateWidget(MealPictureStrip old) {
    super.didUpdateWidget(old);
    if (old.revision != widget.revision) unawaited(_read());
  }

  Future<void> _read() async {
    try {
      final album = await locator<MealPhotoRepository>().getAlbum();
      if (!mounted) return;
      setState(() {
        _album = album;
        _photos = [
          for (final photo in album.photos)
            if (photo.meal == widget.meal &&
                DateUtils.isSameDay(photo.day, widget.day))
              photo,
        ];
      });
    } on Object catch (e) {
      // The error can have a picture's path in it.
      _log.warning('Could not read the meal pictures: ${e.runtimeType}');
    }
  }

  Future<void> _open(MealPhoto photo) async {
    await MealPhotosScreen.openPhoto(
      context,
      _album!,
      photo,
      widget.stamp,
      among: _photos,
    );
    if (mounted) await _read();
  }

  @override
  Widget build(BuildContext context) {
    if (_photos.isEmpty) return const SizedBox.shrink();
    final l10n = physiqueStringsOf(context);
    return Padding(
      padding: const EdgeInsets.only(top: Dimens.spacing16),
      child: SizedBox(
        height: 96,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing16),
          itemCount: _photos.length,
          separatorBuilder: (_, _) => const SizedBox(width: Dimens.spacing8),
          itemBuilder: (context, index) {
            final photo = _photos[index];
            final label = l10n.mealPhotoOpen(photo.name ?? '?');
            return Semantics(
              identifier: 'diary-edit-photo-${index + 1}',
              button: true,
              child: InkWell(
                borderRadius: Dimens.borderRadiusM,
                onTap: () => unawaited(_open(photo)),
                child: ClipRRect(
                  borderRadius: Dimens.borderRadiusM,
                  child: SizedBox.square(
                    dimension: 96,
                    child: PhotoView(
                      _album!.fileOf(photo),
                      label: label,
                      width: 300,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
