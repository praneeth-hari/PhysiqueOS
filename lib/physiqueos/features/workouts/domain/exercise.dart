// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

enum MuscleGroup { chest, back, legs, shoulders, arms, core }

/// What a set of the exercise records.
enum ExerciseKind {
  /// Weight and repetitions.
  weighted,

  /// Repetitions, with added weight if there is any.
  bodyweight,

  /// Seconds.
  timed,
}

class Exercise {
  /// Never changes for a built-in exercise: sessions refer to it.
  final String id;
  final String name;
  final MuscleGroup muscle;
  final ExerciseKind kind;

  const Exercise(
    this.id,
    this.name,
    this.muscle, [
    this.kind = ExerciseKind.weighted,
  ]);

  factory Exercise.fromJson(String id, Map<String, dynamic> json) => Exercise(
    id,
    json['name'] as String,
    MuscleGroup.values.byName(json['muscle'] as String),
    ExerciseKind.values.byName(json['kind'] as String),
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'muscle': muscle.name,
    'kind': kind.name,
  };
}

/// The exercises every installation has. Append only; never change an id.
const builtInExercises = [
  Exercise('bench-press', 'Bench press', MuscleGroup.chest),
  Exercise('incline-bench-press', 'Incline bench press', MuscleGroup.chest),
  Exercise('dumbbell-press', 'Dumbbell bench press', MuscleGroup.chest),
  Exercise(
    'incline-dumbbell-press',
    'Incline dumbbell press',
    MuscleGroup.chest,
  ),
  Exercise('chest-press-machine', 'Chest press machine', MuscleGroup.chest),
  Exercise('cable-fly', 'Cable fly', MuscleGroup.chest),
  Exercise('push-up', 'Push-up', MuscleGroup.chest, ExerciseKind.bodyweight),
  Exercise('dip', 'Dip', MuscleGroup.chest, ExerciseKind.bodyweight),
  Exercise('deadlift', 'Deadlift', MuscleGroup.back),
  Exercise('barbell-row', 'Barbell row', MuscleGroup.back),
  Exercise('dumbbell-row', 'Dumbbell row', MuscleGroup.back),
  Exercise('seated-cable-row', 'Seated cable row', MuscleGroup.back),
  Exercise('lat-pulldown', 'Lat pulldown', MuscleGroup.back),
  Exercise('pull-up', 'Pull-up', MuscleGroup.back, ExerciseKind.bodyweight),
  Exercise('chin-up', 'Chin-up', MuscleGroup.back, ExerciseKind.bodyweight),
  Exercise('back-extension', 'Back extension', MuscleGroup.back),
  Exercise('back-squat', 'Back squat', MuscleGroup.legs),
  Exercise('front-squat', 'Front squat', MuscleGroup.legs),
  Exercise('goblet-squat', 'Goblet squat', MuscleGroup.legs),
  Exercise('leg-press', 'Leg press', MuscleGroup.legs),
  Exercise('romanian-deadlift', 'Romanian deadlift', MuscleGroup.legs),
  Exercise('lunge', 'Dumbbell lunge', MuscleGroup.legs),
  Exercise('bulgarian-split-squat', 'Bulgarian split squat', MuscleGroup.legs),
  Exercise('hip-thrust', 'Hip thrust', MuscleGroup.legs),
  Exercise('leg-extension', 'Leg extension', MuscleGroup.legs),
  Exercise('leg-curl', 'Leg curl', MuscleGroup.legs),
  Exercise('calf-raise', 'Calf raise', MuscleGroup.legs),
  Exercise('overhead-press', 'Overhead press', MuscleGroup.shoulders),
  Exercise(
    'dumbbell-shoulder-press',
    'Dumbbell shoulder press',
    MuscleGroup.shoulders,
  ),
  Exercise('lateral-raise', 'Lateral raise', MuscleGroup.shoulders),
  Exercise('rear-delt-fly', 'Rear delt fly', MuscleGroup.shoulders),
  Exercise('face-pull', 'Face pull', MuscleGroup.shoulders),
  Exercise('shrug', 'Shrug', MuscleGroup.shoulders),
  Exercise('barbell-curl', 'Barbell curl', MuscleGroup.arms),
  Exercise('dumbbell-curl', 'Dumbbell curl', MuscleGroup.arms),
  Exercise('hammer-curl', 'Hammer curl', MuscleGroup.arms),
  Exercise('triceps-pushdown', 'Triceps pushdown', MuscleGroup.arms),
  Exercise(
    'overhead-triceps-extension',
    'Overhead triceps extension',
    MuscleGroup.arms,
  ),
  Exercise('skull-crusher', 'Skull crusher', MuscleGroup.arms),
  Exercise('plank', 'Plank', MuscleGroup.core, ExerciseKind.timed),
  Exercise('side-plank', 'Side plank', MuscleGroup.core, ExerciseKind.timed),
  Exercise(
    'hanging-leg-raise',
    'Hanging leg raise',
    MuscleGroup.core,
    ExerciseKind.bodyweight,
  ),
  Exercise('crunch', 'Crunch', MuscleGroup.core, ExerciseKind.bodyweight),
  Exercise('cable-crunch', 'Cable crunch', MuscleGroup.core),
];
