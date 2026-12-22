// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_plan.dart';

/// Stored by name: append only.
enum PhotoAngle { front, side, back }

/// A photo of the user's body. The picture is a file of its own
/// (`PhotoRepository`); this is what is known about it.
class ProgressPhoto {
  final String id;
  final DateTime day;
  final PhotoAngle angle;

  const ProgressPhoto({
    required this.id,
    required this.day,
    required this.angle,
  });

  factory ProgressPhoto.fromJson(String id, Map<String, dynamic> json) =>
      ProgressPhoto(
        id: id,
        day: DateTime.parse(json['day'] as String),
        angle: PhotoAngle.values.byName(json['angle'] as String),
      );

  Map<String, dynamic> toJson() => {'day': dayKey(day), 'angle': angle.name};
}

/// The newest first; those of one day front, side, back.
List<ProgressPhoto> photosByDay(Iterable<ProgressPhoto> photos) =>
    photos.sorted((a, b) {
      final byDay = b.day.compareTo(a.day);
      if (byDay != 0) return byDay;
      final byAngle = a.angle.index.compareTo(b.angle.index);
      return byAngle != 0 ? byAngle : a.id.compareTo(b.id);
    });

/// How far back a comparison goes.
enum PhotoSpan {
  oneMonth(1),
  threeMonths(3),
  sixMonths(6),
  first(null);

  /// Null for as far as the photos go.
  final int? months;

  const PhotoSpan(this.months);
}

/// The photo to put before [after], of the same angle: the one closest to
/// [span] earlier, or null when none is within two weeks of that.
ProgressPhoto? photoBefore(
  Iterable<ProgressPhoto> photos,
  ProgressPhoto after,
  PhotoSpan span,
) {
  final earlier = photosByDay([
    for (final photo in photos)
      if (photo.angle == after.angle && photo.day.isBefore(after.day)) photo,
  ]);
  final months = span.months;
  if (months == null) return earlier.lastOrNull;
  final target = monthsBefore(after.day, months);
  int distance(ProgressPhoto photo) => daysBetween(target, photo.day).abs();
  final closest = minBy(earlier, distance);
  return closest == null || distance(closest) > 14 ? null : closest;
}

/// 28 February for one month before 31 March.
DateTime monthsBefore(DateTime day, int months) {
  final last = DateTime(day.year, day.month - months + 1, 0);
  return day.day > last.day ? last : DateTime(last.year, last.month, day.day);
}
