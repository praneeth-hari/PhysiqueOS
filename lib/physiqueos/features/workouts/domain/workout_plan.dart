// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';

enum WorkoutPlan {
  fullBody,
  upperLower,
  pushPullLegs,
  noEquipment;

  /// For beginners, intermediates and advanced lifters, in this order.
  static const splits = [fullBody, upperLower, pushPullLegs];

  /// "push-pull-legs"
  String get id =>
      name.replaceAllMapped(RegExp('[A-Z]'), (m) => '-${m[0]!.toLowerCase()}');

  /// The usual days, 1 for Monday.
  Set<int> get weekdays => switch (this) {
    fullBody || noEquipment => const {1, 3, 5},
    upperLower => const {1, 2, 4, 5},
    pushPullLegs => const {1, 2, 3, 4, 5, 6},
  };

  List<PlanDay> get workouts => [
    for (final day in PlanDay.values)
      if (day.plan == this) day,
  ];
}

enum PlanDay {
  fullBodyA(WorkoutPlan.fullBody, [
    ('back-squat', 3, 8),
    ('bench-press', 3, 8),
    ('barbell-row', 3, 8),
    ('lateral-raise', 2, 12),
    ('plank', 3, 30),
  ]),
  fullBodyB(WorkoutPlan.fullBody, [
    ('romanian-deadlift', 3, 8),
    ('dumbbell-shoulder-press', 3, 10),
    ('lat-pulldown', 3, 10),
    ('leg-press', 3, 10),
    ('crunch', 3, 15),
  ]),
  upperA(WorkoutPlan.upperLower, [
    ('bench-press', 4, 6),
    ('barbell-row', 4, 6),
    ('dumbbell-shoulder-press', 3, 10),
    ('lat-pulldown', 3, 10),
    ('triceps-pushdown', 3, 12),
    ('dumbbell-curl', 3, 12),
  ]),
  lowerA(WorkoutPlan.upperLower, [
    ('back-squat', 4, 6),
    ('romanian-deadlift', 3, 8),
    ('leg-press', 3, 10),
    ('leg-curl', 3, 12),
    ('calf-raise', 4, 12),
  ]),
  upperB(WorkoutPlan.upperLower, [
    ('incline-dumbbell-press', 4, 10),
    ('seated-cable-row', 4, 10),
    ('lateral-raise', 3, 15),
    ('face-pull', 3, 15),
    ('hammer-curl', 3, 12),
    ('overhead-triceps-extension', 3, 12),
  ]),
  lowerB(WorkoutPlan.upperLower, [
    ('deadlift', 3, 5),
    ('bulgarian-split-squat', 3, 10),
    ('leg-extension', 3, 12),
    ('hip-thrust', 3, 10),
    ('hanging-leg-raise', 3, 10),
  ]),
  push(WorkoutPlan.pushPullLegs, [
    ('bench-press', 4, 6),
    ('incline-dumbbell-press', 3, 10),
    ('dumbbell-shoulder-press', 3, 10),
    ('lateral-raise', 3, 15),
    ('triceps-pushdown', 3, 12),
  ]),
  pull(WorkoutPlan.pushPullLegs, [
    ('barbell-row', 4, 6),
    ('lat-pulldown', 3, 10),
    ('seated-cable-row', 3, 10),
    ('face-pull', 3, 15),
    ('barbell-curl', 3, 10),
  ]),
  legs(WorkoutPlan.pushPullLegs, [
    ('back-squat', 4, 6),
    ('romanian-deadlift', 3, 8),
    ('leg-press', 3, 10),
    ('leg-curl', 3, 12),
    ('calf-raise', 4, 12),
  ]),
  pushB(WorkoutPlan.pushPullLegs, [
    ('incline-bench-press', 4, 8),
    ('chest-press-machine', 3, 10),
    ('cable-fly', 3, 12),
    ('lateral-raise', 4, 15),
    ('overhead-triceps-extension', 3, 12),
  ]),
  pullB(WorkoutPlan.pushPullLegs, [
    ('pull-up', 4, 8),
    ('dumbbell-row', 3, 10),
    ('rear-delt-fly', 3, 15),
    ('shrug', 3, 12),
    ('hammer-curl', 3, 12),
  ]),
  legsB(WorkoutPlan.pushPullLegs, [
    ('deadlift', 3, 5),
    ('front-squat', 3, 8),
    ('bulgarian-split-squat', 3, 10),
    ('leg-extension', 3, 12),
    ('leg-curl', 3, 12),
    ('hanging-leg-raise', 3, 12),
  ]),
  home(WorkoutPlan.noEquipment, [
    ('bodyweight-squat', 3, 15),
    ('push-up', 3, 10),
    ('reverse-lunge', 3, 10),
    ('glute-bridge', 3, 15),
    ('plank', 3, 30),
    ('side-plank', 2, 20),
  ]);

  final WorkoutPlan plan;

  /// Built-in exercise, sets, and repetitions or seconds.
  final List<(String, int, int)> content;

  const PlanDay(this.plan, this.content);

  /// The same each time, so adding a plan again finds the routine it made.
  String get routineId => 'plan-${plan.name}-$name';

  List<SessionExercise> get exercises => [
    for (final (id, sets, count) in content)
      SessionExercise(builtInExercises.firstWhere((e) => e.id == id), [
        for (var i = 0; i < sets; i++) WorkoutSet(count: count),
      ]),
  ];
}
