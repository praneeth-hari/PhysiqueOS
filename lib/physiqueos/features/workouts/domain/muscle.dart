// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';

/// The muscles of the map. Stored by name: append only.
enum Muscle {
  chest(MuscleGroup.chest),
  frontDelts(MuscleGroup.shoulders),
  sideDelts(MuscleGroup.shoulders),
  rearDelts(MuscleGroup.shoulders),
  biceps(MuscleGroup.arms),
  triceps(MuscleGroup.arms),
  forearms(MuscleGroup.arms),
  upperBack(MuscleGroup.back),
  lats(MuscleGroup.back),
  lowerBack(MuscleGroup.back),
  abs(MuscleGroup.core),
  obliques(MuscleGroup.core),
  quads(MuscleGroup.legs),
  hamstrings(MuscleGroup.legs),
  glutes(MuscleGroup.legs),
  calves(MuscleGroup.legs);

  const Muscle(this.group);

  final MuscleGroup group;

  /// "front-delts"
  String get id =>
      name.replaceAllMapped(RegExp('[A-Z]'), (m) => '-${m[0]!.toLowerCase()}');
}

/// The muscles an exercise trains, and those that help.
class TrainedMuscles {
  final Set<Muscle> main;
  final Set<Muscle> helping;

  const TrainedMuscles(this.main, [this.helping = const {}]);

  /// Names a newer version of the app added are left out.
  factory TrainedMuscles.fromJson(Map<String, dynamic> json) {
    final names = Muscle.values.asNameMap();
    Set<Muscle> read(String key) => {
      for (final name in json[key] as List<dynamic>? ?? const []) ?names[name],
    };
    return TrainedMuscles(read('main'), read('helping'));
  }

  Map<String, dynamic> toJson() => {
    'main': [for (final muscle in main) muscle.name],
    'helping': [for (final muscle in helping) muscle.name],
  };

  /// How much of a set counts for [muscle].
  double shareOf(Muscle muscle) => main.contains(muscle)
      ? 1
      : helping.contains(muscle)
      ? 0.5
      : 0;
}

const _press = TrainedMuscles(
  {Muscle.chest},
  {Muscle.frontDelts, Muscle.triceps},
);
const _row = TrainedMuscles(
  {Muscle.upperBack, Muscle.lats},
  {Muscle.rearDelts, Muscle.biceps},
);
const _squat = TrainedMuscles(
  {Muscle.quads, Muscle.glutes},
  {Muscle.hamstrings, Muscle.lowerBack},
);
const _lunge = TrainedMuscles(
  {Muscle.quads, Muscle.glutes},
  {Muscle.hamstrings},
);
const _shoulderPress = TrainedMuscles(
  {Muscle.frontDelts},
  {Muscle.sideDelts, Muscle.triceps},
);
const _curl = TrainedMuscles({Muscle.biceps}, {Muscle.forearms});
const _triceps = TrainedMuscles({Muscle.triceps});
const _crunch = TrainedMuscles({Muscle.abs}, {Muscle.obliques});

/// For every built-in exercise.
const builtInMuscles = {
  'bench-press': _press,
  'incline-bench-press': _press,
  'dumbbell-press': _press,
  'incline-dumbbell-press': _press,
  'chest-press-machine': _press,
  'cable-fly': TrainedMuscles({Muscle.chest}, {Muscle.frontDelts}),
  'push-up': _press,
  'dip': TrainedMuscles({Muscle.chest, Muscle.triceps}, {Muscle.frontDelts}),
  'deadlift': TrainedMuscles(
    {Muscle.glutes, Muscle.hamstrings, Muscle.lowerBack},
    {Muscle.quads, Muscle.upperBack, Muscle.lats, Muscle.forearms},
  ),
  'barbell-row': TrainedMuscles(
    {Muscle.upperBack, Muscle.lats},
    {Muscle.rearDelts, Muscle.biceps, Muscle.lowerBack},
  ),
  'dumbbell-row': _row,
  'seated-cable-row': _row,
  'lat-pulldown': TrainedMuscles(
    {Muscle.lats},
    {Muscle.upperBack, Muscle.biceps},
  ),
  'pull-up': TrainedMuscles(
    {Muscle.lats},
    {Muscle.upperBack, Muscle.biceps, Muscle.forearms},
  ),
  'chin-up': TrainedMuscles({Muscle.lats, Muscle.biceps}, {Muscle.upperBack}),
  'back-extension': TrainedMuscles(
    {Muscle.lowerBack},
    {Muscle.glutes, Muscle.hamstrings},
  ),
  'back-squat': _squat,
  'front-squat': _squat,
  'goblet-squat': _squat,
  'leg-press': _lunge,
  'romanian-deadlift': TrainedMuscles(
    {Muscle.hamstrings, Muscle.glutes},
    {Muscle.lowerBack, Muscle.forearms},
  ),
  'lunge': _lunge,
  'bulgarian-split-squat': _lunge,
  'hip-thrust': TrainedMuscles({Muscle.glutes}, {Muscle.hamstrings}),
  'leg-extension': TrainedMuscles({Muscle.quads}),
  'leg-curl': TrainedMuscles({Muscle.hamstrings}, {Muscle.calves}),
  'calf-raise': TrainedMuscles({Muscle.calves}),
  'overhead-press': _shoulderPress,
  'dumbbell-shoulder-press': _shoulderPress,
  'lateral-raise': TrainedMuscles({Muscle.sideDelts}),
  'rear-delt-fly': TrainedMuscles({Muscle.rearDelts}, {Muscle.upperBack}),
  'face-pull': TrainedMuscles({Muscle.rearDelts, Muscle.upperBack}),
  'shrug': TrainedMuscles({Muscle.upperBack}, {Muscle.forearms}),
  'barbell-curl': _curl,
  'dumbbell-curl': _curl,
  'hammer-curl': TrainedMuscles({Muscle.biceps, Muscle.forearms}),
  'triceps-pushdown': _triceps,
  'overhead-triceps-extension': _triceps,
  'skull-crusher': _triceps,
  'plank': _crunch,
  'side-plank': TrainedMuscles({Muscle.obliques}, {Muscle.abs}),
  'hanging-leg-raise': _crunch,
  'crunch': _crunch,
  'cable-crunch': _crunch,
  'bodyweight-squat': _lunge,
  'reverse-lunge': _lunge,
  'glute-bridge': TrainedMuscles({Muscle.glutes}, {Muscle.hamstrings}),
};
