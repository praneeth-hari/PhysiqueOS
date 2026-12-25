// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_look.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/training_week_loader.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle_recovery.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/muscle_chooser.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/muscle_map.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/muscle_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

typedef _Loaded = ({
  Map<Muscle, MuscleHistory> muscles,
  MuscleHistory shoulders,
  List<Exercise> unknown,
  LiftUnit unit,
  DateTime now,
});

/// The body, with every muscle in the color of its status.
class MuscleMapScreen extends StatelessWidget {
  final DateTime Function() now;

  const MuscleMapScreen({super.key, this.now = DateTime.now});

  static Future<void> open(BuildContext context) => Navigator.of(
    context,
  ).push(TrainingRoute<void>(builder: (_) => const MuscleMapScreen()));

  static final _shoulders = {
    for (final muscle in Muscle.values)
      if (muscle.group == MuscleGroup.shoulders) muscle,
  };

  Future<_Loaded> _load() async {
    final sessions = await locator<WorkoutRepository>().getSessions();
    final musclesOf = await loadKnownMuscles();
    return (
      muscles: {
        for (final muscle in Muscle.values)
          muscle: MuscleHistory.of({muscle}, sessions, musclesOf),
      },
      shoulders: MuscleHistory.of(_shoulders, sessions, musclesOf),
      unknown: exercisesWithoutMuscles(sessions, musclesOf),
      unit: LiftUnit.of(await locator<GetConfigUsecase>().getConfig()),
      now: now(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final texts = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.muscles)),
      body: SafeArea(
        child: LoadOrRetry(
          load: _load,
          builder: (context, data, reload) {
            void open(String name, MuscleHistory history) =>
                MuscleScreen.open(context, name, history, data.unit, data.now);
            Widget tile(String id, String name, MuscleHistory history) =>
                _MuscleTile(
                  id: id,
                  name: name,
                  history: history,
                  now: data.now,
                  onTap: () => open(name, history),
                );
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                Dimens.spacing16,
                Dimens.spacing8,
                Dimens.spacing16,
                Dimens.spacing24,
              ),
              children: [
                AppCard(
                  padding: const EdgeInsets.all(Dimens.spacing16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: Dimens.spacing12,
                    children: [
                      MuscleMap(
                        statuses: {
                          for (final MapEntry(:key, :value)
                              in data.muscles.entries)
                            key: value.statusAt(data.now),
                        },
                        onTap: (muscle) =>
                            open(muscle.label(l10n), data.muscles[muscle]!),
                      ),
                      Wrap(
                        spacing: Dimens.spacing16,
                        runSpacing: Dimens.spacing8,
                        alignment: WrapAlignment.center,
                        children: [
                          for (final status in MuscleStatus.values)
                            MuscleStatusTag(status),
                        ],
                      ),
                      Text(
                        l10n.musclesTap,
                        textAlign: TextAlign.center,
                        style: texts.bodySmall,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: Dimens.spacing16,
                  ),
                  child: Text(l10n.musclesNote, style: texts.bodySmall),
                ),
                if (data.unknown.isNotEmpty) ...[
                  Text(l10n.musclesUnknown, style: texts.titleMedium),
                  Text(l10n.musclesUnknownHelp),
                  for (final (index, exercise) in data.unknown.indexed)
                    Semantics(
                      identifier: 'muscles-unknown-${index + 1}',
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(exercise.name),
                        trailing: const Icon(Icons.edit_rounded),
                        onTap: () async {
                          if (await MuscleChooser.show(
                            context,
                            exercise,
                            null,
                          )) {
                            await reload();
                          }
                        },
                      ),
                    ),
                  const SizedBox(height: Dimens.spacing16),
                ],
                Text(l10n.musclesAll, style: texts.titleMedium),
                for (final muscle in Muscle.values) ...[
                  if (muscle == Muscle.frontDelts)
                    tile('shoulders', l10n.gymMuscleShoulders, data.shoulders),
                  tile(muscle.id, muscle.label(l10n), data.muscles[muscle]!),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MuscleTile extends StatelessWidget {
  final String id;
  final String name;
  final MuscleHistory history;
  final DateTime now;
  final VoidCallback onTap;

  const _MuscleTile({
    required this.id,
    required this.name,
    required this.history,
    required this.now,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    identifier: 'muscle-$id',
    child: ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MuscleStatusTag(history.statusAt(now)),
          if (history.last case final last?)
            Text(describeAgo(physiqueStringsOf(context), last.end, now)),
        ],
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    ),
  );
}
