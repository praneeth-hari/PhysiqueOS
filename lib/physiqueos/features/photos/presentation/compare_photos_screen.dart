// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/brand/physiqueos_logo.dart';
import 'package:opennutritracker/physiqueos/core/utils/temporary_pictures.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/photo_repository.dart';
import 'package:opennutritracker/physiqueos/features/photos/domain/progress_photo.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/photo_widgets.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_plan.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';
import 'package:share_plus/share_plus.dart';

/// Two photos of the same angle, side by side.
class ComparePhotosScreen extends StatefulWidget {
  final PhotoAlbum album;
  final SharePlus? sharePlus;

  const ComparePhotosScreen({super.key, required this.album, this.sharePlus});

  static Future<void> open(BuildContext context, PhotoAlbum album) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ComparePhotosScreen(album: album),
        ),
      );

  @override
  State<ComparePhotosScreen> createState() => _ComparePhotosScreenState();
}

class _ComparePhotosScreenState extends State<ComparePhotosScreen> {
  static final _log = Logger('ComparePhotosScreen');

  final _picture = GlobalKey();
  final _shareButton = GlobalKey();
  bool _isSharing = false;

  /// The angles with photos of two days.
  late final _angles = [
    for (final angle in PhotoAngle.values)
      if (_of(angle).map((photo) => photo.day).toSet().length > 1) angle,
  ];
  late ProgressPhoto _before;
  late ProgressPhoto _after;

  List<ProgressPhoto> _of(PhotoAngle angle) => [
    for (final photo in widget.album.photos)
      if (photo.angle == angle) photo,
  ];

  @override
  void initState() {
    super.initState();
    if (_angles.isNotEmpty) _choose(_angles.first);
  }

  /// The first photo next to the latest.
  void _choose(PhotoAngle angle) {
    final photos = _of(angle);
    _after = photos.first;
    _before = photos.last;
  }

