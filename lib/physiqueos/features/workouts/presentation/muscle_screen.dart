// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_look.dart';
import 'package:opennutritracker/physiqueos/core/presentation/dialogs.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle_recovery.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/muscle_map.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// A muscle's status, how much it was trained lately, and every workout that
/// trained it.
class MuscleScreen extends StatelessWidget {
  final String name;
  final MuscleHistory history;
  final LiftUnit unit;
  final DateTime now;

  const MuscleScreen({
    super.key,
    required this.name,
    required this.history,
    required this.unit,
    required this.now,
  });

  static Future<void> open(
    BuildContext context,
    String name,
    MuscleHistory history,
    LiftUnit unit,
    DateTime now,
  ) => Navigator.of(context).push(
    TrainingRoute<void>(
      builder: (_) =>
          MuscleScreen(name: name, history: history, unit: unit, now: now),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final texts = Theme.of(context).textTheme;
    final last = history.last;
    final status = history.statusAt(now);
    final week = history.lastWeeks(1, now).map((done) => done.sets).sum;
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: SafeArea(
        child: ListView(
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
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Dimens.spacing8,
                children: [
                  DefaultTextStyle.merge(
                    style: texts.titleMedium,
                    child: MuscleStatusTag(status),
                  ),
                  if (last == null)
                    Text(l10n.muscleNever)
                  else ...[
                    if (now.isBefore(history.recoveredAt!))
                      Text(
                        l10n.muscleFrom(
                          DateFormat.MMMEd(
                            locale,
                          ).add_jm().format(history.recoveredAt!),
                        ),
                      ),
                    _line(
                      l10n.muscleLast,
                      describeAgo(l10n, last.end, now),
                      texts,
                    ),
                    _line(l10n.muscleWeek, formatNumber(week), texts),
                    _line(
                      l10n.muscleOften,
                      '${history.lastWeeks(4, now).length}',
                      texts,
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Dimens.spacing16),
              child: Text(l10n.musclesNote, style: texts.bodySmall),
            ),
            if (last != null) ...[
              Text(l10n.gymHistory, style: texts.titleMedium),
              Text(l10n.muscleHalf, style: texts.bodySmall),
            ],
            for (final done in history.work)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  DateFormat.yMMMEd(locale).format(done.session.start),
                ),
                subtitle: Text(
                  '${[l10n.muscleSets(done.sets, formatNumber(done.sets)), if (done.volume > 0) l10n.muscleVolume(unit.formatTotal(context, done.volume))].join(' · ')}\n'
                  '${done.exercises.map((e) => e.exercise.name).join(', ')}',
                ),
              ),
          ],
        ),
      ),
    );
  }

  static Widget _line(String label, String value, TextTheme texts) => Row(
    spacing: Dimens.spacing16,
    children: [
      Expanded(flex: 3, child: Text(label)),
      Expanded(
        flex: 2,
        child: Text(value, style: texts.titleSmall, textAlign: TextAlign.end),
      ),
    ],
  );
}
