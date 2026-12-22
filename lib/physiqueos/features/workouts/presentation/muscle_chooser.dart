// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Asks which muscles an exercise of the user's own trains.
class MuscleChooser extends StatefulWidget {
  final Exercise exercise;
  final TrainedMuscles? chosen;

  const MuscleChooser._(this.exercise, this.chosen);

  /// Returns whether an answer was saved.
  static Future<bool> show(
    BuildContext context,
    Exercise exercise,
    TrainedMuscles? chosen,
  ) async =>
      await showDialog<bool>(
        context: context,
        builder: (_) => MuscleChooser._(exercise, chosen),
      ) ??
      false;

  @override
  State<MuscleChooser> createState() => _MuscleChooserState();
}

class _MuscleChooserState extends State<MuscleChooser> {
  final _stamp = ProfileStamp.now();
  late final Set<Muscle> _main = {...?widget.chosen?.main};

  Future<void> _save() async {
    final saved = await saveOrTell(
      context,
      () => locator<WorkoutRepository>().saveMuscles(
        widget.exercise.id,
        TrainedMuscles(_main),
        startedOn: _stamp,
      ),
    );
    if (saved && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    // Those of the exercise's own group come first.
    final group = widget.exercise.muscle;
    final muscles = [
      ...Muscle.values.where((muscle) => muscle.group == group),
      ...Muscle.values.where((muscle) => muscle.group != group),
    ];
    return AlertDialog(
      title: Text(l10n.musclesChoose),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Dimens.spacing12,
          children: [
            Text(l10n.musclesChooseHelp(widget.exercise.name)),
            Wrap(
              spacing: Dimens.spacing8,
              children: [
                for (final muscle in muscles)
                  Semantics(
                    identifier: 'choose-muscle-${muscle.id}',
                    child: FilterChip(
                      label: Text(muscle.label(l10n)),
                      selected: _main.contains(muscle),
                      onSelected: (on) => setState(
                        () => on ? _main.add(muscle) : _main.remove(muscle),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(S.of(context).dialogCancelLabel),
        ),
        Semantics(
          identifier: 'choose-muscle-save',
          child: TextButton(
            onPressed: _main.isEmpty ? null : _save,
            child: Text(S.of(context).buttonSaveLabel),
          ),
        ),
      ],
    );
  }
}
