// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:opennutritracker/core/data/dbo/meal_dbo.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';

/// One food of a template. [meal] is a copy: editing or deleting the food
/// later does not change the template.
class TemplateItem {
  final MealEntity meal;

  /// In the food's own unit, as [IntakeEntity.amount].
  final double amount;
  final String unit;
  final IntakeTypeEntity type;

  /// When a plan says to eat it, in the plan's words: "1:30 pm".
  final String? when;

  const TemplateItem({
    required this.meal,
    required this.amount,
    required this.unit,
    required this.type,
    this.when,
  });

  factory TemplateItem.fromIntake(IntakeEntity intake) => TemplateItem(
    meal: intake.meal,
    amount: intake.amount,
    unit: intake.unit,
    type: intake.type,
  );

  factory TemplateItem.fromJson(Map<String, dynamic> json) {
    final amount = (json['amount'] as num).toDouble();
    if (!amount.isFinite || amount <= 0) {
      throw FormatException('Not an amount', amount);
    }
    return TemplateItem(
      meal: MealEntity.fromMealDBO(
        MealDBO.fromJson(json['meal'] as Map<String, dynamic>),
      ),
      amount: amount,
      unit: json['unit'] as String,
      type: IntakeTypeEntity.values.byName(json['type'] as String),
      when: json['when'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'meal': MealDBO.fromMealEntity(meal).toJson(),
    'amount': amount,
    'unit': unit,
    'type': type.name,
    'when': ?when,
  };

  TemplateItem copyWith({double? amount, IntakeTypeEntity? type}) =>
      TemplateItem(
        meal: meal,
        amount: amount ?? this.amount,
        unit: unit,
        type: type ?? this.type,
        when: when,
      );

  double get kcal => amount * (meal.nutriments.energyPerUnit ?? 0);

  double get protein => amount * (meal.nutriments.proteinsPerUnit ?? 0);
}

/// Foods the user logs together: one meal, or a whole day with each food in
/// its own meal.
class MealTemplate {
  final String id;
  final String name;
  final bool isDay;
  final List<TemplateItem> items;

  const MealTemplate({
    required this.id,
    required this.name,
    required this.isDay,
    required this.items,
  });

  factory MealTemplate.fromJson(String id, Map<String, dynamic> json) =>
      MealTemplate(
        id: id,
        name: json['name'] as String,
        isDay: json['isDay'] as bool,
        items: [
          for (final item in json['items'] as List<dynamic>)
            TemplateItem.fromJson(item as Map<String, dynamic>),
        ],
      );

  Map<String, dynamic> toJson() => {
    'name': name,
    'isDay': isDay,
    'items': [for (final item in items) item.toJson()],
  };

  MealTemplate copyWith({String? name, List<TemplateItem>? items}) =>
      MealTemplate(
        id: id,
        name: name ?? this.name,
        isDay: isDay,
        items: items ?? this.items,
      );

  double get kcal => items.map((item) => item.kcal).sum;
}
