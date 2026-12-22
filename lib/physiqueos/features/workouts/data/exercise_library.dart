// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';

/// How an exercise is done.
class ExerciseGuide {
  final String name;
  final String? equipment;
  final String description;
  final List<String> steps;
  final List<String> tips;

  const ExerciseGuide({
    required this.name,
    required this.equipment,
    required this.description,
    required this.steps,
    required this.tips,
  });
}

/// The exercises, instructions and pictures bundled with the app.
///
/// They come from RepDB, whose licence keeps them out of this repository
/// (docs/physiqueos/WORKOUTS.md). A build without them has none, and only the
/// built-in exercises.
class ExerciseLibrary {
  static const folder = 'assets/physiqueos/exercises';
  static const creditName = 'RepDB (repdb.co)';
  static const creditUrl = 'https://repdb.co';

  /// The library's exercises that are not built in, by name.
  final List<Exercise> exercises;
  final Map<String, ExerciseGuide> _guides;
  final Map<String, List<String>> _pictures;
  final Map<String, TrainedMuscles> _muscles;

  const ExerciseLibrary._(
    this.exercises,
    this._guides,
    this._pictures,
    this._muscles,
  );

  static const empty = ExerciseLibrary._([], {}, {}, {});

  static Future<ExerciseLibrary> load([AssetBundle? from]) async {
    try {
      final bundle = from ?? rootBundle;
      final manifest = await AssetManifest.loadFromAssetBundle(bundle);
      final assets = {
        for (final asset in manifest.listAssets())
          if (asset.startsWith('$folder/')) asset,
      };
      const file = '$folder/library.json';
      final entries = assets.contains(file)
          ? (jsonDecode(await bundle.loadString(file, cache: false))
                    as Map<String, dynamic>)['exercises']
                as List<dynamic>
          : const <dynamic>[];
      return ExerciseLibrary.of(entries.cast(), assets);
    } on Object catch (e, stack) {
      // The built-in exercises do without.
      Logger('ExerciseLibrary').severe('Could not read it', e, stack);
      return empty;
    }
  }

  /// From the entries of `library.json` and the paths of the bundled files.
  factory ExerciseLibrary.of(
    List<Map<String, dynamic>> entries,
    Set<String> assets,
  ) {
    final builtInIds = {
      for (final MapEntry(:key, :value) in builtInLibraryIds.entries)
        value: key,
    };
    final exercises = <Exercise>[];
    final guides = <String, ExerciseGuide>{};
    final pictures = <String, List<String>>{};
    final muscles = <String, TrainedMuscles>{};
    for (final entry in entries) {
      final builtInId = builtInIds[entry['id']];
      final id = builtInId ?? 'repdb-${entry['id']}';
      final name = entry['name'] as String;
      if (builtInId == null) exercises.add(Exercise.fromJson(id, entry));
      guides[id] = ExerciseGuide(
        name: name,
        equipment: entry['equipment'] as String?,
        description: entry['description'] as String,
        steps: (entry['steps'] as List<dynamic>).cast(),
        tips: (entry['tips'] as List<dynamic>).cast(),
      );
      if (entry['muscles'] case final Map<String, dynamic> trained) {
        muscles[id] = TrainedMuscles.fromJson(trained);
      }
      pictures[id] = [
        for (final picture in entry['pictures'] as List<dynamic>)
          if (assets.contains('$folder/$picture')) '$folder/$picture',
      ];
    }
    // Our own, own-<exercise id>-start.webp and -end.webp, come first.
    for (final asset in assets.where((a) => a.startsWith('$folder/own-'))) {
      final match = RegExp(r'/own-(.+)-start\.webp$').firstMatch(asset);
      if (match == null) continue;
      final end = '$folder/own-${match[1]}-end.webp';
      pictures[match[1]!] = [asset, if (assets.contains(end)) end];
    }
    exercises.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    return ExerciseLibrary._(exercises, guides, pictures, muscles);
  }

  ExerciseGuide? guideOf(Exercise exercise) => _guides[exercise.id];

  /// One picture, or the start and the end of the movement. May be empty.
  List<String> picturesOf(Exercise exercise) =>
      _pictures[exercise.id] ?? const [];

  /// The built-in table first, then the library's. Null when neither has it.
  TrainedMuscles? musclesOf(Exercise exercise) =>
      builtInMuscles[exercise.id] ?? _muscles[exercise.id];

  /// Whether every word of [query] is in the exercise's names or equipment.
  bool matches(Exercise exercise, String query) {
    final guide = guideOf(exercise);
    final text =
        '${exercise.name} ${guide?.name ?? ''} '
                '${guide?.equipment ?? ''}'
            .toLowerCase();
    return query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .every((word) => text.contains(word));
  }
}

/// Reads the library once, when it is first needed.
class ExerciseLibraryLoader {
  final Future<ExerciseLibrary> Function() _load;
  ExerciseLibrary? _library;

  ExerciseLibraryLoader([this._load = ExerciseLibrary.load]);

  late final Future<ExerciseLibrary> _loading = _load().then(
    (library) => _library = library,
  );

  static Future<ExerciseLibrary> get library async =>
      locator.isRegistered<ExerciseLibraryLoader>()
      ? await locator<ExerciseLibraryLoader>()._loading
      : ExerciseLibrary.empty;

  /// The library if it has been read, so a picture shows without a flicker.
  static ExerciseLibrary? get loaded =>
      locator.isRegistered<ExerciseLibraryLoader>()
      ? locator<ExerciseLibraryLoader>()._library
      : ExerciseLibrary.empty;
}
