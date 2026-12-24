// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/exercise_library.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle_recovery.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/body_figure.dart';

import 'workout_test.dart' show bench, done, plank, pullUp, session;

const _own = Exercise('own', 'My press', MuscleGroup.chest);

/// Ends at 12:00 on 14 October.
final _end = DateTime(2026, 10, 14, 12);

WorkoutSession _session(
  Map<Exercise, List<WorkoutSet>> exercises, {
  Duration before = Duration.zero,
}) => session(
  '$before',
  exercises,
  start: _end.subtract(before + const Duration(hours: 1)),
);

List<WorkoutSet> _sets(int count) => [
  for (var i = 0; i < count; i++) done(60, 10),
];

void main() {
  MuscleHistory history(
    Muscle muscle,
    List<WorkoutSession> sessions, [
    Map<String, TrainedMuscles> chosen = const {},
  ]) => MuscleHistory.of(
    {muscle},
    sessions,
    (e) => ExerciseLibrary.empty.musclesOf(e) ?? chosen[e.id],
  );
  MuscleStatus after(MuscleHistory history, int hours, [int minutes = 0]) =>
      history.statusAt(_end.add(Duration(hours: hours, minutes: minutes)));

  group('the muscles of an exercise', () {
    test('are known for every built-in one', () {
      expect(
        builtInMuscles.keys.toSet(),
        builtInExercises.map((exercise) => exercise.id).toSet(),
      );
      for (final MapEntry(:key, :value) in builtInMuscles.entries) {
        expect(value.main, isNotEmpty, reason: key);
        expect(value.main.intersection(value.helping), isEmpty, reason: key);
      }
      expect(
        builtInMuscles.values.expand((trained) => trained.main).toSet(),
        Muscle.values.toSet(),
      );
    });

    test('fit the group it is listed under', () {
      for (final exercise in builtInExercises) {
        expect(
          builtInMuscles[exercise.id]!.main.map((muscle) => muscle.group),
          contains(switch (exercise.id) {
            // Listed where people look for them, not by what works most.
            'deadlift' => MuscleGroup.legs,
            'shrug' => MuscleGroup.back,
            _ => exercise.muscle,
          }),
          reason: exercise.id,
        );
      }
    });

    test('come from the library for its exercises', () {
      final library = ExerciseLibrary.of([
        {
          'id': 'arnold-press',
          'name': 'Arnold Press',
          'muscle': 'shoulders',
          'muscles': {
            'main': ['frontDelts', 'added later'],
            'helping': ['triceps'],
          },
          'kind': 'weighted',
          'description': '',
          'steps': <String>[],
          'tips': <String>[],
          'pictures': <String>[],
        },
      ], {});
      final muscles = library.musclesOf(library.exercises.single)!;
      expect(muscles.main, {Muscle.frontDelts});
      expect(muscles.helping, {Muscle.triceps});
      expect(library.musclesOf(_own), isNull);
    });
  });

  group('the history of a muscle', () {
    final workout = _session({
      bench: [done(40, 10, isWarmUp: true), ..._sets(3)],
      plank: [done(null, 60)],
    });

    test('counts done working sets, half where it helps', () {
      final chest = history(Muscle.chest, [workout]).last!;
      expect(chest.sets, 3);
      expect(chest.volume, 1800);
      expect(chest.exercises.map((e) => e.exercise.id), ['bench-press']);
      final triceps = history(Muscle.triceps, [workout]).last!;
      expect(triceps.sets, 1.5);
      expect(triceps.volume, 900);
      expect(history(Muscle.calves, [workout]).work, isEmpty);
    });

    test('counts a set once for muscles taken together', () {
      final both = MuscleHistory.of(
        {Muscle.frontDelts, Muscle.triceps},
        [workout],
        ExerciseLibrary.empty.musclesOf,
      );
      expect(both.last!.sets, 1.5);
    });

    test('leaves out half a set, a running workout and undone sets', () {
      expect(
        history(Muscle.triceps, [
          _session({bench: _sets(1)}),
        ]).work,
        isEmpty,
      );
      expect(
        history(Muscle.chest, [
          session('running', {bench: _sets(3)}, minutes: null),
          _session({
            bench: [const WorkoutSet(weightKg: 60, count: 8)],
          }),
        ]).work,
        isEmpty,
      );
    });

    test('is newest first and knows the last weeks', () {
      final chest = history(Muscle.chest, [
        _session({bench: _sets(1)}, before: const Duration(days: 30)),
        _session({bench: _sets(2)}, before: const Duration(days: 8)),
        _session({bench: _sets(3)}),
      ]);
      expect(chest.work.map((done) => done.sets), [3, 2, 1]);
      expect(chest.lastWeeks(1, _end).map((done) => done.sets), [3]);
      expect(chest.lastWeeks(4, _end), hasLength(2));
    });

    test('needs to know what an exercise trains', () {
      final sessions = [
        _session({_own: _sets(3), bench: _sets(1)}),
      ];
      expect(history(Muscle.chest, sessions).last!.sets, 1);
      expect(
        exercisesWithoutMuscles(sessions, ExerciseLibrary.empty.musclesOf),
        [_own],
      );
      const chosen = {
        'own': TrainedMuscles({Muscle.chest}),
      };
      expect(history(Muscle.chest, sessions, chosen).last!.sets, 4);
    });
  });

  group('the status', () {
    test('changes after 24 and 48 hours', () {
      final chest = history(Muscle.chest, [
        _session({bench: _sets(7)}),
      ]);
      expect(after(chest, 0), MuscleStatus.recentlyTrained);
      expect(after(chest, 23, 59), MuscleStatus.recentlyTrained);
      expect(after(chest, 24), MuscleStatus.trainAgainSoon);
      expect(after(chest, 47, 59), MuscleStatus.trainAgainSoon);
      expect(after(chest, 48), MuscleStatus.potentiallyRecovered);
    });

    test('waits for 72 hours after 8 sets', () {
      final sessions = [
        _session({bench: _sets(8)}),
      ];
      final chest = history(Muscle.chest, sessions);
      expect(after(chest, 71, 59), MuscleStatus.trainAgainSoon);
      expect(after(chest, 72), MuscleStatus.potentiallyRecovered);
      // It only helped, with half of the sets.
      expect(
        after(history(Muscle.triceps, sessions), 48),
        MuscleStatus.potentiallyRecovered,
      );
    });

    test('is not cut short by a light workout after a hard one', () {
      final chest = history(Muscle.chest, [
        _session({bench: _sets(8)}),
        _session({bench: _sets(1)}, before: const Duration(hours: -20)),
      ]);
      expect(after(chest, 70), MuscleStatus.trainAgainSoon);
      expect(after(chest, 72), MuscleStatus.potentiallyRecovered);
    });

    test('is unknown without a workout', () {
      final lats = history(Muscle.lats, [
        _session({bench: _sets(3)}),
      ]);
      expect(after(lats, 1), MuscleStatus.insufficientData);
      expect(
        after(
          history(Muscle.lats, [
            _session({
              pullUp: [done(null, 8)],
            }),
          ]),
          1,
        ),
        MuscleStatus.recentlyTrained,
      );
    });
  });

  group('the drawing', () {
    final figures = [BodyFigure.front, BodyFigure.back];

    test('has every muscle, inside the body', () {
      expect(
        figures.expand((figure) => figure.muscles.keys).toSet(),
        Muscle.values.toSet(),
      );
      final body = Offset.zero & BodyFigure.size;
      for (final figure in figures) {
        for (final MapEntry(:key, :value) in figure.muscles.entries) {
          final bounds = value.getBounds();
          expect(body.contains(bounds.topLeft), isTrue, reason: key.name);
          expect(body.contains(bounds.bottomRight), isTrue, reason: key.name);
        }
      }
    });

    test('has a picture for both sides', () {
      for (final figure in figures) {
        expect(File(figure.picture).existsSync(), isTrue);
      }
    });

    test('knows the muscle that was tapped, on both sides', () {
      for (final x in [445.0, 665.0]) {
        expect(BodyFigure.front.at(Offset(x, 410)), Muscle.chest);
      }
      for (final x in [455.0, 655.0]) {
        expect(BodyFigure.back.at(Offset(x, 920)), Muscle.glutes);
      }
      for (final x in [405.0, 705.0]) {
        expect(BodyFigure.back.at(Offset(x, 1430)), Muscle.calves);
      }
      // The head and the empty corner beside the legs are no muscle.
      expect(BodyFigure.front.at(const Offset(555, 100)), isNull);
      expect(BodyFigure.front.at(const Offset(20, 1700)), isNull);
    });
  });
}
