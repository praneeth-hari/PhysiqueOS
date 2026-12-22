// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/personal_records.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_history_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// A record and what it beat. Opens the exercise.
class RecordTile extends StatelessWidget {
  final NewRecord record;
  final LiftUnit unit;

  /// After the kind of record, such as the date.
  final String? detail;
  final bool opensExercise;

  /// Off on the exercise's own page.
  final bool namesExercise;

  const RecordTile({
    super.key,
    required this.record,
    required this.unit,
    this.detail,
    this.opensExercise = true,
    this.namesExercise = true,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final label = record.label(context, unit);
    String format(double value) => record.kind.format(context, unit, value);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        Icons.emoji_events_rounded,
        color: Theme.of(context).colorScheme.primary,
      ),
      title: Text(namesExercise ? record.exercise.name : label),
      subtitle: Text(
        [
          if (namesExercise) label,
          ?detail,
          physiqueStringsOf(context).progressBefore(format(record.previous)),
        ].join(' · '),
      ),
      // Large text shrinks here, where there is no second line.
      trailing: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 104),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(format(record.value), style: text.titleMedium),
        ),
      ),
      onTap: opensExercise
          ? () => ExerciseHistoryScreen.open(context, record.exercise)
          : null,
    );
  }
}

/// Shown once, right after the workout that brought the records.
class NewRecordsDialog extends StatelessWidget {
  final List<NewRecord> records;
  final LiftUnit unit;

  const NewRecordsDialog({
    super.key,
    required this.records,
    required this.unit,
  });

  /// Nothing when the workout [sessionId] brought none. The workout is stored
  /// by now, so a failure here only leaves out the message.
  static Future<void> showFor(BuildContext context, String sessionId) async {
    final List<NewRecord> records;
    final LiftUnit unit;
    try {
      final sessions = await locator<WorkoutRepository>().getSessions();
      records = newRecords(
        sessions.firstWhere((session) => session.id == sessionId),
        sessions,
      );
      unit = LiftUnit.of(await locator<GetConfigUsecase>().getConfig());
    } on Object catch (e, stack) {
      Logger(
        'NewRecordsDialog',
      ).warning('Could not look for records', e, stack);
      return;
    }
    if (records.isEmpty || !context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => NewRecordsDialog(records: records, unit: unit),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    icon: Icon(
      Icons.emoji_events_rounded,
      size: 48,
      color: Theme.of(context).colorScheme.primary,
    ),
    title: Text(
      physiqueStringsOf(context).recordsNew(records.length),
      textAlign: TextAlign.center,
    ),
    content: SizedBox(
      width: double.maxFinite,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final record in records)
              RecordTile(record: record, unit: unit, opensExercise: false),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(S.of(context).dialogOKLabel),
      ),
    ],
  );
}
