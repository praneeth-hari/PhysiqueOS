// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/meal_template.dart';

/// A food of a day: logged, planned, or both.
class TimelineEntry {
  final IntakeEntity? intake;
  final TemplateItem? planned;

  const TimelineEntry({this.intake, this.planned});

  bool get isLogged => intake != null;

  IntakeTypeEntity get type => intake?.type ?? planned!.type;

  String? get name => intake?.meal.name ?? planned?.meal.name;

  double get kcal => intake?.totalKcal ?? planned!.kcal;

  double get protein => intake?.totalProteinsGram ?? planned!.protein;
}

/// What was eaten in a day and what the plan still has for it, in time order.
///
/// The app does not know when a food was eaten, only for which meal. So the
/// order is the plan's, and a food that is not in the plan goes to the others
/// of its meal.
class DayTimeline {
  final List<TimelineEntry> entries;

  const DayTimeline._(this.entries);

  factory DayTimeline.of({
    required List<IntakeEntity> intakes,
    required List<TemplateItem> plan,

    /// Whether what is planned but not logged is listed.
    required bool showsPlanned,
  }) {
    final rest = [...intakes];
    final entries = <TimelineEntry>[];
    for (final item in plan) {
      final intake = rest.firstWhereOrNull((intake) => _isSame(intake, item));
      rest.remove(intake);
      entries.add(TimelineEntry(intake: intake, planned: item));
    }
    for (final intake in rest.sortedBy<num>((i) => _order(i.type))) {
      final same = entries.lastIndexWhere((entry) => entry.type == intake.type);
      final later = entries.indexWhere(
        (entry) => _order(entry.type) > _order(intake.type),
      );
      entries.insert(
        same >= 0
            ? same + 1
            : later >= 0
            ? later
            : entries.length,
        TimelineEntry(intake: intake),
      );
    }
    return DayTimeline._([
      for (final entry in entries)
        if (showsPlanned || entry.isLogged) entry,
    ]);
  }

  /// What to log next: what follows the last food that was logged, or else
  /// the first one that was left out.
  TimelineEntry? get next {
    final last = entries.lastIndexWhere((entry) => entry.isLogged);
    return entries.skip(last + 1).firstOrNull ??
        entries.firstWhereOrNull((entry) => !entry.isLogged);
  }

  static bool _isSame(IntakeEntity intake, TemplateItem item) =>
      item.meal.code == null
      ? intake.meal.name == item.meal.name
      : intake.meal.code == item.meal.code;

  static int _order(IntakeTypeEntity type) => switch (type) {
    IntakeTypeEntity.breakfast => 0,
    IntakeTypeEntity.lunch => 1,
    IntakeTypeEntity.snack => 2,
    IntakeTypeEntity.dinner => 3,
  };
}
