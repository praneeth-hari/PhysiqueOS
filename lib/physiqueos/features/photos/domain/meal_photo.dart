// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:opennutritracker/physiqueos/features/workouts/domain/training_plan.dart';

/// A picture the user took of a meal. The picture is a file of its own
/// (`MealPhotoRepository`); this is what is known about it.
class MealPhoto {
  final String id;
  final DateTime day;

  /// Which meal it shows, the same however much of it was eaten. Null for a
  /// picture of no meal in particular.
  final String? meal;
  final String? name;

  const MealPhoto({required this.id, required this.day, this.meal, this.name});

  factory MealPhoto.fromJson(String id, Map<String, dynamic> json) => MealPhoto(
    id: id,
    day: DateTime.parse(json['day'] as String),
    meal: json['meal'] as String?,
    name: json['name'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'day': dayKey(day),
    'meal': ?meal,
    'name': ?name,
  };
}
