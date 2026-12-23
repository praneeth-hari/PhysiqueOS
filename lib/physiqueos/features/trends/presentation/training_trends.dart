// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/hive_db_provider.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/trends/presentation/bloc/trends_bloc.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/core/presentation/segments.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:opennutritracker/physiqueos/features/trends/domain/training_history.dart';
import 'package:opennutritracker/physiqueos/features/trends/presentation/best_sets_card.dart';
import 'package:opennutritracker/physiqueos/features/trends/presentation/training_days_card.dart';
import 'package:opennutritracker/physiqueos/features/trends/presentation/training_tiles.dart';
import 'package:opennutritracker/physiqueos/features/trends/presentation/weight_goal_card.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/training_week_loader.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_week.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Whether Trends has the training part (seam S17). Not in upstream's tests.
bool get isPhysiqueOSTrends =>
    locator.isRegistered<PhysiqueStore>() &&
    locator.isRegistered<WorkoutRepository>();

/// Whether Trends draws [state] (seam S17). It shows what it has while it reads
/// again: a spinner would throw the page back to its top.
bool keepsTrendsWhileLoading(TrendsState previous, TrendsState state) =>
    !isPhysiqueOSTrends || state is! TrendsLoading;

/// Water is blue everywhere in PhysiqueOS (seam S17).
Color trendsWaterColor(AppPalette palette) => !isPhysiqueOSTrends
    ? palette.proteinColor
    : palette.brightness == Brightness.dark
    ? PhysiqueOSColors.water
    : const Color(0xFF0F5CAB);

/// What Trends shows above upstream's cards (seam S17).
List<Widget> physiqueOSTrends(BuildContext context, TrendsLoaded state) =>
    !isPhysiqueOSTrends
    ? const []
    : [
        _TrainingTrends(state),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Dimens.spacing4,
            Dimens.spacing24,
            Dimens.spacing4,
            Dimens.spacing12,
          ),
          child: Semantics(
            header: true,
            child: Text(
              physiqueStringsOf(context).trendsFood,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ),
      ];

/// Upstream's choice of days, as on an iPhone (seam S17).
Widget physiqueOSRange(
  BuildContext context, {
  required int rangeDays,
  required Widget upstream,
}) => !isPhysiqueOSTrends
    ? upstream
    : Semantics(
        identifier: 'trends-range-selector',
        child: PhysiqueSegments(
          selected: rangeDays,
          onSelect: (days) =>
              locator<TrendsBloc>().add(LoadTrendsEvent(rangeDays: days)),
          segments: [
            for (final (days, label) in [
              (7, '7d'),
              (30, '30d'),
              (90, '90d'),
              (0, S.of(context).allItemsLabel),
            ])
              (value: days, id: 'trends-food-$days', label: label),
          ],
        ),
      );

typedef _Training = ({List<DoneWorkout> done, DateTime today, LiftUnit unit});

class _TrainingTrends extends StatefulWidget {
  final TrendsLoaded state;

  const _TrainingTrends(this.state);

  @override
  State<_TrainingTrends> createState() => _TrainingTrendsState();
}

class _TrainingTrendsState extends State<_TrainingTrends>
    with AutomaticKeepAliveClientMixin {
  final _changes = Listenable.merge([
    locator<HiveDBProvider>(),
    locator<PhysiqueStore>().replaced,
  ]);
  int _weeks = 17;

  // Built anew on scrolling back, it would grow and make the page jump.
  @override
  bool get wantKeepAlive => true;

  Future<_Training> _load() async => (
    done: await loadDoneWorkouts(),
    today: await loadToday(),
    unit: LiftUnit.of(await locator<GetConfigUsecase>().getConfig()),
  );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = physiqueStringsOf(context);
    return LoadOrRetry<_Training>(
      refreshOn: _changes,
      load: _load,
      builder: (context, training, _) {
        final history = TrainingHistory.of(
          done: training.done,
          today: training.today,
          weeks: _weeks,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Dimens.spacing12,
          children: [
            PhysiqueSegments(
              selected: _weeks,
              onSelect: (weeks) => setState(() => _weeks = weeks),
              segments: [
                (value: 5, id: 'trends-month', label: l10n.trendsMonth),
                (
                  value: 17,
                  id: 'trends-four-months',
                  label: l10n.trendsFourMonths,
                ),
                (value: 53, id: 'trends-year', label: l10n.trendsYear),
              ],
            ),
            TrainingDaysCard(history),
            TrainingTiles(history),
            WeightGoalCard(
              weightsKg: [
                for (final entry in widget.state.weight) entry.weightKg,
              ],
              goalKg: widget.state.targetWeightKg,
              unit: widget.state.bodyWeightUnit,
            ),
            if (history.bestSets.isNotEmpty)
              BestSetsCard(sets: history.bestSets, unit: training.unit),
          ],
        );
      },
    );
  }
}
