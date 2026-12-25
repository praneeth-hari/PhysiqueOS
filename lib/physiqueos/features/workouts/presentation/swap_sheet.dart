// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/exercise_library.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise_swap.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_picker.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_picture.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Offers the exercises related to one, to take its place. Closes with the
/// pick.
class SwapSheet extends StatelessWidget {
  final Exercise exercise;

  /// Ids not to offer: those the workout already has.
  final Set<String> taken;

  const SwapSheet({super.key, required this.exercise, required this.taken});

  static Future<Exercise?> open(
    BuildContext context,
    Exercise exercise, {
    required Set<String> taken,
  }) => showModalBottomSheet<Exercise>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => SwapSheet(exercise: exercise, taken: taken),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.7,
      child: LoadOrRetry(
        load: () async => (
          own: await locator<WorkoutRepository>().getExercises(),
          library: await ExerciseLibraryLoader.library,
        ),
        builder: (context, loaded, _) {
          final library = loaded.library;
          final related = relatedExercises(exercise, [
            for (final other in [...loaded.own, ...library.exercises])
              if (!taken.contains(other.id)) other,
          ], musclesOf: library.musclesOf);
          return ListView(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Dimens.spacing16,
                ),
                child: Text(
                  l10n.gymSwapTitle(exercise.name),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              for (final other in related)
                Semantics(
                  identifier: 'swap-${other.id}',
                  child: ListTile(
                    leading: ExerciseThumbnail(
                      other,
                      otherwise: const SizedBox.square(
                        dimension: 48,
                        child: Icon(Icons.fitness_center_rounded),
                      ),
                    ),
                    title: Text(other.name),
                    subtitle: Text(
                      [
                        other.muscle.label(l10n),
                        ?library.guideOf(other)?.equipment,
                      ].join(' · '),
                    ),
                    onTap: () => Navigator.pop(context, other),
                  ),
                ),
              Semantics(
                identifier: 'swap-all',
                child: ListTile(
                  leading: const Icon(Icons.search_rounded),
                  title: Text(l10n.gymSwapAll),
                  onTap: () async {
                    final picked = await ExercisePicker.open(context);
                    if (picked != null && context.mounted) {
                      Navigator.pop(context, picked);
                    }
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
