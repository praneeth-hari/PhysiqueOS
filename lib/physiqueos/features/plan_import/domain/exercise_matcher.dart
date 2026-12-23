// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';

/// Finds the app's exercises for the names a plan uses.
class ExerciseMatcher {
  final List<({Exercise exercise, Set<String> words, String last})> _known;

  /// [names] gives each exercise's names, the first being the one shown. The
  /// first of two that fit as well wins.
  ExerciseMatcher(Iterable<({Exercise exercise, Iterable<String> names})> all)
    : _known = [
        for (final (:exercise, :names) in all)
          for (final name in names)
            if (_wordsOf(name) case final words when words.isNotEmpty)
              (exercise: exercise, words: words.toSet(), last: words.last),
      ];

  /// The exercises [name] can mean, best first: "Pendulum squat or leg press" are
  /// two. Empty when the app knows none.
  List<Exercise> find(String name) {
    final found = <String, Exercise>{};
    for (final spellings in _choicesIn(name)) {
      final best = maxBy(spellings.map(_best).nonNulls, (match) => match.score);
      if (best != null) found[best.exercise.id] ??= best.exercise;
    }
    return found.values.toList();
  }

  /// "Incline or flat bench press": "incline bench press" and "flat bench press". Each
  /// choice is a list of what it may stand for.
  static List<List<List<String>>> _choicesIn(String name) {
    final parts = name.split(RegExp(r'\s+or\s+|\s*/\s*', caseSensitive: false));
    final last = _wordsOf(parts.last);
    return [
      for (final part in parts.take(parts.length - 1))
        if (_wordsOf(part) case final words)
          [
            words,
            for (var i = 1; i < last.length; i++) [...words, ...last.skip(i)],
          ],
      [last],
    ];
  }

  ({Exercise exercise, double score})? _best(List<String> words) {
    if (words.isEmpty) return null;
    ({Exercise exercise, double score})? best;
    for (final known in _known) {
      final score = _score(words.toSet(), words.last, known.words, known.last);
      if (score > (best?.score ?? 0.549)) {
        best = (exercise: known.exercise, score: score);
      }
    }
    return best;
  }

  static double _score(
    Set<String> asked,
    String askedLast,
    Set<String> known,
    String knownLast,
  ) {
    if (!known.contains(askedLast) || !asked.contains(knownLast)) return 0;
    for (final kinds in _kinds) {
      final one = asked.intersection(kinds);
      final other = known.intersection(kinds);
      if (one.isNotEmpty &&
          other.isNotEmpty &&
          one.intersection(other).isEmpty) {
        return 0;
      }
    }
    if (_different.any((w) => asked.contains(w) != known.contains(w))) return 0;
    final shared = asked.intersection(known).length;
    return shared /
        (shared +
            0.6 * (known.length - shared) +
            0.4 * (asked.length - shared));
  }

  /// One of each: a dumbbell curl is no barbell curl.
  static const _kinds = [
    {'incline', 'decline', 'bench'},
    {'seated', 'standing', 'lying', 'hanging'},
    {'wide', 'close', 'narrow', 'neutral'},
    {
      'dumbbell',
      'barbell',
      'cable',
      'ez',
      'kettlebell',
      'smith',
      'banded',
      'machine',
      'trx',
      'ring',
      'landmine',
    },
  ];

  /// With one of these it is another exercise.
  static const _different = [
    'reverse',
    'single',
    'pause',
    'upright',
    'front',
    'sumo',
    'bulgarian',
    'romanian',
    'hack',
    'goblet',
    'wrist',
    'hammer',
    'preacher',
    'overhead',
    'nordic',
    'calf',
    'leg',
    'hip',
    'hold',
    'split',
    'arnold',
  ];

  static final _phrases = {
    RegExp(r'\bpull[\s\-]?ups?\b'): 'pullup',
    RegExp(r'\bpush[\s\-]?ups?\b'): 'pushup',
    RegExp(r'\bchin[\s\-]?ups?\b'): 'chinup',
    RegExp(r'\bsit[\s\-]?ups?\b'): 'situp',
    RegExp(r'\bpull[\s\-]?downs?\b'): 'pulldown',
    RegExp(r'\bpush[\s\-]?downs?\b'): 'pushdown',
    RegExp(r'\blat pulldown\b'): 'pulldown',
    RegExp(r'\bone[\s\-]arm\b'): 'single arm',
    RegExp(r'\b(db|dumbell)\b'): 'dumbbell',
    RegExp(r'\bbb\b'): 'barbell',
    RegExp(r'\brdl\b'): 'romanian deadlift',
    RegExp(r'\bohp\b'): 'overhead press',
    RegExp(r'\bflat (?!bench)'): 'bench ',
    RegExp(r'\bflat bench'): 'bench',
    RegExp(r'\breverse (pec deck|fly|flye|flies)\b'): 'rear delt fly',
    RegExp(r'\bfl(yes?|ies)\b'): 'fly',
    RegExp(r'\bcalves\b'): 'calf',
  };

  static const _filler = {
    ...{'a', 'the', 'with', 'on', 'in'},
    ...{'grip', 'bar', 'slow', 'light', 'heavy'},
  };

  static List<String> _wordsOf(String name) {
    var text = name
        .toLowerCase()
        .replaceAll(RegExp(r'\([^)]*\)?'), ' ')
        // "Strict crunch, 3-sec hold"
        .replaceFirst(RegExp(r',.*'), '');
    for (final MapEntry(:key, :value) in _phrases.entries) {
      text = text.replaceAll(key, value);
    }
    return [
      for (final word in text.split(RegExp('[^a-z]+')))
        if (word.isNotEmpty && !_filler.contains(word))
          word.endsWith('ches')
              ? word.substring(0, word.length - 2)
              : word.endsWith('s') && !word.endsWith('ss') && word.length > 3
              ? word.substring(0, word.length - 1)
              : word,
    ];
  }

  static final _groups = [
    (MuscleGroup.core, r'crunch|plank|\babs?\b|situp|(leg|knee) raise|twist'),
    (
      MuscleGroup.legs,
      r'squat|\bleg\b|calf|lunge|deadlift|hamstring|glute|\bhip\b|quad|step up',
    ),
    (MuscleGroup.shoulders, r'upright row|face pull'),
    (MuscleGroup.back, r'\brow\b|pulldown|pullup|chinup|back extension'),
    (
      MuscleGroup.arms,
      r'curl|tricep|bicep|pushdown|skull|wrist|forearm|kickback',
    ),
    (
      MuscleGroup.shoulders,
      r'lateral|side raise|shoulder|overhead|delt|shrug|front raise|arnold',
    ),
    (MuscleGroup.chest, r'bench|chest|\bfly\b|pushup|\bpec\b|incline|\bdip\b'),
  ];

  /// The muscles an exercise the app does not know trains, going by its name.
  /// Null when that says nothing.
  static MuscleGroup? muscleOf(String name) {
    final text = _wordsOf(name).join(' ');
    return _groups
        .firstWhereOrNull((group) => RegExp(group.$2).hasMatch(text))
        ?.$1;
  }

  /// "Lying leg raise" needs no weight.
  static bool needsNoWeight(String name) => RegExp(
    r'crunch|situp|pushup|pullup|chinup|(leg|knee) raise',
  ).hasMatch(_wordsOf(name).join(' '));
}
