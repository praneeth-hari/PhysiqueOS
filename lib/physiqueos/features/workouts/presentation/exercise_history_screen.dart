// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/personal_records.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The records of one exercise, and every workout it was in.
class ExerciseHistoryScreen extends StatelessWidget {
  final Exercise exercise;

  const ExerciseHistoryScreen({super.key, required this.exercise});

  static Future<void> open(BuildContext context, Exercise exercise) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ExerciseHistoryScreen(exercise: exercise),
        ),
      );

  Future<({LiftUnit unit, List<WorkoutSession> sessions})> _load() async => (
    unit: LiftUnit.of(await locator<GetConfigUsecase>().getConfig()),
    sessions: [
      for (final session in await locator<WorkoutRepository>().getSessions())
        if (session.isFinished &&
            session.exercises.any((e) => e.exercise.id == exercise.id))
          session,
    ],
  );

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(exercise.name)),
      body: SafeArea(
        child: LoadOrRetry(
          load: _load,
          builder: (context, data, _) {
            final best = bestOf(
              exercise.kind,
              setsOf(exercise.id, data.sessions),
            );
            return ListView(
              children: [
                ListTile(
                  title: Text(
                    l10n.gymBest,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  subtitle: best.isEmpty ? Text(l10n.gymNoBest) : null,
                ),
                for (final MapEntry(key: kind, :value) in best.entries)
                  ListTile(
                    leading: const Icon(Icons.emoji_events_rounded),
                    title: Text(kind.label(l10n)),
                    trailing: Text(
                      kind.format(context, data.unit, value),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                const Divider(
                  indent: Dimens.spacing16,
                  endIndent: Dimens.spacing16,
                ),
                for (final session in data.sessions)
                  ListTile(
                    title: Text(
                      DateFormat.yMMMEd(
                        Localizations.localeOf(context).toLanguageTag(),
                      ).format(session.start),
                    ),
                    subtitle: Text(
                      [
                        for (final set in setsOf(exercise.id, [session]))
                          describeSet(context, data.unit, exercise.kind, set),
                      ].join(', '),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
