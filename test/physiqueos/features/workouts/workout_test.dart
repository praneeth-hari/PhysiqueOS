// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/body_weight_unit_entity.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/personal_records.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';

const bench = Exercise('bench-press', 'Bench press', MuscleGroup.chest);
const pullUp = Exercise(
  'pull-up',
  'Pull-up',
  MuscleGroup.back,
  ExerciseKind.bodyweight,
);
const plank = Exercise('plank', 'Plank', MuscleGroup.core, ExerciseKind.timed);

WorkoutSet done(double? weightKg, int count, {bool isWarmUp = false}) =>
    WorkoutSet(
      weightKg: weightKg,
      count: count,
      isDone: true,
      isWarmUp: isWarmUp,
    );

WorkoutSession session(
  String id,
  Map<Exercise, List<WorkoutSet>> exercises, {
  DateTime? start,
  int? minutes = 60,
  int? effort,
  ActivityLink link = ActivityLink.none,
}) {
  final from = start ?? DateTime(2026, 10, 14, 9);
  return WorkoutSession(
    id: id,
    name: 'Push',
    start: from,
    end: minutes == null ? null : from.add(Duration(minutes: minutes)),
    effort: effort,
    link: link,
    exercises: [
      for (final MapEntry(:key, :value) in exercises.entries)
        SessionExercise(key, value),
    ],
  );
}

void main() {
  test('built-in exercise ids are unique', () {
    expect(
      builtInExercises.map((exercise) => exercise.id).toSet(),
      hasLength(builtInExercises.length),
    );
  });

  test('volume counts done working sets only', () {
    final workout = session('a', {
      bench: [
        done(40, 10, isWarmUp: true),
        done(60, 8),
        done(62.5, 6),
        const WorkoutSet(weightKg: 65, count: 5),
      ],
      pullUp: [done(null, 10), done(10, 5)],
      plank: [done(null, 60)],
    });
    expect(workout.volume, 60 * 8 + 62.5 * 6 + 10 * 5);
    expect(workout.countingSets, 5);
  });

  test('only what was done stays when a workout is finished', () {
    final workout = session('a', {
      bench: [done(60, 8), const WorkoutSet(weightKg: 65, count: 5)],
      plank: [const WorkoutSet(count: 60)],
    }).onlyDone;
    expect(workout.exercises.map((e) => e.exercise.id), ['bench-press']);
    expect(workout.exercises.single.sets, hasLength(1));
  });

  test('a session survives storage', () {
    final workout = session(
      'a',
      {
        bench: [done(62.5, 8), const WorkoutSet(isWarmUp: true)],
      },
      effort: 8,
      link: ActivityLink.pending,
    );
    final json = jsonEncode(workout.toJson());
    final read = WorkoutSession.fromJson(
      'a',
      jsonDecode(json) as Map<String, dynamic>,
    );
    expect(jsonEncode(read.toJson()), json);
    expect(read.minutes, 60);
  });

  test('impossible sets are refused', () {
    expect(() => WorkoutSet.fromJson({'weightKg': -1}), throwsFormatException);
    expect(() => WorkoutSet.fromJson({'count': -1}), throwsFormatException);
  });

  test('one-rep max: Epley, and only where it means something', () {
    expect(estimatedOneRepMax(done(100, 1)), 100);
    expect(estimatedOneRepMax(done(100, 6)), closeTo(120, 1e-9));
    expect(estimatedOneRepMax(done(100, 12)), closeTo(140, 1e-9));
    expect(estimatedOneRepMax(done(100, 13)), isNull);
    expect(estimatedOneRepMax(done(null, 5)), isNull);
  });

  group('records', () {
    final first = session('1', {
      bench: [done(60, 8)],
      pullUp: [done(null, 8)],
      plank: [done(null, 60)],
    }, start: DateTime(2026, 10));

    List<(String, RecordKind, double)> beaten(
      WorkoutSession workout,
      List<WorkoutSession> all,
    ) => [
      for (final record in newRecords(workout, all))
        (record.exercise.id, record.kind, record.value),
    ];

    test('the first time an exercise is done beats nothing', () {
      expect(beaten(first, [first]), isEmpty);
    });

    test('better in each kind', () {
      final second = session('2', {
        bench: [done(60, 9)],
        pullUp: [done(null, 9), done(5, 3)],
        plank: [done(null, 75)],
      });
      expect(beaten(second, [second, first]), [
        ('bench-press', RecordKind.oneRepMax, 60 * (1 + 9 / 30)),
        ('pull-up', RecordKind.repetitions, 9.0),
        ('plank', RecordKind.time, 75.0),
      ]);
    });

    test('the same again, a warm-up or an unticked set is none', () {
      final second = session('2', {
        bench: [
          done(60, 8),
          done(100, 5, isWarmUp: true),
          const WorkoutSet(weightKg: 100, count: 5),
        ],
      });
      expect(beaten(second, [second, first]), isEmpty);
    });

    test('later and running workouts do not count as earlier ones', () {
      final second = session('2', {
        bench: [done(70, 8)],
      });
      final later = session('3', {
        bench: [done(90, 8)],
      }, start: DateTime(2026, 11));
      final running = session(
        '4',
        {
          bench: [done(90, 8)],
        },
        start: DateTime(2026, 10, 2),
        minutes: null,
      );
      expect(beaten(second, [later, second, running, first]).map((r) => r.$2), [
        RecordKind.weight,
        RecordKind.oneRepMax,
      ]);
    });
  });

  test('pounds come back as they were typed', () {
    for (final pounds in [45.0, 100.0, 132.5, 225.0]) {
      expect(
        LiftUnit.lb.number(LiftUnit.lb.toKg(pounds)),
        pounds == 132.5 ? '132.5' : '${pounds.round()}',
      );
    }
    expect(BodyWeightUnit.values, hasLength(3));
  });
}
