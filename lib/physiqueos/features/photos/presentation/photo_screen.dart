// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/presentation/dialogs.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/photo_repository.dart';
import 'package:opennutritracker/physiqueos/features/photos/domain/progress_photo.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/photo_details_screen.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/photo_widgets.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/training_week_loader.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// One photo, to look at, change or delete.
class PhotoScreen extends StatefulWidget {
  final PhotoAlbum album;
  final ProgressPhoto photo;

  const PhotoScreen({super.key, required this.album, required this.photo});

  static Future<void> open(
    BuildContext context,
    PhotoAlbum album,
    ProgressPhoto photo,
  ) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PhotoScreen(album: album, photo: photo),
    ),
  );

  @override
  State<PhotoScreen> createState() => _PhotoScreenState();
}

class _PhotoScreenState extends State<PhotoScreen> {
  final _stamp = ProfileStamp.now();
  late ProgressPhoto _photo = widget.photo;
  late final _file = widget.album.fileOf(widget.photo);

  Future<void> _edit() async {
    final today = await loadToday();
    if (!mounted) return;
    final changed = await PhotoDetailsScreen.openEdit(
      context,
      file: _file,
      photo: _photo,
      today: today,
    );
    if (changed != null && mounted) setState(() => _photo = changed);
  }

  Future<void> _delete() async {
    final sure = await confirmDelete(
      context,
      physiqueStringsOf(context).photoDeleteAsk,
    );
    if (!sure || !mounted) return;
    final deleted = await saveOrTell(
      context,
      () => locator<PhotoRepository>().delete(_photo, startedOn: _stamp),
    );
    if (!deleted) return;
    // Else the picture would stay in memory.
    imageCache
      ..clear()
      ..clearLiveImages();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(photoDay(context, _photo.day)),
        actions: [
          Semantics(
            identifier: 'photo-edit',
            child: IconButton(
              tooltip: l10n.photoEdit,
              icon: const Icon(Icons.edit_rounded),
              onPressed: _edit,
            ),
          ),
          Semantics(
            identifier: 'photo-delete',
            child: IconButton(
              tooltip: l10n.photoDelete,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: _delete,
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
                    _file,
                    label: photoLabel(context, _photo),
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(Dimens.spacing16),
              child: Text(
                _photo.angle.label(l10n),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
