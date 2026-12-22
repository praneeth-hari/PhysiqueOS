// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Home's way back to a running workout (seam S3). Takes no space while there
/// is none.
class RunningWorkoutCard extends StatefulWidget {
  const RunningWorkoutCard({super.key});

  @override
  State<RunningWorkoutCard> createState() => _RunningWorkoutCardState();
}

class _RunningWorkoutCardState extends State<RunningWorkoutCard>
    with AutomaticKeepAliveClientMixin {
  static final _log = Logger('RunningWorkoutCard');

  WorkoutSession? _running;
  int _reads = 0;

  // Built anew on scrolling back, it would grow and make the page jump.
  @override
  bool get wantKeepAlive => true;

  // A workout starts and ends on screens above Home, so it is read again when
  // Home is on top again.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.isCurrentOf(context) ?? true) _read();
  }

  // Home rebuilds after each of its reloads.
  @override
  void didUpdateWidget(RunningWorkoutCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _read();
  }

  Future<void> _read() async {
    final read = ++_reads;
    WorkoutSession? running;
    try {
      running = (await locator<WorkoutRepository>().getSessions())
          .firstWhereOrNull((session) => !session.isFinished);
    } on Object catch (e, stack) {
      _log.warning('Could not look for a running workout', e, stack);
    }
    if (mounted && read == _reads) setState(() => _running = running);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final running = _running;
    if (running == null) return const SizedBox.shrink();
    final l10n = physiqueStringsOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimens.spacing16,
        vertical: Dimens.spacing8,
      ),
      child: AppCard(
        child: Semantics(
          identifier: 'home-workout-resume',
          child: ListTile(
            leading: const Icon(Icons.fitness_center_rounded),
            title: Text(running.name),
            subtitle: Text(
              l10n.gymRunning(
                TimeOfDay.fromDateTime(running.start).format(context),
              ),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => WorkoutScreen.open(context, running),
          ),
        ),
      ),
    );
  }
}
