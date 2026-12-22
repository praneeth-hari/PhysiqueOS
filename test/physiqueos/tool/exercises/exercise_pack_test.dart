// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/exercise_library.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';

import '../../../../tool/physiqueos/exercises/exercise_pack.dart';

Map<String, dynamic> _entry({
  String category = 'strength',
  String force = 'push',
  String? equipment = 'barbell',
  String bodyPart = 'chest',
  List<String> muscles = const ['pectoralis_major'],
}) => {
  'id': 'some-press',
  'name_en': 'Some Press',
  'name_de': 'Drücken',
  'description_en': 'Presses.',
  'instructions_en': ['Lie down.', 'Press.'],
  'tips_en': ['Slowly.'],
  'category': category,
  'force_type': force,
  'equipment': ?equipment,
  'body_part': bodyPart,
  'primary_muscles': muscles,
  'images': {
    'flat': {
      'peak': 'images/flat/some-press-peak.webp',
      'start': 'images/flat/some-press-start.webp',
    },
  },
};

void main() {
  test('keeps what the app shows, start before end', () {
    expect(
      convertLibrary({
        'exercises': [_entry()],
      }),
      {
        'exercises': [
          {
            'id': 'some-press',
            'name': 'Some Press',
            'muscle': 'chest',
            'muscles': {
              'main': ['chest'],
              'helping': <String>[],
            },
            'kind': 'weighted',
            'equipment': 'Barbell',
            'description': 'Presses.',
            'steps': ['Lie down.', 'Press.'],
            'tips': ['Slowly.'],
            'pictures': ['some-press-start.webp', 'some-press-peak.webp'],
          },
        ],
      },
    );
  });

  test('knows what a set records', () {
    expect(kindOf(_entry()), 'weighted');
    expect(kindOf(_entry(equipment: null)), 'bodyweight');
    expect(kindOf(_entry(equipment: 'pull_up_bar')), 'bodyweight');
    expect(kindOf(_entry(force: 'static')), 'timed');
    expect(kindOf(_entry(category: 'cardio')), 'timed');
  });

  test('names the muscles as the app does, each once', () {
    final names = Muscle.values.asNameMap();
    final trained = musclesOf({
      ..._entry(muscles: ['gluteus_maximus', 'gluteus_medius', 'adductors']),
      'secondary_muscles': ['gluteus_medius', 'soleus', 'gastrocnemius'],
    });
    expect(trained, {
      'main': ['glutes'],
      'helping': ['calves'],
    });
    expect(names.keys, containsAll(trained.values.expand((m) => m)));
    expect(musclesOf(_entry(category: 'stretching'))['main'], isEmpty);
  });

  test('files a whole-body exercise under its first muscle', () {
    String group(String muscle) =>
        muscleGroupOf(_entry(bodyPart: 'full_body', muscles: [muscle]));
    expect(group('latissimus_dorsi'), 'back');
    expect(group('gluteus_maximus'), 'legs');
    expect(
      () => muscleGroupOf(_entry(bodyPart: 'tail')),
      throwsFormatException,
    );
  });

  test('names equipment', () {
    expect(equipmentName('ez_bar'), 'EZ bar');
    expect(equipmentName('pull_up_bar'), 'Pull up bar');
  });

  test('the digest notices a changed or renamed file, not the order', () {
    final digest = packDigest({
      'a': [1],
      'b': [2],
    });
    expect(
      packDigest({
        'b': [2],
        'a': [1],
      }),
      digest,
    );
    expect(
      packDigest({
        'a': [1],
        'b': [3],
      }),
      isNot(digest),
    );
    expect(
      packDigest({
        'a': [1],
        'c': [2],
      }),
      isNot(digest),
    );
  });

  test('git ignores the pack and keeps our own pictures', () {
    final rules = File(
      '${ExerciseLibrary.folder}/.gitignore',
    ).readAsLinesSync();
    expect(rules, containsAllInOrder(['*', '!own-*.webp']));
  });

  // Where the pack was fetched, so not on CI.
  final file = File('${ExerciseLibrary.folder}/$libraryFile');
  test(
    'every built-in exercise finds its pictures in the fetched pack',
    () {
      final entries =
          (jsonDecode(file.readAsStringSync())
                  as Map<String, dynamic>)['exercises']
              as List<dynamic>;
      final library = ExerciseLibrary.of(entries.cast(), {
        for (final file in Directory(ExerciseLibrary.folder).listSync())
          file.path,
      });
      expect(
        [
          for (final exercise in builtInExercises)
            if (library.picturesOf(exercise).isEmpty) exercise.id,
        ],
        ['overhead-press'],
      );
      expect(
        library.exercises.length,
        entries.length - builtInLibraryIds.length,
      );
      final names = Muscle.values.asNameMap().keys;
      for (final entry in entries.cast<Map<String, dynamic>>()) {
        final muscles = entry['muscles'] as Map<String, dynamic>;
        expect(names, containsAll(muscles.values.expand((m) => m as List)));
      }
      for (final exercise in library.exercises) {
        expect(library.picturesOf(exercise), isNotEmpty, reason: exercise.id);
      }
    },
    skip: file.existsSync() ? false : 'the pack has not been fetched',
  );
}
