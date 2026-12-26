// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';

/// The moves of the warm-up before a workout and of the stretches after it.
/// They are not exercises: nothing counts them.
enum RoutineMove {
  cardio,
  armCircles,
  bandPullAparts,
  bandRotations,
  inclinePushUps,
  wallSlides,
  catCow,
  birdDog,
  shoulderShrugs,
  legSwings,
  bodyweightSquats,
  gluteBridges,
  ankleCircles,
  lighterSets,
  chestStretch,
  shoulderStretch,
  bicepsStretch,
  tricepsStretch,
  wristStretch,
  neckStretch,
  latStretch,
  childsPose,
  thighStretch,
  hipStretch,
  hamstringStretch,
  calfStretch,
}

const _mostMoves = 4;
const _mostStretches = 5;

List<RoutineMove> _movesFor(Muscle muscle) => switch (muscle.group) {
  MuscleGroup.chest => const [
    RoutineMove.armCircles,
    RoutineMove.bandRotations,
    RoutineMove.inclinePushUps,
  ],
  MuscleGroup.shoulders => const [
    RoutineMove.armCircles,
    RoutineMove.bandPullAparts,
    RoutineMove.wallSlides,
  ],
  MuscleGroup.back =>
    muscle == Muscle.lowerBack
        ? const [RoutineMove.catCow, RoutineMove.birdDog]
        : const [
            RoutineMove.catCow,
            RoutineMove.bandPullAparts,
            RoutineMove.shoulderShrugs,
          ],
  MuscleGroup.arms => const [RoutineMove.armCircles],
  MuscleGroup.core => const [RoutineMove.catCow],
  MuscleGroup.legs =>
    muscle == Muscle.calves
        ? const [RoutineMove.ankleCircles]
        : const [
            RoutineMove.legSwings,
            RoutineMove.bodyweightSquats,
            RoutineMove.gluteBridges,
          ],
};

RoutineMove _stretchFor(Muscle muscle) => switch (muscle) {
  Muscle.chest => RoutineMove.chestStretch,
  Muscle.frontDelts ||
  Muscle.sideDelts ||
  Muscle.rearDelts => RoutineMove.shoulderStretch,
  Muscle.biceps => RoutineMove.bicepsStretch,
  Muscle.triceps => RoutineMove.tricepsStretch,
  Muscle.forearms => RoutineMove.wristStretch,
  Muscle.upperBack => RoutineMove.neckStretch,
  Muscle.lats => RoutineMove.latStretch,
  Muscle.lowerBack || Muscle.abs || Muscle.obliques => RoutineMove.childsPose,
  Muscle.quads => RoutineMove.thighStretch,
  Muscle.glutes => RoutineMove.hipStretch,
  Muscle.hamstrings => RoutineMove.hamstringStretch,
  Muscle.calves => RoutineMove.calfStretch,
};

/// Light cardio, moves for [muscles], the first ones first, and lighter sets of
/// the first exercise.
List<RoutineMove> warmUpFor(Iterable<Muscle> muscles) {
  final lists = [for (final muscle in muscles) _movesFor(muscle)];
  // One of each muscle in turn, so that none is left out.
  final moves = <RoutineMove>{
    for (var turn = 0; turn < 3; turn++)
      for (final list in lists) ?list.elementAtOrNull(turn),
  };
  return [
    RoutineMove.cardio,
    ...moves.take(_mostMoves),
    RoutineMove.lighterSets,
  ];
}

/// A stretch for each of [muscles], the first ones first.
List<RoutineMove> stretchesFor(Iterable<Muscle> muscles) => {
  for (final muscle in muscles) _stretchFor(muscle),
}.take(_mostStretches).toList();

/// The pictures that show each move, by file name: from the exercise library,
/// or the app's own in `assets/physiqueos/moves/`.
const movePictures = <RoutineMove, String>{
  RoutineMove.armCircles: 'arm-circles',
  RoutineMove.wallSlides: 'wall-slides',
  RoutineMove.ankleCircles: 'ankle-circles',
  RoutineMove.bicepsStretch: 'biceps-stretch',
  RoutineMove.cardio: 'incline-treadmill-walk',
  RoutineMove.bandPullAparts: 'band-pull-apart',
  RoutineMove.bandRotations: 'band-shoulder-external-rotation',
  RoutineMove.inclinePushUps: 'incline-push-ups',
  RoutineMove.catCow: 'cat-cow',
  RoutineMove.birdDog: 'bird-dog',
  RoutineMove.shoulderShrugs: 'dead-hang',
  RoutineMove.legSwings: 'leg-swing-front-to-back',
  RoutineMove.bodyweightSquats: 'bodyweight-squat',
  RoutineMove.gluteBridges: 'glute-bridge',
  RoutineMove.chestStretch: 'doorway-chest-stretch',
  RoutineMove.shoulderStretch: 'cross-body-shoulder-stretch',
  RoutineMove.tricepsStretch: 'overhead-triceps-stretch',
  RoutineMove.wristStretch: 'kneeling-wrist-stretch',
  RoutineMove.neckStretch: 'neck-side-stretch',
  RoutineMove.latStretch: 'bench-lat-stretch',
  RoutineMove.childsPose: 'childs-pose',
  RoutineMove.thighStretch: 'standing-quad-stretch',
  RoutineMove.hipStretch: 'kneeling-hip-flexor-stretch',
  RoutineMove.hamstringStretch: 'wall-hamstring-stretch',
  RoutineMove.calfStretch: 'standing-calf-stretch',
};
