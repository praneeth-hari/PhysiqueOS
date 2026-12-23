// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:opennutritracker/physiqueos/features/trends/domain/training_history.dart';
import 'package:opennutritracker/physiqueos/features/trends/presentation/training_days_card.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The weeks in a row and the number of workouts, side by side.
class TrainingTiles extends StatelessWidget {
  final TrainingHistory history;

  const TrainingTiles(this.history, {super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final tiles = [
      _Tile(
        id: 'trends-weeks',
        icon: Icons.local_fire_department_outlined,
        label: l10n.trendsWeeks,
        value: history.weeksInARow,
        detail: l10n.trendsLongest(history.longestWeeksInARow),
      ),
      _Tile(
        id: 'trends-workouts',
        icon: Icons.fitness_center_rounded,
        label: l10n.trendsWorkouts,
        value: history.workouts,
        detail: l10n.trendsSince(describeSince(context, history)),
      ),
    ];
    // Side by side there is no room for large text.
    return MediaQuery.textScalerOf(context).scale(10) <= 14
        ? IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Dimens.spacing12,
              children: [for (final tile in tiles) Expanded(child: tile)],
            ),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Dimens.spacing12,
            children: tiles,
          );
  }
}

class _Tile extends StatelessWidget {
  final String id;
  final IconData icon;
  final String label;
  final int value;
  final String detail;

  const _Tile({
    required this.id,
    required this.icon,
    required this.label,
    required this.value,
    required this.detail,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final texts = theme.textTheme;
    final color = theme.brightness == Brightness.dark
        ? PhysiqueOSColors.progress
        : const Color(0xFFB3243F);
    return Semantics(
      identifier: id,
      container: true,
      child: MergeSemantics(
        child: AppCard(
          padding: const EdgeInsets.all(Dimens.spacing16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                spacing: 6,
                children: [
                  Icon(icon, size: 18, color: color),
                  Expanded(
                    child: Text(
                      label,
                      style: texts.labelMedium?.copyWith(color: color),
                    ),
                  ),
                ],
              ),
              Text('$value', style: texts.displaySmall?.copyWith(color: color)),
              Text(
                detail,
                style: texts.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
