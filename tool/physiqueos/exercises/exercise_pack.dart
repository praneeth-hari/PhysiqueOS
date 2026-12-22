// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';

import 'package:crypto/crypto.dart';

/// The RepDB release the app is built with. Its licence allows use inside an
/// app with a visible credit, and forbids publishing the data as a data set, so
/// nothing of it is committed.
const repository = 'RepDB/exercise-dataset';
const commit = '240f80216db18050f19d9cd8402ca126476d2b96';

/// [packDigest] of what that commit gives.
const digest =
    '5350779643631b48a896618d1f83008ae523a386ad5308563455077678cf6975';

const libraryFile = 'library.json';

const _weightless = {
  null,
  'ab_wheel',
  'assisted_pullup_machine',
  'bosu_ball',
  'dip_station',
  'glute_ham_developer',
  'flat_bench',
  'loop_band',
  'plyo_box',
  'pull_up_bar',
  'resistance_band',
  'rings',
  'stability_ball',
  'suspension_trainer',
};

const _groupOfMuscle = {
  'pectoralis_major': 'chest',
  'latissimus_dorsi': 'back',
  'rhomboids': 'back',
  'trapezius': 'back',
  'erector_spinae': 'back',
  'infraspinatus_teres_minor': 'back',
  'anterior_deltoid': 'shoulders',
  'lateral_deltoid': 'shoulders',
  'posterior_deltoid': 'shoulders',
  'biceps_brachii': 'arms',
  'triceps_brachii': 'arms',
  'brachialis': 'arms',
  'brachioradialis': 'arms',
  'forearm_flexors': 'arms',
  'forearm_extensors': 'arms',
  'rectus_abdominis': 'core',
  'obliques': 'core',
  'transverse_abdominis': 'core',
  'quadratus_lumborum': 'core',
};

const _groupOfBodyPart = {
  'chest': 'chest',
  'back': 'back',
  'shoulders': 'shoulders',
  'upper_arms': 'arms',
  'lower_arms': 'arms',
  'core': 'core',
  'upper_legs': 'legs',
  'lower_legs': 'legs',
};

/// The names of the app's `Muscle`s. The map does not show the others.
const _muscleOf = {
  'pectoralis_major': 'chest',
  'anterior_deltoid': 'frontDelts',
  'lateral_deltoid': 'sideDelts',
  'posterior_deltoid': 'rearDelts',
  'biceps_brachii': 'biceps',
  'brachialis': 'biceps',
  'triceps_brachii': 'triceps',
  'brachioradialis': 'forearms',
  'forearm_flexors': 'forearms',
  'forearm_extensors': 'forearms',
  'forearms': 'forearms',
  'trapezius': 'upperBack',
  'rhomboids': 'upperBack',
  'infraspinatus_teres_minor': 'upperBack',
  'latissimus_dorsi': 'lats',
  'erector_spinae': 'lowerBack',
  'quadratus_lumborum': 'lowerBack',
  'rectus_abdominis': 'abs',
  'transverse_abdominis': 'abs',
  'obliques': 'obliques',
  'quadriceps': 'quads',
  'hamstrings': 'hamstrings',
  'gluteus_maximus': 'glutes',
  'gluteus_medius': 'glutes',
  'abductors': 'glutes',
  'gastrocnemius': 'calves',
  'soleus': 'calves',
};

/// The muscles an exercise trains, as the app's `TrainedMuscles`. A stretch
/// trains none.
Map<String, List<String>> musclesOf(Map<String, dynamic> exercise) {
  List<String> read(String key) => exercise['category'] == 'stretching'
      ? const []
      : {
          for (final muscle in exercise[key] as List<dynamic>? ?? const [])
            ?_muscleOf[muscle],
        }.toList();
  final main = read('primary_muscles');
  return {
    'main': main,
    'helping': [
      for (final muscle in read('secondary_muscles'))
        if (!main.contains(muscle)) muscle,
    ],
  };
}

/// The app's muscle group. A whole-body exercise is listed under the muscle it
/// trains most.
String muscleGroupOf(Map<String, dynamic> exercise) {
  final bodyPart = exercise['body_part'] as String;
  if (bodyPart != 'full_body') {
    return _groupOfBodyPart[bodyPart] ??
        (throw FormatException('Unknown body part', bodyPart));
  }
  final muscles = exercise['primary_muscles'] as List<dynamic>?;
  return _groupOfMuscle[muscles?.firstOrNull] ?? 'legs';
}

/// What a set records: the name of an `ExerciseKind`.
String kindOf(Map<String, dynamic> exercise) {
  if (exercise['force_type'] == 'static' ||
      const {'cardio', 'stretching'}.contains(exercise['category'])) {
    return 'timed';
  }
  return _weightless.contains(exercise['equipment'])
      ? 'bodyweight'
      : 'weighted';
}

/// "EZ bar" for `ez_bar`.
String equipmentName(String equipment) {
  final text = equipment
      .replaceAll('_', ' ')
      .replaceFirst(RegExp('^ez '), 'EZ ')
      .replaceFirst(RegExp('^ab '), 'Ab ');
  return text[0].toUpperCase() + text.substring(1);
}

/// The app's file, from RepDB's `exercises.json`: English, and only what the
/// app shows.
Map<String, dynamic> convertLibrary(Map<String, dynamic> source) => {
  'exercises': [
    for (final exercise
        in (source['exercises'] as List<dynamic>).cast<Map<String, dynamic>>())
      {
        'id': exercise['id'],
        'name': exercise['name_en'],
        'muscle': muscleGroupOf(exercise),
        'muscles': musclesOf(exercise),
        'kind': kindOf(exercise),
        if (exercise['equipment'] case final String equipment)
          'equipment': equipmentName(equipment),
        'description': exercise['description_en'],
        'steps': exercise['instructions_en'],
        'tips': exercise['tips_en'] ?? const <String>[],
        'pictures': [
          for (final path in pictureFiles(exercise)) path.split('/').last,
        ],
      },
  ],
};

/// The paths of an exercise's pictures in the release: start and end, or one.
List<String> pictureFiles(Map<String, dynamic> exercise) {
  final flat =
      (exercise['images'] as Map<String, dynamic>)['flat']
          as Map<String, dynamic>;
  return [
    for (final position in const ['start', 'peak', 'main'])
      ?flat[position] as String?,
  ];
}

/// One digest over all [files], by name.
String packDigest(Map<String, List<int>> files) {
  final names = files.keys.toList()..sort();
  return sha256
      .convert(
        utf8.encode(
          [
            for (final name in names) '${sha256.convert(files[name]!)} $name',
          ].join('\n'),
        ),
      )
      .toString();
}
