// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/features/trends/domain/training_history.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_history_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/records_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The heaviest set of a few exercises. Each opens its exercise, and the title
/// every record.
class BestSetsCard extends StatelessWidget {
  final List<BestSet> sets;
  final LiftUnit unit;

  const BestSetsCard({super.key, required this.sets, required this.unit});

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final theme = Theme.of(context);
    final texts = theme.textTheme;
    final quiet = theme.colorScheme.onSurfaceVariant;
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: Dimens.spacing8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            identifier: 'trends-records',
            button: true,
            child: InkWell(
              onTap: () => RecordsScreen.open(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Dimens.spacing20,
                  vertical: Dimens.spacing12,
                ),
                child: Row(
                  spacing: Dimens.spacing8,
                  children: [
                    Icon(Icons.emoji_events_outlined, size: 20, color: quiet),
                    Expanded(
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: Dimens.spacing12,
                        children: [
                          Text(
                            l10n.trendsBest,
                            style: texts.labelLarge?.copyWith(color: quiet),
                          ),
                          Text(
                            l10n.trendsBestAll,
                            style: texts.bodySmall?.copyWith(color: quiet),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, size: 20, color: quiet),
                  ],
                ),
              ),
            ),
          ),
          for (final (index, (:exercise, :set)) in sets.indexed)
            Semantics(
              identifier: 'trends-best-${index + 1}',
              button: true,
              child: InkWell(
                onTap: () => ExerciseHistoryScreen.open(context, exercise),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Dimens.spacing20,
                    vertical: Dimens.spacing12,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: Dimens.spacing12,
                    children: [
                      Text(exercise.name, style: texts.bodyLarge),
                      Text(
                        (set.weightKg ?? 0) == 0
                            ? l10n.trendsBestReps(set.count!)
                            : l10n.trendsBestSet(
                                unit.format(context, set.weightKg!),
                                set.count!,
                              ),
                        style: texts.bodyLarge,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
