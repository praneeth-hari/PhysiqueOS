// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/presentation/dialogs.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/meal_photo_repository.dart';
import 'package:opennutritracker/physiqueos/features/photos/domain/meal_photo.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/add_meal_photo.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/photo_widgets.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/photos_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/training_week_loader.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

String _labelOf(BuildContext context, MealPhoto photo) =>
    [?photo.name, photoDay(context, photo.day)].join(', ');

/// All the meal pictures, the newest first.
class MealPhotosScreen extends StatefulWidget {
  final PickPhoto? pick;

  const MealPhotosScreen({super.key, this.pick});

  static Future<void> open(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const MealPhotosScreen()));

  /// One picture, large.
  static Future<void> openPhoto(
    BuildContext context,
    MealAlbum album,
    MealPhoto photo,
    ProfileStamp stamp,
  ) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => _MealPhotoPage(album, photo, stamp),
    ),
  );

  @override
  State<MealPhotosScreen> createState() => _MealPhotosScreenState();
}

class _MealPhotosScreenState extends State<MealPhotosScreen> {
  final _stamp = ProfileStamp.now();

  Future<void> _add(Future<void> Function() reload) async {
    final today = await loadToday();
    if (!mounted) return;
    final added = await addMealPhoto(
      context,
      day: today,
      startedOn: _stamp,
      pick: widget.pick,
    );
    if (added && mounted) await reload();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.mealPhotos)),
      body: SafeArea(
        child: LoadOrRetry(
          load: () => locator<MealPhotoRepository>().getAlbum(),
          // Also loads again on the way back from a picture.
          refreshOn: locator<HiveDBProvider>(),
          builder: (context, album, reload) => ListView(
            padding: const EdgeInsets.all(Dimens.spacing16),
            children: [
              Text(
                l10n.mealPhotosPrivate,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: Dimens.spacing12),
              Semantics(
                identifier: 'meal-photos-add',
                child: FilledButton.icon(
                  icon: const Icon(Icons.add_a_photo_rounded),
                  label: Text(l10n.mealPhotoAdd),
                  onPressed: () => _add(reload),
                ),
              ),
              const SizedBox(height: Dimens.spacing16),
              if (album.photos.isEmpty)
                Text(l10n.mealPhotosEmpty, textAlign: TextAlign.center)
              else
                PhotoGrid([
                  for (final (index, photo) in album.photos.indexed)
                    Semantics(
                      identifier: 'meal-photo-${index + 1}',
                      button: true,
                      child: InkWell(
                        borderRadius: Dimens.borderRadiusM,
                        onTap: () async {
                          await MealPhotosScreen.openPhoto(
                            context,
                            album,
                            photo,
                            _stamp,
                          );
                          if (mounted) await reload();
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: Dimens.spacing4,
                          children: [
                            AspectRatio(
                              aspectRatio: 1,
                              child: ClipRRect(
                                borderRadius: Dimens.borderRadiusM,
                                child: PhotoView(
                                  album.fileOf(photo),
                                  label: _labelOf(context, photo),
                                  width: 400,
                                ),
                              ),
                            ),
                            ExcludeSemantics(
                              child: Text(
                                _labelOf(context, photo),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ]),
            ],
          ),
        ),
      ),
    );
  }
}

/// One picture, to look at or delete.
class _MealPhotoPage extends StatelessWidget {
  final MealAlbum album;
  final MealPhoto photo;
  final ProfileStamp stamp;

  const _MealPhotoPage(this.album, this.photo, this.stamp);

  Future<void> _delete(BuildContext context) async {
    final sure = await confirmDelete(
      context,
      physiqueStringsOf(context).photoDeleteAsk,
    );
    if (!sure || !context.mounted) return;
    final deleted = await saveOrTell(
      context,
      () => locator<MealPhotoRepository>().delete(photo, startedOn: stamp),
    );
    if (!deleted) return;
    // Else the picture would stay in memory.
    imageCache
      ..clear()
      ..clearLiveImages();
    if (context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(photoDay(context, photo.day)),
      actions: [
        Semantics(
          identifier: 'meal-photo-delete',
          child: IconButton(
            tooltip: physiqueStringsOf(context).photoDelete,
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => _delete(context),
          ),
        ),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: InteractiveViewer(
              maxScale: 5,
              child: SizedBox.expand(
                child: PhotoView(
                  album.fileOf(photo),
                  label: _labelOf(context, photo),
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
          if (photo.name case final name?)
            Padding(
              padding: const EdgeInsets.all(Dimens.spacing16),
              child: Text(name, textAlign: TextAlign.center),
            ),
        ],
      ),
    ),
  );
}
