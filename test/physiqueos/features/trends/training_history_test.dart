// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/physiqueos/features/trends/domain/training_history.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_week.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';

const _squat = Exercise('squat', 'Squat', MuscleGroup.legs);
const _bench = Exercise('bench', 'Bench', MuscleGroup.chest);
const _plank = Exercise('plank', 'Plank', MuscleGroup.core, ExerciseKind.timed);

WorkoutSet _set(double kg, int count, {bool warmUp = false}) =>
    WorkoutSet(weightKg: kg, count: count, isWarmUp: warmUp, isDone: true);

DoneWorkout _done(
  DateTime day,
  Map<Exercise, List<WorkoutSet>> sets, {
  bool isFinished = true,
}) => (
  day: day,
  session: WorkoutSession(
    id: '$day',
    name: 'Workout',
    start: day.add(const Duration(hours: 18)),
    end: isFinished ? day.add(const Duration(hours: 19)) : null,
    exercises: [
      for (final MapEntry(:key, :value) in sets.entries)
        SessionExercise(key, value),
    ],
  ),
);

/// A Wednesday.
final _today = DateTime(2026, 10, 14);
DateTime _ago(int days) => DateTime(2026, 10, 14 - days);
List<WorkoutSet> _sets(int count) => [
  for (var i = 0; i < count; i++) _set(50, 8),
];

TrainingHistory _history(List<DoneWorkout> done, {int weeks = 5}) =>
    TrainingHistory.of(done: done, today: _today, weeks: weeks);

void main() {
  test('counts the workouts of the period, by day and by how much', () {
    final history = _history([
      _done(_ago(0), {_squat: _sets(9)}),
      _done(_ago(2), {_squat: _sets(3)}),
      _done(_ago(2), {_bench: _sets(2)}),
      _done(_ago(5), {_squat: _sets(1)}),
      // Running, only warmed up, and before the period.
      _done(_ago(6), {_squat: _sets(4)}, isFinished: false),
      _done(_ago(7), {
        _squat: [_set(20, 10, warmUp: true)],
      }),
      _done(_ago(60), {_squat: _sets(30)}),
    ]);

    expect(history.workouts, 4);
    expect(history.setsByDay, {_ago(0): 9, _ago(2): 5, _ago(5): 1});
    expect(history.levelOf(_ago(0)), 3);
    expect(history.levelOf(_ago(2)), 2);
    expect(history.levelOf(_ago(5)), 1);
    expect(history.levelOf(_ago(7)), 0);
    expect(history.firstMonday, DateTime(2026, 9, 14));
    expect(history.since, DateTime(2026, 9, 14));
  });

  test('starts with the first workout when that is later', () {
    expect(
      _history([
        _done(_ago(5), {_squat: _sets(1)}),
      ]).since,
      _ago(5),
    );
    final none = _history(const []);
    expect(none.workouts, 0);
    expect(none.weeksInARow, 0);
    expect(none.longestWeeksInARow, 0);
    expect(none.levelOf(_today), 0);
    expect(none.bestSets, isEmpty);
  });

  test('a week without a workout yet does not end the weeks in a row', () {
    DoneWorkout week(int back) => _done(_ago(7 * back), {_squat: _sets(1)});

    final lastWeeks = _history([week(1), week(2), week(4), week(5), week(6)]);
    expect(lastWeeks.weeksInARow, 2);
    expect(lastWeeks.longestWeeksInARow, 3);
    expect(_history([week(0), week(1)]).weeksInARow, 2);
    // A whole week off does.
    expect(_history([week(2), week(3)]).weeksInARow, 0);
  });

  test('counts weeks across the clock change', () {
    final today = DateTime(2026, 4, 8);
    final history = TrainingHistory.of(
      done: [
        for (var week = 0; week < 6; week++)
          _done(DateTime(2026, 4, 8 - 7 * week), {_squat: _sets(1)}),
      ],
      today: today,
      weeks: 5,
    );
    expect(history.weeksInARow, 6);
    expect(history.workouts, 5);
  });

  test('best sets: the heaviest, then the most repetitions', () {
    final best = _history([
      _done(_ago(0), {
        _squat: [_set(60, 6), _set(60, 8), _set(50, 12)],
        _plank: [_set(0, 90)],
      }),
      _done(_ago(2), {
        _squat: [_set(90, 3, warmUp: true)],
        _bench: [_set(80, 5)],
      }),
      _done(_ago(4), {_squat: _sets(1)}),
      // Heavier, and too long ago.
      _done(_ago(60), {
        _squat: [_set(100, 1)],
      }),
    ]).bestSets;

    // Squats were done more often.
    expect(best.map((best) => best.exercise.name), ['Squat', 'Bench']);
    expect(best.first.set.weightKg, 60);
    expect(best.first.set.count, 8);
  });

  group('the way to the weight', () {
    test('up, down, not begun and there', () {
      final up = WeightJourney.of([67.6, 69, 70], 75)!;
      expect(up.isGain, isTrue);
      expect(up.doneKg, closeTo(2.4, 1e-9));
      expect(up.leftKg, 5);
      expect(up.share, closeTo(2.4 / 7.4, 1e-9));

      final down = WeightJourney.of([90, 84], 80)!;
      expect(down.isGain, isFalse);
      expect(down.share, closeTo(0.6, 1e-9));

      final first = WeightJourney.of([70], 75)!;
      expect(first.hasMoved, isFalse);
      expect(first.share, 0);

      final there = WeightJourney.of([70, 75], 75)!;
      expect(there.isReached, isTrue);
      expect(there.share, 1);
    });

    test('gaining after a cut starts where the cut ended', () {
      final journey = WeightJourney.of([82, 76, 70, 71], 75)!;
      expect(journey.startKg, 70);
      expect(journey.doneKg, 1);
    });

    test('nothing without a weight or a goal', () {
      expect(WeightJourney.of(const [], 75), isNull);
      expect(WeightJourney.of([70], null), isNull);
    });
  });
}
