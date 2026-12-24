// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/core/utils/temporary_pictures.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/photo_repository.dart';
import 'package:opennutritracker/physiqueos/features/photos/domain/progress_photo.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/compare_photos_screen.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/photo_details_screen.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/photo_screen.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/photo_widgets.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/training_week_loader.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Returns null when the user took or chose none.
typedef PickPhoto = Future<XFile?> Function(ImageSource source);

/// The camera or the gallery; null when neither. With [onRemove] it offers to
/// take the picture there is away.
Future<ImageSource?> askPhotoSource(
  BuildContext context, {
  VoidCallback? onRemove,
}) => showModalBottomSheet<ImageSource>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) {
    final l10n = physiqueStringsOf(context);
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              identifier: 'photos-camera',
              child: ListTile(
                leading: const Icon(Icons.photo_camera_rounded),
                title: Text(l10n.photosCamera),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
            ),
            Semantics(
              identifier: 'photos-gallery',
              child: ListTile(
                leading: const Icon(Icons.photo_library_rounded),
                title: Text(l10n.photosGallery),
                subtitle: Text(l10n.photosGalleryHelp),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
            ),
            if (onRemove != null)
              Semantics(
                identifier: 'photos-remove',
                child: ListTile(
                  leading: const Icon(Icons.delete_outline_rounded),
                  title: Text(S.of(context).profileImageRemove),
                  onTap: () {
                    onRemove();
                    Navigator.pop(context);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  },
);

typedef _Loaded = ({PhotoAlbum album, bool isInBackup});

/// The progress photos by month, the newest first.
class PhotosScreen extends StatefulWidget {
  final PickPhoto? pick;

  const PhotosScreen({super.key, this.pick});

  static Future<void> open(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const PhotosScreen()));

  @override
  State<PhotosScreen> createState() => _PhotosScreenState();
}

class _PhotosScreenState extends State<PhotosScreen> {
  static final _log = Logger('PhotosScreen');

  final _stamp = ProfileStamp.now();
  PhotoAngle? _angle;
  bool _isPicking = false;

  static Future<_Loaded> _load() async {
    final photos = locator<PhotoRepository>();
    return (
      album: await photos.getAlbum(),
      isInBackup: await photos.isInBackup(),
    );
  }

  Future<void> _add() async {
    if (_isPicking) return;
    final source = await askPhotoSource(context);
    if (source == null || !mounted) return;
    _isPicking = true;
    final messenger = ScaffoldMessenger.of(context);
    final failed = physiqueStringsOf(context).photosPickFailed;
    try {
      final pick =
          widget.pick ?? (source) => ImagePicker().pickImage(source: source);
      final picked = await pick(source);
      if (picked == null) return;
      final today = await loadToday();
      if (mounted) {
        await PhotoDetailsScreen.openNew(
          context,
          path: picked.path,
          today: today,
          angle: _angle,
        );
      }
      await deletePickedCopy(picked.path);
    } on Object catch (e) {
      // The error can have the photo's path in it.
      _log.warning('Could not open a photo: ${e.runtimeType}');
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    } finally {
      _isPicking = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.photos)),
      body: SafeArea(
        child: LoadOrRetry(
          load: _load,
          // Also loads again on the way back from a photo.
          refreshOn: locator<HiveDBProvider>(),
          builder: _page,
        ),
      ),
    );
  }

  Widget _page(
    BuildContext context,
    _Loaded data,
    Future<void> Function() reload,
  ) {
    final l10n = physiqueStringsOf(context);
    final texts = Theme.of(context).textTheme;
    final album = data.album;
    final shown = [
      for (final photo in album.photos)
        if (_angle == null || photo.angle == _angle) photo,
    ];
    final months = shown.groupListsBy(
      (photo) => DateTime(photo.day.year, photo.day.month),
    );
    final locale = Localizations.localeOf(context).toLanguageTag();
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Dimens.spacing16,
        Dimens.spacing8,
        Dimens.spacing16,
        Dimens.spacing24,
      ),
      children: [
        Row(
          spacing: Dimens.spacing8,
          children: [
            const Icon(Icons.lock_rounded, size: 18),
            Expanded(child: Text(l10n.photosPrivate, style: texts.bodySmall)),
          ],
        ),
        const SizedBox(height: Dimens.spacing16),
        Semantics(
          identifier: 'photos-add',
          child: FilledButton.icon(
            icon: const Icon(Icons.add_a_photo_rounded),
            label: Text(l10n.photosAdd),
            onPressed: _add,
          ),
        ),
        if (album.photos.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Dimens.spacing24),
            child: Text(l10n.photosEmpty, textAlign: TextAlign.center),
          )
        else ...[
          const SizedBox(height: Dimens.spacing8),
          Semantics(
            identifier: 'photos-compare',
            child: OutlinedButton.icon(
              icon: const Icon(Icons.compare_rounded),
              label: Text(l10n.photosCompare),
              onPressed: () => ComparePhotosScreen.open(context, album),
            ),
          ),
          const SizedBox(height: Dimens.spacing16),
          Wrap(
            spacing: Dimens.spacing8,
            children: [
              for (final angle in [null, ...PhotoAngle.values])
                Semantics(
                  identifier: 'photos-angle-${angle?.name ?? 'all'}',
                  child: ChoiceChip(
                    label: Text(angle?.label(l10n) ?? l10n.photosAll),
                    selected: _angle == angle,
                    onSelected: (_) => setState(() => _angle = angle),
                  ),
                ),
            ],
          ),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Dimens.spacing24),
              child: Text(l10n.photosNone, textAlign: TextAlign.center),
            ),
          for (final MapEntry(key: month, value: photos) in months.entries) ...[
            Padding(
              padding: const EdgeInsets.only(
                top: Dimens.spacing24,
                bottom: Dimens.spacing8,
              ),
              child: Text(
                DateFormat.yMMMM(locale).format(month),
                style: texts.titleMedium,
              ),
            ),
            PhotoGrid([
              for (final photo in photos)
                PhotoTile(
                  id: 'photos-photo-${shown.indexOf(photo) + 1}',
                  photo: photo,
                  file: album.fileOf(photo),
                  onTap: () => PhotoScreen.open(context, album, photo),
                ),
            ]),
          ],
        ],
        const SizedBox(height: Dimens.spacing24),
        Semantics(
          identifier: 'photos-backup',
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.photosBackup),
            subtitle: Text(l10n.photosBackupHelp),
            value: data.isInBackup,
            onChanged: (isIncluded) async {
              final saved = await saveOrTell(
                context,
                () => locator<PhotoRepository>().setInBackup(
                  isIncluded,
                  startedOn: _stamp,
                ),
              );
              if (saved) await reload();
            },
          ),
        ),
      ],
    );
  }
}
