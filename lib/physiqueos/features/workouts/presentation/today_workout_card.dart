// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/training_week_loader.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_week.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/week_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/week_widgets.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// On Today: a missed workout, else the one planned for today. Takes no space
/// without either.
class TodayWorkoutCard extends StatefulWidget {
  const TodayWorkoutCard({super.key});

  @override
  State<TodayWorkoutCard> createState() => _TodayWorkoutCardState();
}

class _TodayWorkoutCardState extends State<TodayWorkoutCard>
    with AutomaticKeepAliveClientMixin {
  static final _log = Logger('TodayWorkoutCard');

  TrainingWeek? _week;
  int _reads = 0;

  // Built anew on scrolling back, it would grow and make the page jump.
  @override
  bool get wantKeepAlive => true;

  // The week changes on screens above Home, so it is read again when Home is
  // on top again.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.isCurrentOf(context) ?? true) _read();
  }

  // Home rebuilds after each of its reloads.
  @override
  void didUpdateWidget(TodayWorkoutCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _read();
  }

  Future<void> _read() async {
    final read = ++_reads;
    TrainingWeek? week;
    try {
      week = await loadTrainingWeek();
    } on Object catch (e, stack) {
      _log.warning('Could not read the training week', e, stack);
    }
    if (mounted && read == _reads) setState(() => _week = week);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final week = _week;
    final missed = week?.missed ?? const [];
    final due = week?.dueToday;
    if (missed.isEmpty && due == null) return const SizedBox.shrink();
    final l10n = physiqueStringsOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimens.spacing16,
        vertical: Dimens.spacing8,
      ),
      child: AppCard(
        child: Semantics(
          identifier: 'home-week',
          child: ListTile(
            leading: const Icon(Icons.calendar_month_rounded),
            title: Text(
              missed.isEmpty
                  ? due!.routine.name
                  : describeMissed(context, missed),
            ),
            subtitle: Text(missed.isEmpty ? l10n.weekToday : l10n.weekSee),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => WeekScreen.open(context),
          ),
        ),
      ),
    );
  }
}
