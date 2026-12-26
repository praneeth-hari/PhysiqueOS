// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';

/// One set. A value the user has not entered is null.
class WorkoutSet {
  final double? weightKg;

  /// Repetitions, or seconds for a timed exercise.
  final int? count;
  final bool isWarmUp;
  final bool isDone;

  /// Whether the user typed a [count] that is the plan's own number: it
  /// then shows as theirs.
  final bool isEntered;

  const WorkoutSet({
    this.weightKg,
    this.count,
    this.isWarmUp = false,
    this.isDone = false,
    this.isEntered = false,
  });

  factory WorkoutSet.fromJson(Map<String, dynamic> json) {
    final weightKg = (json['weightKg'] as num?)?.toDouble();
    final count = json['count'] as int?;
    if ((weightKg != null && !(weightKg.isFinite && weightKg >= 0)) ||
        (count != null && count < 0)) {
      throw FormatException('Not a set', json);
    }
    return WorkoutSet(
      weightKg: weightKg,
      count: count,
      isWarmUp: json['isWarmUp'] as bool? ?? false,
      isDone: json['isDone'] as bool? ?? false,
      isEntered: json['isEntered'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'weightKg': ?weightKg,
    'count': ?count,
    if (isWarmUp) 'isWarmUp': true,
    if (isDone) 'isDone': true,
    if (isEntered) 'isEntered': true,
  };

  WorkoutSet copyWith({
    double? Function()? weightKg,
    int? Function()? count,
    bool? isWarmUp,
    bool? isDone,
    bool? isEntered,
  }) => WorkoutSet(
    weightKg: weightKg == null ? this.weightKg : weightKg(),
    count: count == null ? this.count : count(),
    isWarmUp: isWarmUp ?? this.isWarmUp,
    isDone: isDone ?? this.isDone,
    isEntered: isEntered ?? this.isEntered,
  );

  /// Counts for volume and records: done, with something in it, no warm-up.
  bool get counts => isDone && !isWarmUp && (count ?? 0) > 0;
}

typedef RepRange = ({int from, int to});

/// The sets of one exercise. Keeps the exercise as it was, so a session still
/// reads right after a custom exercise is renamed or deleted.
class SessionExercise {
  final Exercise exercise;
  final List<WorkoutSet> sets;

  /// The repetitions, or seconds, a plan asks for: 8 to 12.
  final RepRange? goal;

  const SessionExercise(this.exercise, this.sets, {this.goal});

  factory SessionExercise.fromJson(Map<String, dynamic> json) =>
      SessionExercise(
        Exercise.fromJson(
          json['id'] as String,
          json['exercise'] as Map<String, dynamic>,
        ),
        [
          for (final set in json['sets'] as List<dynamic>)
            WorkoutSet.fromJson(set as Map<String, dynamic>),
        ],
        goal: switch (json['goal']) {
          [final int from, final int to] => (from: from, to: to),
          _ => null,
        },
      );

  Map<String, dynamic> toJson() => {
    'id': exercise.id,
    'exercise': exercise.toJson(),
    'sets': [for (final set in sets) set.toJson()],
    if (goal case final goal?) 'goal': [goal.from, goal.to],
  };

  SessionExercise withSets(List<WorkoutSet> sets) =>
      SessionExercise(exercise, sets, goal: goal);

  /// Weight times repetitions over the counting sets, in kg.
  double get volume => exercise.kind == ExerciseKind.timed
      ? 0
      : sets
            .where((set) => set.counts)
            .map((set) => (set.weightKg ?? 0) * set.count!)
            .sum;
}

/// How far a session got into upstream's diary as an activity (plan AD-9).
enum ActivityLink {
  /// The user did not ask for one.
  none,

  /// Asked for, and not known to be written.
  pending,
  linked,

  /// The user removed it from the diary. It is never written again.
  unlinkedByUser,
}

class WorkoutSession {
  final String id;
  final String name;
  final DateTime start;

  /// Null while the workout is running.
  final DateTime? end;
  final List<SessionExercise> exercises;

  /// How hard it was, 1 to 10.
  final int? effort;
  final ActivityLink link;

  /// The routine it was started from. Null for an empty workout, and for one
  /// from before this was stored.
  final String? routineId;

  const WorkoutSession({
    required this.id,
    required this.name,
    required this.start,
    this.end,
    this.exercises = const [],
    this.effort,
    this.link = ActivityLink.none,
    this.routineId,
  });

  factory WorkoutSession.fromJson(String id, Map<String, dynamic> json) {
    final end = json['end'] as String?;
    return WorkoutSession(
      id: id,
      name: json['name'] as String,
      start: DateTime.parse(json['start'] as String),
      end: end == null ? null : DateTime.parse(end),
      exercises: [
        for (final exercise in json['exercises'] as List<dynamic>)
          SessionExercise.fromJson(exercise as Map<String, dynamic>),
      ],
      effort: json['effort'] as int?,
      link: ActivityLink.values.byName(json['link'] as String),
      routineId: json['routine'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'start': start.toIso8601String(),
    'end': ?end?.toIso8601String(),
    'exercises': [for (final exercise in exercises) exercise.toJson()],
    'effort': ?effort,
    'link': link.name,
    'routine': ?routineId,
  };

  WorkoutSession copyWith({
    String? name,
    DateTime? start,
    DateTime? end,
    List<SessionExercise>? exercises,
    int? effort,
    ActivityLink? link,
  }) => WorkoutSession(
    id: id,
    name: name ?? this.name,
    start: start ?? this.start,
    end: end ?? this.end,
    exercises: exercises ?? this.exercises,
    effort: effort ?? this.effort,
    link: link ?? this.link,
    routineId: routineId,
  );

  bool get isFinished => end != null;

  double get minutes => (end ?? start).difference(start).inSeconds / 60;

  double get volume => exercises.map((exercise) => exercise.volume).sum;

  int get countingSets => exercises
      .expand((exercise) => exercise.sets)
      .where((set) => set.counts)
      .length;

  /// With every set that has something in it as done, and none that is empty:
  /// what is entered for a finished workout was done.
  WorkoutSession get allDone => copyWith(
    exercises: [
      for (final exercise in exercises)
        if ([
              for (final set in exercise.sets)
                if (set.isDone || set.weightKg != null || set.count != null)
                  set.copyWith(isDone: true),
            ]
            case final sets when sets.isNotEmpty)
          exercise.withSets(sets),
    ],
  );

  /// Without the sets that were planned and not done.
  WorkoutSession get onlyDone => copyWith(
    exercises: [
      for (final exercise in exercises)
        if (exercise.sets.any((set) => set.isDone))
          exercise.withSets([
            for (final set in exercise.sets)
              if (set.isDone) set,
          ]),
    ],
  );
}

/// A workout to start from: its exercises, and sets with nothing done.
class Routine {
  final String id;
  final String name;
  final List<SessionExercise> exercises;

  const Routine({
    required this.id,
    required this.name,
    required this.exercises,
  });

  factory Routine.fromJson(String id, Map<String, dynamic> json) => Routine(
    id: id,
    name: json['name'] as String,
    exercises: [
      for (final exercise in json['exercises'] as List<dynamic>)
        SessionExercise.fromJson(exercise as Map<String, dynamic>),
    ],
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'exercises': [for (final exercise in exercises) exercise.toJson()],
  };
}
