// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/safe_url_launcher.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_look.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/exercise_library.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/personal_records.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_picture.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_progress.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/muscle_chooser.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/session_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// How one exercise is done, its records, and every workout it was in.
class ExerciseHistoryScreen extends StatelessWidget {
  final Exercise exercise;

  const ExerciseHistoryScreen({super.key, required this.exercise});

  static Future<void> open(BuildContext context, Exercise exercise) =>
      Navigator.of(context).push(
        TrainingRoute<void>(
          builder: (_) => ExerciseHistoryScreen(exercise: exercise),
        ),
      );

  Future<
    ({
      LiftUnit unit,
      List<WorkoutSession> sessions,
      ExerciseLibrary library,
      TrainedMuscles? chosen,
    })
  >
  _load() async => (
    library: await ExerciseLibraryLoader.library,
    chosen: (await locator<WorkoutRepository>().getMuscles())[exercise.id],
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
          builder: (context, data, reload) {
            final best = bestOf(
              exercise.kind,
              setsOf(exercise.id, data.sessions),
            );
            final pictures = data.library.picturesOf(exercise);
            final guide = data.library.guideOf(exercise);
            return ListView(
              children: [
                if (pictures.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(Dimens.spacing16),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 320),
                        child: ExerciseMotion(
                          name: exercise.name,
                          pictures: pictures,
                        ),
                      ),
                    ),
                  ),
                if (guide != null) _Guide(exercise, guide),
                if (data.library.musclesOf(exercise) case final muscles?)
                  if (muscles.main.isNotEmpty)
                    ListTile(
                      title: Text(l10n.musclesTrained),
                      subtitle: Text(muscles.describe(l10n)),
                    )
                  else
                    const SizedBox.shrink()
                else
                  Semantics(
                    identifier: 'exercise-muscles',
                    child: ListTile(
                      title: Text(l10n.musclesTrained),
                      subtitle: Text(
                        data.chosen?.describe(l10n) ?? l10n.musclesNotChosen,
                      ),
                      trailing: const Icon(Icons.edit_rounded),
                      onTap: () async {
                        if (await MuscleChooser.show(
                          context,
                          exercise,
                          data.chosen,
                        )) {
                          await reload();
                        }
                      },
                    ),
                  ),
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
                ExerciseProgress(
                  exercise: exercise,
                  sessions: data.sessions,
                  unit: data.unit,
                ),
                const Divider(
                  indent: Dimens.spacing16,
                  endIndent: Dimens.spacing16,
                ),
                for (final session in data.sessions)
                  ListTile(
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () async {
                      await SessionScreen.open(context, session.id);
                      await reload();
                    },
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

class _Guide extends StatelessWidget {
  final Exercise exercise;
  final ExerciseGuide guide;

  const _Guide(this.exercise, this.guide);

  Future<void> _openCredit(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = S.of(context).errorOpeningBrowser;
    if (await tryLaunchExternalUrl(ExerciseLibrary.creditUrl)) return;
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final titles = Theme.of(context).textTheme.titleMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Dimens.spacing8,
        children: [
          Text(
            [exercise.muscle.label(l10n), ?guide.equipment].join(' · '),
            style: Theme.of(context).textTheme.labelLarge,
          ),
          Text(guide.description),
          const SizedBox.shrink(),
          Text(l10n.gymExerciseSteps, style: titles),
          for (final (index, step) in guide.steps.indexed)
            _line('${index + 1}.', step),
          if (guide.tips.isNotEmpty) ...[
            const SizedBox.shrink(),
            Text(l10n.gymExerciseTips, style: titles),
            for (final tip in guide.tips) _line('•', tip),
          ],
          // RepDB's licence asks for a visible link.
          Semantics(
            identifier: 'exercise-credit',
            link: true,
            child: TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => _openCredit(context),
              child: Text(l10n.gymExerciseCredit(ExerciseLibrary.creditName)),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _line(String mark, String text) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: Dimens.spacing8,
    children: [
      Text(mark),
      Expanded(child: Text(text)),
    ],
  );
}
