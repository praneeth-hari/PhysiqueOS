// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/id_generator.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/dialogs.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/core/utils/temporary_pictures.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/photo_repository.dart';
import 'package:opennutritracker/physiqueos/features/photos/domain/progress_photo.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/photo_widgets.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/photos_screen.dart';
import 'package:opennutritracker/physiqueos/features/you/adjust_picture_screen.dart';
import 'package:path_provider/path_provider.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The angle and the day of a photo, a new one or one already there.
class PhotoDetailsScreen extends StatefulWidget {
  final File file;
  final DateTime today;

  /// Null for a new one.
  final ProgressPhoto? photo;
  final PhotoAngle angle;
  final PickPhoto? pick;

  const PhotoDetailsScreen._({
    required this.file,
    required this.today,
    required this.photo,
    required this.angle,
    required this.pick,
  });

  /// Stores the picture at [path] once the user saves.
  static Future<void> openNew(
    BuildContext context, {
    required String path,
    required DateTime today,
    PhotoAngle? angle,
    PickPhoto? pick,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PhotoDetailsScreen._(
        file: File(path),
        today: today,
        photo: null,
        angle: angle ?? PhotoAngle.front,
        pick: pick,
      ),
    ),
  );

  /// Returns the photo as changed, or null.
  static Future<ProgressPhoto?> openEdit(
    BuildContext context, {
    required File file,
    required ProgressPhoto photo,
    required DateTime today,
    PickPhoto? pick,
  }) => Navigator.of(context).push(
    MaterialPageRoute<ProgressPhoto>(
      builder: (_) => PhotoDetailsScreen._(
        file: file,
        today: today,
        photo: photo,
        angle: photo.angle,
        pick: pick,
      ),
    ),
  );

  @override
  State<PhotoDetailsScreen> createState() => _PhotoDetailsScreenState();
}

class _PhotoDetailsScreenState extends State<PhotoDetailsScreen> {
  static final _log = Logger('PhotoDetailsScreen');

  final _stamp = ProfileStamp.now();
  late PhotoAngle _angle = widget.angle;
  late DateTime _day = widget.photo?.day ?? widget.today;

  /// The picture to store in place of the one that was opened, as a copy in
  /// the app's temporary folder.
  File? _changed;
  bool _busy = false;

  File get _file => _changed ?? widget.file;

  bool get _hasChanges => switch (widget.photo) {
    final photo? =>
      _changed != null || _angle != photo.angle || _day != photo.day,
    null => true,
  };

  @override
  void dispose() {
    // Else it is still being read.
    if (!_busy) unawaited(_drop());
    super.dispose();
  }

  Future<void> _drop() async {
    if (_changed case final changed?) await deletePickedCopy(changed.path);
  }

  Future<void> _use(File? changed) async {
    if (changed == null) return;
    if (!mounted) return deletePickedCopy(changed.path);
    final before = _changed;
    setState(() => _changed = changed);
    if (before != null) await deletePickedCopy(before.path);
  }

  Future<void> _change(Future<File?> Function() get) async {
    if (_busy) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final failed = physiqueStringsOf(context).photosPickFailed;
    try {
      await _use(await get());
    } on Object catch (e) {
      // The error can have the photo's path in it.
      _log.warning('Could not change a photo: ${e.runtimeType}');
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      } else {
        await _drop();
      }
    }
  }

  Future<File?> _adjusted() async {
    final part = await AdjustPictureScreen.open(
      context,
      _file.path,
      isRound: false,
    );
    if (part == null) return null;
    final folder = await getTemporaryDirectory();
    return File(
      '${folder.path}/${IdGenerator.getUniqueID()}.png',
    ).writeAsBytes(part, flush: true);
  }

  Future<File?> _another() async {
    final source = await askPhotoSource(context);
    if (source == null) return null;
    final pick =
        widget.pick ?? (source) => ImagePicker().pickImage(source: source);
    final picked = await pick(source);
    return picked == null ? null : File(picked.path);
  }

  Future<void> _pickDay() async {
    final today = widget.today;
    final day = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2000),
      lastDate: _day.isAfter(today) ? _day : today,
    );
    if (day != null && mounted) setState(() => _day = day);
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    final before = widget.photo;
    final photo = ProgressPhoto(
      id: before == null || _changed != null
          ? IdGenerator.getUniqueID()
          : before.id,
      day: _day,
      angle: _angle,
    );
    final photos = locator<PhotoRepository>();
    final saved = await saveOrTell(
      context,
      () => before == null
          ? photos.add(photo, _file.path, startedOn: _stamp)
          : _changed == null
          ? photos.update(photo, startedOn: _stamp)
          : photos.replace(before, photo, _file.path, startedOn: _stamp),
    );
    if (saved && _changed != null) forgetPictures();
    if (!mounted) return _drop();
    setState(() => _busy = false);
    if (saved) Navigator.pop(context, photo);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final texts = Theme.of(context).textTheme;
    return AskBeforeLeaving(
      hasChanges: _hasChanges && !_busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.photo == null ? l10n.photoNew : l10n.photoEdit),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(Dimens.spacing16),
            children: [
              SizedBox(
                height: 320,
                child: PhotoView(
                  _file,
                  label: _angle.label(l10n),
                  fit: BoxFit.contain,
                  width: 800,
                ),
              ),
              const SizedBox(height: Dimens.spacing8),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: Dimens.spacing8,
                children: [
                  for (final (id, icon, label, get) in [
                    (
                      'photo-adjust',
                      Icons.crop_rotate_rounded,
                      l10n.pictureAdjust,
                      _adjusted,
                    ),
                    (
                      'photo-another',
                      Icons.photo_library_rounded,
                      l10n.photoAnother,
                      _another,
                    ),
                  ])
                    Semantics(
                      identifier: id,
                      child: TextButton.icon(
                        icon: Icon(icon),
                        label: Text(label),
                        onPressed: _busy ? null : () => _change(get),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: Dimens.spacing16),
              Text(l10n.photoAngle, style: texts.titleMedium),
              const SizedBox(height: Dimens.spacing8),
              Wrap(
                spacing: Dimens.spacing8,
                children: [
                  for (final angle in PhotoAngle.values)
                    Semantics(
                      identifier: 'photo-angle-${angle.name}',
                      child: ChoiceChip(
                        label: Text(angle.label(l10n)),
                        selected: _angle == angle,
                        onSelected: (_) => setState(() => _angle = angle),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: Dimens.spacing16),
              Semantics(
                identifier: 'photo-day',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today_rounded),
                  title: Text(l10n.photoDay),
                  subtitle: Text(photoDay(context, _day)),
                  trailing: const Icon(Icons.edit_rounded),
                  onTap: _pickDay,
                ),
              ),
              const SizedBox(height: Dimens.spacing24),
              Semantics(
                identifier: 'photo-save',
                child: FilledButton(
                  onPressed: _busy ? null : _save,
                  child: Text(S.of(context).buttonSaveLabel),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
