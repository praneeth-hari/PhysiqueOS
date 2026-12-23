// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_nutriments_entity.dart';
import 'package:opennutritracker/physiqueos/features/diary/domain/day_timeline.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/meal_template.dart';

MealEntity _food(String name) => MealEntity(
  code: name,
  name: name,
  url: null,
  mealQuantity: null,
  mealUnit: 'g',
  servingQuantity: null,
  servingUnit: null,
  servingSize: null,
  nutriments: MealNutrimentsEntity.empty(),
  source: MealSourceEntity.custom,
);

TemplateItem _planned(String name, IntakeTypeEntity type) =>
    TemplateItem(meal: _food(name), amount: 100, unit: 'g', type: type);

var _id = 0;

IntakeEntity _eaten(String name, IntakeTypeEntity type) => IntakeEntity(
  id: '${_id++}',
  unit: 'g',
  amount: 100,
  type: type,
  meal: _food(name),
  dateTime: DateTime(2026, 10, 14),
);

final _plan = [
  _planned('coffee', IntakeTypeEntity.breakfast),
  _planned('nuts', IntakeTypeEntity.snack),
  _planned('rice', IntakeTypeEntity.lunch),
  _planned('eggs', IntakeTypeEntity.dinner),
];

void main() {
  DayTimeline of(
    List<IntakeEntity> intakes, {
    List<TemplateItem>? plan,
    bool showsPlanned = true,
  }) => DayTimeline.of(
    intakes: intakes,
    plan: plan ?? _plan,
    showsPlanned: showsPlanned,
  );
  List<String> shown(DayTimeline timeline) => [
    for (final entry in timeline.entries)
      '${entry.isLogged ? '+' : ''}${entry.name}',
  ];

  test('a planned food that was eaten keeps its place', () {
    final timeline = of([
      _eaten('rice', IntakeTypeEntity.lunch),
      _eaten('coffee', IntakeTypeEntity.breakfast),
    ]);
    expect(shown(timeline), ['+coffee', 'nuts', '+rice', 'eggs']);
  });

  test('the next one follows the last that was eaten', () {
    expect(of([]).next?.name, 'coffee');
    expect(of([_eaten('rice', IntakeTypeEntity.lunch)]).next?.name, 'eggs');
    // Nothing follows: what was left out.
    expect(of([_eaten('eggs', IntakeTypeEntity.dinner)]).next?.name, 'coffee');
    expect(
      of([for (final item in _plan) _eaten(item.meal.name!, item.type)]).next,
      isNull,
    );
  });

  test('other food goes to its meal', () {
    final timeline = of([
      _eaten('toast', IntakeTypeEntity.breakfast),
      _eaten('soup', IntakeTypeEntity.dinner),
    ]);
    expect(shown(timeline), [
      'coffee',
      '+toast',
      'nuts',
      'rice',
      'eggs',
      '+soup',
    ]);
  });

  test('the same food twice counts once for the plan', () {
    final timeline = of([
      _eaten('coffee', IntakeTypeEntity.breakfast),
      _eaten('coffee', IntakeTypeEntity.breakfast),
    ]);
    expect(shown(timeline).take(3), ['+coffee', '+coffee', 'nuts']);
  });

  test('without a plan by meal, a snack before dinner', () {
    final timeline = of(plan: const [], [
      _eaten('eggs', IntakeTypeEntity.dinner),
      _eaten('nuts', IntakeTypeEntity.snack),
      _eaten('coffee', IntakeTypeEntity.breakfast),
      _eaten('toast', IntakeTypeEntity.breakfast),
    ]);
    expect(shown(timeline), ['+coffee', '+toast', '+nuts', '+eggs']);
    expect(timeline.next, isNull);
  });

  test('what was not eaten can be left out', () {
    final timeline = of([
      _eaten('rice', IntakeTypeEntity.lunch),
    ], showsPlanned: false);
    expect(shown(timeline), ['+rice']);
  });
}
