// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/id_generator.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/photo_repository.dart';
import 'package:opennutritracker/physiqueos/features/photos/domain/progress_photo.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/photo_widgets.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The angle and the day of a photo, a new one or one already there.
class PhotoDetailsScreen extends StatefulWidget {
  final File file;
  final DateTime today;

  /// Null for a new one.
  final ProgressPhoto? photo;
  final PhotoAngle angle;

  const PhotoDetailsScreen._({
    required this.file,
    required this.today,
    required this.photo,
    required this.angle,
  });

  /// Stores the picture at [path] once the user saves.
  static Future<void> openNew(
    BuildContext context, {
    required String path,
    required DateTime today,
    PhotoAngle? angle,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PhotoDetailsScreen._(
        file: File(path),
        today: today,
        photo: null,
        angle: angle ?? PhotoAngle.front,
      ),
    ),
  );

  /// Returns the photo as changed, or null.
  static Future<ProgressPhoto?> openEdit(
    BuildContext context, {
    required File file,
    required ProgressPhoto photo,
    required DateTime today,
  }) => Navigator.of(context).push(
    MaterialPageRoute<ProgressPhoto>(
      builder: (_) => PhotoDetailsScreen._(
        file: file,
        today: today,
        photo: photo,
        angle: photo.angle,
      ),
    ),
  );

  @override
  State<PhotoDetailsScreen> createState() => _PhotoDetailsScreenState();
}

class _PhotoDetailsScreenState extends State<PhotoDetailsScreen> {
  final _stamp = ProfileStamp.now();
  late PhotoAngle _angle = widget.angle;
  late DateTime _day = widget.photo?.day ?? widget.today;
  bool _busy = false;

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
    final photo = ProgressPhoto(
      id: widget.photo?.id ?? IdGenerator.getUniqueID(),
      day: _day,
      angle: _angle,
    );
    final photos = locator<PhotoRepository>();
    final saved = await saveOrTell(
      context,
      () => widget.photo == null
          ? photos.add(photo, widget.file.path, startedOn: _stamp)
          : photos.update(photo, startedOn: _stamp),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (saved) Navigator.pop(context, photo);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final texts = Theme.of(context).textTheme;
    return Scaffold(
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
                widget.file,
                label: _angle.label(l10n),
                fit: BoxFit.contain,
                width: 800,
              ),
            ),
            const SizedBox(height: Dimens.spacing24),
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
    );
  }
}
