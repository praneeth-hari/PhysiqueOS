// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/core/refresh_logged_days.dart';
import 'package:opennutritracker/physiqueos/core/sound/app_sounds.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout_activity_linker.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// What the effort starts at.
const defaultEffort = 7;

/// The minutes a workout can have, or null.
int? parseWorkoutMinutes(String text) => switch (int.tryParse(text)) {
  final minutes? when minutes > 0 && minutes <= 600 => minutes,
  _ => null,
};

/// How hard a workout was, from 1 to 10.
class EffortSlider extends StatelessWidget {
  final String id;
  final int effort;
  final ValueChanged<int> onChanged;

  const EffortSlider({
    super.key,
    required this.id,
    required this.effort,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(physiqueStringsOf(context).gymEffort(effort)),
      Semantics(
        identifier: id,
        child: Slider(
          value: effort.toDouble(),
          min: 1,
          max: 10,
          divisions: 9,
          label: '$effort',
          onChanged: (value) => onChanged(value.round()),
        ),
      ),
    ],
  );
}

/// Asks how long and how hard the workout was, and finishes it.
class FinishWorkoutSheet extends StatefulWidget {
  final WorkoutSession session;
  final ProfileStamp startedOn;

  const FinishWorkoutSheet({
    super.key,
    required this.session,
    required this.startedOn,
  });

  /// Whether the workout was finished.
  static Future<bool> show(
    BuildContext context,
    WorkoutSession session, {
    required ProfileStamp startedOn,
  }) async =>
      await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        useSafeArea: true,
        builder: (_) =>
            FinishWorkoutSheet(session: session, startedOn: startedOn),
      ) ??
      false;

  @override
  State<FinishWorkoutSheet> createState() => _FinishWorkoutSheetState();
}

class _FinishWorkoutSheetState extends State<FinishWorkoutSheet> {
  // Three hours is more likely a workout nobody finished than a long one.
  late final _minutes = TextEditingController(
    text:
        '${DateTime.now().difference(widget.session.start).inMinutes.clamp(1, 180)}',
  );
  int _effort = defaultEffort;
  bool _count = true;
  bool _saving = false;

  @override
  void dispose() {
    _minutes.dispose();
    super.dispose();
  }

  /// Energy per minute, for the two activities a workout can count as; none
  /// when the user does not track activities.
  Future<({bool tracks, double moderate, double vigorous})> _load() async {
    final linker = locator<WorkoutActivityLinker>();
    return (
      tracks:
          (await locator<GetConfigUsecase>().getConfig()).showActivityTracking,
      moderate: await linker.estimateKcal(1, 5),
      vigorous: await linker.estimateKcal(1, 10),
    );
  }

  Future<void> _finish(int minutes, bool count) async {
    setState(() => _saving = true);
    final id = widget.session.id;
    final saved = await saveOrTell(
      context,
      () => locator<WorkoutRepository>().saveSession(
        widget.session.copyWith(
          end: widget.session.start.add(Duration(minutes: minutes)),
          effort: _effort,
          link: count ? ActivityLink.pending : ActivityLink.none,
        ),
        startedOn: widget.startedOn,
      ),
    );
    if (!saved) {
      if (mounted) setState(() => _saving = false);
      return;
    }
    AppSounds.instance?.play(AppSound.workoutDone);
    if (count) {
      try {
        await locator<WorkoutActivityLinker>().link(
          id,
          startedOn: widget.startedOn,
        );
      } on Object catch (e, stack) {
        // Stays pending: the next start or resume tries again.
        Logger(
          'FinishWorkoutSheet',
        ).warning('Could not count a workout', e, stack);
      }
      refreshLoggedDays();
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        Dimens.spacing16,
        0,
        Dimens.spacing16,
        Dimens.spacing16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: LoadOrRetry(
        load: _load,
        builder: (context, energy, _) {
          final minutes = parseWorkoutMinutes(_minutes.text);
          final perMinute = _effort >= 8 ? energy.vigorous : energy.moderate;
          final count = _count && energy.tracks;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                identifier: 'workout-finish-minutes',
                child: TextField(
                  controller: _minutes,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  decoration: InputDecoration(labelText: l10n.gymDuration),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(height: Dimens.spacing16),
              EffortSlider(
                id: 'workout-finish-effort',
                effort: _effort,
                onChanged: (effort) => setState(() => _effort = effort),
              ),
              if (energy.tracks)
                Semantics(
                  identifier: 'workout-finish-count',
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.gymCount),
                    subtitle: Text(
                      l10n.gymCountHelp(
                        EnergyDisplay.formatWithUnit(
                          context,
                          perMinute * (minutes ?? 0),
                        ),
                      ),
                    ),
                    value: _count,
                    onChanged: (value) => setState(() => _count = value),
                  ),
                ),
              const SizedBox(height: Dimens.spacing8),
              Semantics(
                identifier: 'workout-finish-save',
                child: FilledButton(
                  onPressed: _saving || minutes == null
                      ? null
                      : () => _finish(minutes, count),
                  child: Text(l10n.gymFinish),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
