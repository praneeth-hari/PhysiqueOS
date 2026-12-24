// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/live_workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Counts up how long a rest takes, and shows how long the last one took.
class RestClock extends StatefulWidget {
  const RestClock({super.key});

  @override
  State<RestClock> createState() => _RestClockState();
}

class _RestClockState extends State<RestClock> {
  DateTime? _since;
  int? _last;

  void _toggle() => setState(() {
    final since = _since;
    if (since == null) {
      _since = DateTime.now();
    } else {
      _last = DateTime.now().difference(since).inSeconds;
      _since = null;
    }
  });

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final theme = Theme.of(context);
    final since = _since;
    final isResting = since != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Dimens.spacing16,
        Dimens.spacing8,
        Dimens.spacing16,
        Dimens.spacing8,
      ),
      child: Material(
        color: theme.colorScheme.surfaceContainerHighest,
        shape: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Dimens.spacing16,
            Dimens.spacing4,
            Dimens.spacing8,
            Dimens.spacing4,
          ),
          child: Row(
            spacing: Dimens.spacing12,
            children: [
              const Icon(
                Icons.timer_outlined,
                color: PhysiqueOSColors.training,
              ),
              Expanded(
                child: isResting
                    ? DefaultTextStyle(
                        style: theme.textTheme.titleLarge!,
                        child: RunningClock(since: since),
                      )
                    : Text(switch (_last) {
                        final last? => l10n.restLast(minutesAndSeconds(last)),
                        null => l10n.liveRestStart,
                      }, style: theme.textTheme.titleMedium),
              ),
              Semantics(
                identifier: 'rest-clock',
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: PhysiqueOSColors.training,
                    foregroundColor: const Color(0xFF1B0C02),
                  ),
                  onPressed: _toggle,
                  child: Text(isResting ? l10n.restStop : l10n.restStart),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
