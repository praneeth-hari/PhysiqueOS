// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_look.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/personal_records.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_history_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/record_widgets.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

typedef _Loaded = ({List<WorkoutSession> sessions, LiftUnit unit});

/// Every record by month, and the best of every exercise.
class RecordsScreen extends StatefulWidget {
  const RecordsScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(
    context,
  ).push(TrainingRoute<void>(builder: (_) => const RecordsScreen()));

  @override
  State<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends State<RecordsScreen> {
  bool _showsExercises = false;

  Future<_Loaded> _load() async => (
    sessions: await locator<WorkoutRepository>().getSessions(),
    unit: LiftUnit.of(await locator<GetConfigUsecase>().getConfig()),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.records)),
      body: SafeArea(
        child: LoadOrRetry(
          load: _load,
          builder: (context, data, _) => ListView(
            padding: const EdgeInsets.fromLTRB(
              Dimens.spacing16,
              Dimens.spacing8,
              Dimens.spacing16,
              Dimens.spacing24,
            ),
            children: [
              Wrap(
                spacing: Dimens.spacing8,
                children: [
                  for (final (id, label, exercises) in [
                    ('timeline', l10n.recordsTimeline, false),
                    ('exercises', l10n.recordsExercises, true),
                  ])
                    Semantics(
                      identifier: 'records-$id',
                      child: ChoiceChip(
                        label: Text(label),
                        selected: _showsExercises == exercises,
                        onSelected: (_) =>
                            setState(() => _showsExercises = exercises),
                      ),
                    ),
                ],
              ),
              ...(_showsExercises ? _exercises : _timeline)(context, data),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _timeline(BuildContext context, _Loaded data) {
    final events = recordTimeline(data.sessions);
    if (events.isEmpty) return [_hint(physiqueStringsOf(context).recordsEmpty)];
    final locale = Localizations.localeOf(context).toLanguageTag();
    final months = events.groupListsBy(
      (event) => DateTime(event.session.start.year, event.session.start.month),
    );
    return [
      for (final MapEntry(key: month, value: events) in months.entries)
        _card(context, DateFormat.yMMMM(locale).format(month), [
          for (final event in events)
            RecordTile(
              record: event.record,
              unit: data.unit,
              detail: DateFormat.MMMd(locale).format(event.session.start),
            ),
        ]),
    ];
  }

  /// The ones done last come first.
  List<Widget> _exercises(BuildContext context, _Loaded data) {
    final l10n = physiqueStringsOf(context);
    final exercises = <String, Exercise>{};
    for (final session in data.sessions) {
      if (!session.isFinished) continue;
      for (final done in session.exercises) {
        exercises.putIfAbsent(done.exercise.id, () => done.exercise);
      }
    }
    final best = [
      for (final exercise in exercises.values)
        if (bestOf(exercise.kind, setsOf(exercise.id, data.sessions))
            case final best when best.isNotEmpty)
          (exercise: exercise, best: best),
    ];
    if (best.isEmpty) return [_hint(l10n.recordsNoExercises)];
    return [
      _card(context, l10n.gymBest, [
        for (final (:exercise, :best) in best)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(exercise.name),
            subtitle: Text(
              [
                for (final MapEntry(key: kind, :value) in best.entries)
                  '${kind.label(l10n)} '
                      '${kind.format(context, data.unit, value)}',
              ].join(' · '),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => ExerciseHistoryScreen.open(context, exercise),
          ),
      ]),
    ];
  }

  static Widget _card(
    BuildContext context,
    String title,
    List<Widget> children,
  ) => Padding(
    padding: const EdgeInsets.only(top: Dimens.spacing16),
    child: AppCard(
      padding: const EdgeInsets.all(Dimens.spacing16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          ...children,
        ],
      ),
    ),
  );

  static Widget _hint(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Dimens.spacing24),
    child: Text(text, textAlign: TextAlign.center),
  );
}
