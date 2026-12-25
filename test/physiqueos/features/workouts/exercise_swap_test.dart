// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise_swap.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/live_workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';

import '../../memory_store.dart';
import '../../physique_app.dart';

Exercise _exercise(String id) => builtInExercises.firstWhere((e) => e.id == id);

final _pulldown = _exercise('lat-pulldown');
final _pullUp = _exercise('pull-up');

void main() {
  test('offers what works the same muscles, the closest first', () {
    final related = relatedExercises(
      _pulldown,
      builtInExercises,
      musclesOf: (exercise) => builtInMuscles[exercise.id],
    );
    final ids = [for (final exercise in related) exercise.id];
    expect(ids, containsAll(['pull-up', 'chin-up']));
    expect(ids, isNot(contains('lat-pulldown')));
    expect(ids, isNot(contains('bench-press')));
    expect(ids, isNot(contains('calf-raise')));
  });

  test('keeps what was done, and hands the rest over without weights', () {
    final parts = swapExercise(
      SessionExercise(
        _pulldown,
        const [
          WorkoutSet(weightKg: 40, count: 10, isDone: true),
          WorkoutSet(weightKg: 40, count: 8),
        ],
        goal: (from: 8, to: 12),
      ),
      _pullUp,
    );
    expect(
      [for (final part in parts) part.exercise.id],
      ['lat-pulldown', 'pull-up'],
    );
    expect(parts.first.sets.single.isDone, isTrue);
    expect(parts.last.sets.single.toJson(), {'count': 8});
    expect(parts.last.goal, (from: 8, to: 12));
  });

  testWidgets('a swap during a workout, and back', (tester) async {
    locator.registerSingleton(WorkoutRepository(MemoryHive().store));
    addTearDown(locator.reset);
    tester.view
      ..physicalSize = const Size(420, 1800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var stored = <SessionExercise>[];
    await tester.pumpWidget(
      physiqueApp(
        Scaffold(
          body: LiveWorkout(
            initial: [
              SessionExercise(_pulldown, const [WorkoutSet(), WorkoutSet()]),
            ],
            unit: LiftUnit.kg,
            last: const {},
            onChanged: (exercises) => stored = exercises,
            onFinish: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // The set chosen by hand is on the exercise that goes away.
    await tester.tapId('live-set-2');
    await tester.tapId('workout-swap-exercise-1');
    await tester.tapId('swap-pull-up');
    expect(tester.takeException(), isNull);
    expect(stored.single.exercise.id, 'pull-up');
    expect(stored.single.sets, hasLength(2));

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(stored.single.exercise.id, 'lat-pulldown');
  });
}
