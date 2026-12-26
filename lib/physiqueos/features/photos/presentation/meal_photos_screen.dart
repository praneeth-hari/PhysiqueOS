// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/generated/l10n.dart';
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

  /// One picture, large. A swipe goes on to the others [among] them.
  static Future<void> openPhoto(
    BuildContext context,
    MealAlbum album,
    MealPhoto photo,
    ProfileStamp stamp, {
    List<MealPhoto>? among,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => _MealPhotoPage(album, among ?? [photo], photo, stamp),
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
                            among: album.photos,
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

/// One picture, to look at, change or delete.
class _MealPhotoPage extends StatefulWidget {
  final MealAlbum album;
  final List<MealPhoto> photos;
  final MealPhoto first;
  final ProfileStamp stamp;

  const _MealPhotoPage(this.album, this.photos, this.first, this.stamp);

  @override
  State<_MealPhotoPage> createState() => _MealPhotoPageState();
}

class _MealPhotoPageState extends State<_MealPhotoPage> {
  late final _photos = [...widget.photos];
  late int _index = max(
    0,
    _photos.indexWhere((photo) => photo.id == widget.first.id),
  );
  late final _pages = PageController(initialPage: _index);

  /// While a picture is made larger, a drag moves it and does not turn over.
  bool _isZoomed = false;

  MealPhoto get _photo => _photos[_index];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _edit() async {
    final today = await loadToday();
    if (!mounted) return;
    final changed = await showDialog<MealPhoto>(
      context: context,
      builder: (_) => _MealPhotoDialog(photo: _photo, today: today),
    );
    if (changed == null || !mounted) return;
    final saved = await saveOrTell(
      context,
      () => locator<MealPhotoRepository>().update(
        changed,
        startedOn: widget.stamp,
      ),
    );
    if (saved && mounted) setState(() => _photos[_index] = changed);
  }

  Future<void> _delete() async {
    final sure = await confirmDelete(
      context,
      physiqueStringsOf(context).photoDeleteAsk,
    );
    if (!sure || !mounted) return;
    final deleted = await saveOrTell(
      context,
      () => locator<MealPhotoRepository>().delete(
        _photo,
        startedOn: widget.stamp,
      ),
    );
    if (!deleted) return;
    forgetPictures();
    if (!mounted) return;
    if (_photos.length == 1) return Navigator.pop(context);
    setState(() {
      _photos.removeAt(_index);
      _index = min(_index, _photos.length - 1);
      _isZoomed = false;
    });
    _pages.jumpToPage(_index);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(photoDay(context, _photo.day)),
      actions: [
        Semantics(
          identifier: 'meal-photo-edit',
          child: IconButton(
            tooltip: physiqueStringsOf(context).mealPhotoEdit,
            icon: const Icon(Icons.edit_rounded),
            onPressed: _edit,
          ),
        ),
        Semantics(
          identifier: 'meal-photo-delete',
          child: IconButton(
            tooltip: physiqueStringsOf(context).photoDelete,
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
            child: PageView.builder(
              controller: _pages,
              physics: _isZoomed ? const NeverScrollableScrollPhysics() : null,
              itemCount: _photos.length,
              onPageChanged: (index) => setState(() {
                _index = index;
                _isZoomed = false;
              }),
              itemBuilder: (context, index) => _ZoomablePhoto(
                key: ValueKey(_photos[index].id),
                file: widget.album.fileOf(_photos[index]),
                label: _labelOf(context, _photos[index]),
                onZoom: (isZoomed) {
                  if (isZoomed != _isZoomed) {
                    setState(() => _isZoomed = isZoomed);
                  }
                },
              ),
            ),
          ),
          if (_photo.name case final name?)
            Padding(
              padding: const EdgeInsets.all(Dimens.spacing16),
              child: Text(name, textAlign: TextAlign.center),
            ),
          if (_photos.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: Dimens.spacing12),
              child: Text(
                '${_index + 1} / ${_photos.length}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
    ),
  );
}

class _ZoomablePhoto extends StatefulWidget {
  final File file;
  final String label;
  final ValueChanged<bool> onZoom;

  const _ZoomablePhoto({
    super.key,
    required this.file,
    required this.label,
    required this.onZoom,
  });

  @override
  State<_ZoomablePhoto> createState() => _ZoomablePhotoState();
}

class _ZoomablePhotoState extends State<_ZoomablePhoto> {
  final _view = TransformationController();

  @override
  void dispose() {
    _view.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => InteractiveViewer(
    transformationController: _view,
    maxScale: 5,
    onInteractionEnd: (_) =>
        widget.onZoom(_view.value.getMaxScaleOnAxis() > 1.01),
    child: SizedBox.expand(
      child: PhotoView(widget.file, label: widget.label, fit: BoxFit.contain),
    ),
  );
}

/// The name and the day of [photo]. Returns it as changed.
class _MealPhotoDialog extends StatefulWidget {
  final MealPhoto photo;
  final DateTime today;

  const _MealPhotoDialog({required this.photo, required this.today});

  @override
  State<_MealPhotoDialog> createState() => _MealPhotoDialogState();
}

class _MealPhotoDialogState extends State<_MealPhotoDialog> {
  late final _name = TextEditingController(text: widget.photo.name);
  late DateTime _day = widget.photo.day;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDay() async {
    final day = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2000),
      lastDate: _day.isAfter(widget.today) ? _day : widget.today,
    );
    if (day != null && mounted) setState(() => _day = day);
  }

  void _save() {
    final name = _name.text.trim();
    Navigator.pop(
      context,
      MealPhoto(
        id: widget.photo.id,
        day: _day,
        meal: widget.photo.meal,
        name: name.isEmpty ? null : name,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return AlertDialog(
      title: Text(l10n.mealPhotoEdit),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Dimens.spacing12,
        children: [
          Semantics(
            identifier: 'meal-photo-name',
            child: TextField(
              controller: _name,
              maxLength: 80,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.mealPhotoName,
                counterText: '',
              ),
            ),
          ),
          Semantics(
            identifier: 'meal-photo-day',
            child: OutlinedButton.icon(
              icon: const Icon(Icons.calendar_today_rounded),
              label: Text(photoDay(context, _day)),
              onPressed: _pickDay,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(S.of(context).dialogCancelLabel),
        ),
        Semantics(
          identifier: 'meal-photo-save',
          child: TextButton(
            onPressed: _save,
            child: Text(S.of(context).buttonSaveLabel),
          ),
        ),
      ],
    );
  }
}