  Future<void> _pick({required bool isBefore}) async {
    final l10n = physiqueStringsOf(context);
    final other = isBefore ? _after : _before;
    final choices = [
      for (final photo in _of(other.angle))
        if (isBefore
            ? photo.day.isBefore(other.day)
            : photo.day.isAfter(other.day))
          photo,
    ];
    final picked = await showModalBottomSheet<ProgressPhoto>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          Dimens.spacing16,
          0,
          Dimens.spacing16,
          Dimens.spacing24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Dimens.spacing12,
          children: [
            Text(
              isBefore ? l10n.photoChooseBefore : l10n.photoChooseAfter,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            PhotoGrid([
              for (final (index, photo) in choices.indexed)
                PhotoTile(
                  id: 'compare-photo-${index + 1}',
                  photo: photo,
                  file: widget.album.fileOf(photo),
                  isSelected: photo == (isBefore ? _before : _after),
                  onTap: () => Navigator.pop(context, photo),
                ),
            ]),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => isBefore ? _before = picked : _after = picked);
  }

  Future<void> _share() async {
    if (_isSharing) return;
    final l10n = physiqueStringsOf(context);
    final messenger = ScaffoldMessenger.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(l10n.photosShareAsk),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(S.of(context).dialogCancelLabel),
          ),
          Semantics(
            identifier: 'compare-share-yes',
            child: TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.photosShareYes),
            ),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    setState(() => _isSharing = true);
    try {
      await sharePicture(
        _picture,
        name: 'physiqueos-progress',
        button: _shareButton,
        sharePlus: widget.sharePlus,
      );
    } on Object catch (e) {
      // The error can have the picture's path in it.
      _log.warning('Could not share a comparison: ${e.runtimeType}');
      messenger.showSnackBar(SnackBar(content: Text(l10n.photosShareFailed)));
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.photosCompare)),
      body: SafeArea(
        child: _angles.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(Dimens.spacing24),
                  child: Text(
                    l10n.photosCompareNeed,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            // The picture does not scroll: a finger on it moves the photo.
            : LayoutBuilder(
                builder: (context, space) => Column(
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: space.maxHeight * 0.6,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          Dimens.spacing16,
                          Dimens.spacing8,
                          Dimens.spacing16,
                          0,
                        ),
                        child: _pictures(),
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(Dimens.spacing16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: Dimens.spacing12,
                          children: _controls(context, l10n),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _pictures() => FittedBox(
    child: ClipRRect(
      borderRadius: const BorderRadius.all(Radius.circular(36)),
      child: RepaintBoundary(
        key: _picture,
        child: ComparisonPicture(
          album: widget.album,
          before: _before,
          after: _after,
        ),
      ),
    ),
  );

  List<Widget> _controls(BuildContext context, PhysiqueStrings l10n) {
    final texts = Theme.of(context).textTheme;
    final photos = _of(_after.angle);
    return [
      Wrap(
        spacing: Dimens.spacing8,
        children: [
          for (final angle in _angles)
            Semantics(
              identifier: 'compare-angle-${angle.name}',
              child: ChoiceChip(
                label: Text(angle.label(l10n)),
                selected: _after.angle == angle,
                onSelected: (_) => setState(() => _choose(angle)),
              ),
            ),
        ],
      ),
      Text(
        l10n.photosBetween(daysBetween(_before.day, _after.day)),
        textAlign: TextAlign.center,
        style: texts.titleMedium,
      ),
      Text(
        l10n.photosAlign,
        textAlign: TextAlign.center,
        style: texts.bodySmall,
      ),
      Wrap(
        spacing: Dimens.spacing8,
        alignment: WrapAlignment.center,
        children: [
          for (final span in PhotoSpan.values)
            if (photoBefore(photos, _after, span) case final photo?)
              Semantics(
                identifier: 'compare-span-${span.months ?? 'first'}',
                child: ChoiceChip(
                  label: Text(switch (span.months) {
                    final months? => l10n.photoSpanMonths(months),
                    null => l10n.photoSpanFirst,
                  }),
                  selected: _before == photo,
                  onSelected: (_) => setState(() => _before = photo),
                ),
              ),
        ],
      ),
      for (final isBefore in [true, false])
        Semantics(
          identifier: isBefore ? 'compare-before' : 'compare-after',
          child: OutlinedButton(
            onPressed: () => _pick(isBefore: isBefore),
            child: Text(
              isBefore ? l10n.photoChooseBefore : l10n.photoChooseAfter,
            ),
          ),
        ),
      Semantics(
        identifier: 'compare-share',
        child: FilledButton.icon(
          key: _shareButton,
          icon: const Icon(Icons.ios_share_rounded),
          label: Text(l10n.photosShare),
          onPressed: _isSharing ? null : _share,
        ),
      ),
    ];
  }
}

/// The comparison as it is shared, in pixels: two frames of the same shape.
class ComparisonPicture extends StatelessWidget {
  static const size = Size(1080, 860);

  final PhotoAlbum album;
  final ProgressPhoto before;
  final ProgressPhoto after;

  const ComparisonPicture({
    super.key,
    required this.album,
    required this.before,
    required this.after,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return MediaQuery.withNoTextScaling(
      child: Container(
        width: size.width,
        height: size.height,
        color: PhysiqueOSBrandColors.ink,
        child: Row(
          spacing: 12,
          children: [
            _side(context, l10n.photoBefore, before),
            _side(context, l10n.photoAfter, after),
          ],
        ),
      ),
    );
  }

  Widget _side(BuildContext context, String title, ProgressPhoto photo) =>
      Expanded(
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: 3 / 4,
              child: _Frame(
                // Another photo starts unmoved.
                key: ValueKey(photo.id),
                file: album.fileOf(photo),
                label: '$title: ${photoLabel(context, photo)}',
              ),
            ),
            Expanded(
              child: Center(
                child: Text.rich(
                  TextSpan(
                    text: '$title\n',
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFF5F6F4),
                    ),
                    children: [
                      TextSpan(
                        text: photoDay(context, photo.day),
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFFAAB2B9),
                        ),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      );
}

/// Moves and enlarges the view of a photo. Never the photo, nor its
/// proportions.
class _Frame extends StatelessWidget {
  final File file;
  final String label;

  const _Frame({super.key, required this.file, required this.label});

  @override
  Widget build(BuildContext context) => InteractiveViewer(
    maxScale: 4,
    child: SizedBox.expand(child: PhotoView(file, label: label)),
  );
}
