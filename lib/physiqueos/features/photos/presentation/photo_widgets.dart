// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/features/photos/domain/progress_photo.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

extension PhotoAngleLabel on PhotoAngle {
  String label(PhysiqueStrings l10n) => switch (this) {
    PhotoAngle.front => l10n.photoFront,
    PhotoAngle.side => l10n.photoSide,
    PhotoAngle.back => l10n.photoBack,
  };
}

String photoDay(BuildContext context, DateTime day) => DateFormat.yMMMd(
  Localizations.localeOf(context).toLanguageTag(),
).format(day);

/// "Front, Oct 14, 2026"
String photoLabel(BuildContext context, ProgressPhoto photo) {
  final l10n = physiqueStringsOf(context);
  return l10n.photoLabel(photo.angle.label(l10n), photoDay(context, photo.day));
}

/// Once one was deleted: it would stay in memory.
void forgetPictures() => imageCache
  ..clear()
  ..clearLiveImages();

/// A photo's picture. Shows an icon when the file is gone or broken; the error
/// is not logged, because it has the path in it.
class PhotoView extends StatelessWidget {
  final File file;
  final String label;
  final BoxFit fit;

  /// How wide to decode it, in pixels. Null for as large as it is.
  final int? width;

  const PhotoView(
    this.file, {
    super.key,
    required this.label,
    this.fit = BoxFit.cover,
    this.width,
  });

  @override
  Widget build(BuildContext context) => Image.file(
    file,
    fit: fit,
    cacheWidth: width,
    semanticLabel: label,
    gaplessPlayback: true,
    errorBuilder: (context, _, _) => ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          Icons.broken_image_rounded,
          semanticLabel: physiqueStringsOf(context).photoGone,
        ),
      ),
    ),
  );
}

/// A small photo with its angle and day, to open or to choose.
class PhotoTile extends StatelessWidget {
  final ProgressPhoto photo;
  final File file;
  final String id;
  final bool isSelected;
  final VoidCallback onTap;

  const PhotoTile({
    super.key,
    required this.photo,
    required this.file,
    required this.id,
    required this.onTap,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      identifier: id,
      button: true,
      selected: isSelected,
      child: InkWell(
        borderRadius: Dimens.borderRadiusM,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 3 / 4,
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: const BoxDecoration(
                  borderRadius: Dimens.borderRadiusM,
                ),
                foregroundDecoration: BoxDecoration(
                  borderRadius: Dimens.borderRadiusM,
                  border: Border.all(
                    color: isSelected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outlineVariant,
                    width: isSelected ? 3 : 1,
                  ),
                ),
                child: SizedBox.expand(
                  child: PhotoView(
                    file,
                    label: photoLabel(context, photo),
                    width: 400,
                  ),
                ),
              ),
            ),
            const SizedBox(height: Dimens.spacing4),
            ExcludeSemantics(
              child: Text(
                '${photo.angle.label(physiqueStringsOf(context))}\n'
                '${photoDay(context, photo.day)}',
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Photos in rows of three, each row as high as it needs with large text.
class PhotoGrid extends StatelessWidget {
  final List<Widget> tiles;

  const PhotoGrid(this.tiles, {super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, space) {
      const gap = Dimens.spacing8;
      final columns = (space.maxWidth / 140).ceil().clamp(2, 6);
      final width = (space.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: Dimens.spacing12,
        children: [
          for (final tile in tiles)
            SizedBox(width: width.floorToDouble(), child: tile),
        ],
      );
    },
  );
}
