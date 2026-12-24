// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/id_generator.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/dialogs.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercises_editor.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/rest_clock.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Makes a routine, or changes [routine].
class RoutineScreen extends StatefulWidget {
  final Routine? routine;

  const RoutineScreen({super.key, this.routine});

  static Future<void> open(BuildContext context, Routine? routine) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => RoutineScreen(routine: routine),
        ),
      );

  @override
  State<RoutineScreen> createState() => _RoutineScreenState();
}

class _RoutineScreenState extends State<RoutineScreen> {
  final _stamp = ProfileStamp.now();
  late final _name = TextEditingController(text: widget.routine?.name)
    ..addListener(() => setState(() {}));
  late List<SessionExercise> _exercises = widget.routine?.exercises ?? const [];
  bool _changed = false;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _hasChanges =>
      _changed || _name.text.trim() != (widget.routine?.name ?? '');

  bool get _canSave =>
      !_busy && _name.text.trim().isNotEmpty && _exercises.isNotEmpty;

  Future<void> _finish(Future<void> Function() write) async {
    setState(() => _busy = true);
    final done = await saveOrTell(context, write);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (done) _changed = false;
    });
    if (done) Navigator.pop(context);
  }

  Future<void> _save() => _finish(
    () => locator<WorkoutRepository>().saveRoutine(
      Routine(
        id: widget.routine?.id ?? IdGenerator.getUniqueID(),
        name: _name.text.trim(),
        exercises: _exercises,
      ),
      startedOn: _stamp,
    ),
  );

  Future<void> _delete(Routine routine) async {
    final sure = await confirmDelete(
      context,
      physiqueStringsOf(context).gymRoutineDeleteAsk(routine.name),
    );
    if (!sure || !mounted) return;
    await _finish(
      () => locator<WorkoutRepository>().deleteRoutine(
        routine.id,
        startedOn: _stamp,
      ),
    );
  }

  Future<void> _askToLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(S.of(context).discardChangesTitle),
        content: Text(S.of(context).discardChangesContent),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(S.of(context).dialogCancelLabel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(S.of(context).discardChangesConfirmLabel),
          ),
        ],
      ),
    );
    if ((leave ?? false) && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return PopScope(
      canPop: _busy || !_hasChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _askToLeave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.routine?.name ?? l10n.gymRoutineNew),
          actions: [
            if (widget.routine case final routine?)
              Semantics(
                identifier: 'routine-delete',
                child: IconButton(
                  tooltip: MaterialLocalizations.of(
                    context,
                  ).deleteButtonTooltip,
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: _busy ? null : () => _delete(routine),
                ),
              ),
            Semantics(
              identifier: 'routine-save',
              child: TextButton(
                onPressed: _canSave ? _save : null,
                child: Text(S.of(context).buttonSaveLabel),
              ),
            ),
          ],
        ),
        // For those who train from this page; a new one is only being made.
        bottomNavigationBar: widget.routine == null
            ? null
            : const SafeArea(child: RestClock()),
        body: SafeArea(
          child: LoadOrRetry(
            load: () async =>
                LiftUnit.of(await locator<GetConfigUsecase>().getConfig()),
            builder: (context, unit, _) => SingleChildScrollView(
              padding: const EdgeInsets.all(Dimens.spacing16),
              child: Column(
                children: [
                  Semantics(
                    identifier: 'routine-name',
                    child: TextField(
                      controller: _name,
                      maxLength: 60,
                      decoration: InputDecoration(
                        labelText: l10n.gymRoutineName,
                      ),
                    ),
                  ),
                  ExercisesEditor(
                    initial: _exercises,
                    unit: unit,
                    onChanged: (exercises) => setState(() {
                      _exercises = exercises;
                      _changed = true;
                    }),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
