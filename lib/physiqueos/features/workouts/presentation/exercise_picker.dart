// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/id_generator.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_look.dart';
import 'package:opennutritracker/physiqueos/core/presentation/dialogs.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/exercise_library.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/workout_repository.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_history_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_picture.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Lets the user pick an exercise, or make one. Closes with it.
class ExercisePicker extends StatefulWidget {
  /// To look exercises up: a tap shows one instead of picking it.
  final bool browse;

  const ExercisePicker({super.key, this.browse = false});

  static Future<void> openToBrowse(BuildContext context) =>
      Navigator.of(context).push(
        TrainingRoute<void>(builder: (_) => const ExercisePicker(browse: true)),
      );

  static Future<Exercise?> open(BuildContext context) => Navigator.of(
    context,
  ).push(TrainingRoute<Exercise>(builder: (_) => const ExercisePicker()));

  @override
  State<ExercisePicker> createState() => _ExercisePickerState();
}

class _ExercisePickerState extends State<ExercisePicker> {
  String _query = '';
  MuscleGroup? _muscle;

  List<Exercise> _found(ExerciseLibrary library, List<Exercise> exercises) => [
    for (final exercise in exercises)
      if ((_muscle == null || exercise.muscle == _muscle) &&
          library.matches(exercise, _query))
        exercise,
  ];

  static final _builtIn = {
    for (final exercise in builtInExercises) exercise.id,
  };

  Future<void> _create() async {
    final created = await showDialog<Exercise>(
      context: context,
      builder: (_) => _OwnExerciseDialog(name: _query.trim()),
    );
    if (created != null && mounted) Navigator.pop(context, created);
  }

  Future<void> _edit(Exercise exercise, Future<void> Function() reload) async {
    await showDialog<Exercise>(
      context: context,
      builder: (_) =>
          _OwnExerciseDialog(name: exercise.name, exercise: exercise),
    );
    if (mounted) await reload();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.browse ? l10n.gymExercises : l10n.gymPickExercise),
      ),
      body: SafeArea(
        child: LoadOrRetry(
          load: () async => (
            own: await locator<WorkoutRepository>().getExercises(),
            library: await ExerciseLibraryLoader.library,
          ),
          builder: (context, exercises, reload) {
            final library = exercises.library;
            final found = _found(library, exercises.own);
            final more = _found(library, library.exercises);
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Dimens.spacing16,
                  ),
                  child: Semantics(
                    identifier: 'exercise-search',
                    child: TextField(
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search_rounded),
                        labelText: S.of(context).searchLabel,
                      ),
                      onChanged: (text) => setState(() => _query = text),
                    ),
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.all(Dimens.spacing8),
                  child: Row(
                    spacing: Dimens.spacing8,
                    children: [
                      for (final muscle in MuscleGroup.values)
                        Semantics(
                          identifier: 'exercise-muscle-${muscle.name}',
                          child: FilterChip(
                            label: Text(muscle.label(l10n)),
                            selected: _muscle == muscle,
                            onSelected: (on) =>
                                setState(() => _muscle = on ? muscle : null),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      _list(
                        l10n,
                        library,
                        found,
                        onEdit: (exercise) => _edit(exercise, reload),
                      ),
                      SliverList.list(
                        children: [
                          if (!widget.browse)
                            Semantics(
                              identifier: 'exercise-new',
                              child: ListTile(
                                leading: const Icon(Icons.add_rounded),
                                title: Text(l10n.gymOwnExercise),
                                onTap: _create,
                              ),
                            ),
                          if (more.isNotEmpty)
                            ListTile(
                              title: Text(
                                l10n.gymExerciseMore,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                        ],
                      ),
                      _list(l10n, library, more),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _list(
    PhysiqueStrings l10n,
    ExerciseLibrary library,
    List<Exercise> exercises, {
    void Function(Exercise exercise)? onEdit,
  }) => SliverList.builder(
    itemCount: exercises.length,
    itemBuilder: (context, index) {
      final exercise = exercises[index];
      void show() => ExerciseHistoryScreen.open(context, exercise);
      return Semantics(
        identifier: 'exercise-${exercise.id}',
        child: ListTile(
          leading: ExerciseThumbnail(
            exercise,
            otherwise: const SizedBox.square(
              dimension: 48,
              child: Icon(Icons.fitness_center_rounded),
            ),
          ),
          title: Text(exercise.name),
          subtitle: Text(
            [
              exercise.muscle.label(l10n),
              ?library.guideOf(exercise)?.equipment,
            ].join(' · '),
          ),
          trailing: onEdit != null && !_builtIn.contains(exercise.id)
              ? Semantics(
                  identifier: 'exercise-edit-${exercise.id}',
                  child: IconButton(
                    tooltip: l10n.gymExerciseEdit,
                    icon: const Icon(Icons.edit_rounded),
                    onPressed: () => onEdit(exercise),
                  ),
                )
              : widget.browse || library.guideOf(exercise) == null
              ? null
              : Semantics(
                  identifier: 'exercise-show-${exercise.id}',
                  child: IconButton(
                    tooltip: l10n.gymExerciseShow(exercise.name),
                    icon: const Icon(Icons.info_outline_rounded),
                    onPressed: show,
                  ),
                ),
          onTap: widget.browse ? show : () => Navigator.pop(context, exercise),
        ),
      );
    },
  );
}

/// Makes an exercise of the user's own, or changes or deletes [exercise].
class _OwnExerciseDialog extends StatefulWidget {
  final String name;
  final Exercise? exercise;

  const _OwnExerciseDialog({required this.name, this.exercise});

  @override
  State<_OwnExerciseDialog> createState() => _OwnExerciseDialogState();
}

class _OwnExerciseDialogState extends State<_OwnExerciseDialog> {
  final _stamp = ProfileStamp.now();
  late final _name = TextEditingController(text: widget.name);
  late MuscleGroup _muscle = widget.exercise?.muscle ?? MuscleGroup.chest;
  late ExerciseKind _kind = widget.exercise?.kind ?? ExerciseKind.weighted;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final workouts = locator<WorkoutRepository>();
    final exercise = Exercise(
      widget.exercise?.id ?? IdGenerator.getUniqueID(),
      _name.text.trim(),
      _muscle,
      _kind,
    );
    final saved = await saveOrTell(
      context,
      () => widget.exercise == null
          ? workouts.saveExercise(exercise, startedOn: _stamp)
          : workouts.changeExercise(exercise, startedOn: _stamp),
    );
    if (saved && mounted) Navigator.pop(context, exercise);
  }

  Future<void> _delete(Exercise exercise) async {
    final sure = await confirmDelete(
      context,
      physiqueStringsOf(context).gymExerciseDeleteAsk(exercise.name),
    );
    if (!sure || !mounted) return;
    final deleted = await saveOrTell(
      context,
      () => locator<WorkoutRepository>().deleteExercise(
        exercise.id,
        startedOn: _stamp,
      ),
    );
    if (deleted && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final exercise = widget.exercise;
    return AlertDialog(
      title: Text(
        exercise == null ? l10n.gymOwnExercise : l10n.gymExerciseEdit,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              identifier: 'exercise-new-name',
              child: TextField(
                controller: _name,
                maxLength: 60,
                decoration: InputDecoration(labelText: l10n.gymExerciseName),
                onChanged: (_) => setState(() {}),
              ),
            ),
            DropdownButtonFormField<MuscleGroup>(
              initialValue: _muscle,
              isExpanded: true,
              decoration: InputDecoration(labelText: l10n.gymMuscle),
              items: [
                for (final muscle in MuscleGroup.values)
                  DropdownMenuItem(
                    value: muscle,
                    child: Text(muscle.label(l10n)),
                  ),
              ],
              onChanged: (muscle) => _muscle = muscle!,
            ),
            DropdownButtonFormField<ExerciseKind>(
              initialValue: _kind,
              isExpanded: true,
              decoration: InputDecoration(labelText: l10n.gymKind),
              items: [
                for (final kind in ExerciseKind.values)
                  DropdownMenuItem(value: kind, child: Text(kind.label(l10n))),
              ],
              // The sets already recorded mean what they were entered as.
              onChanged: exercise == null ? (kind) => _kind = kind! : null,
            ),
            if (exercise != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Semantics(
                  identifier: 'exercise-delete',
                  child: TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.error,
                    ),
                    onPressed: () => _delete(exercise),
                    child: Text(S.of(context).dialogDeleteLabel),
                  ),
                ),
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
          identifier: 'exercise-new-save',
          child: TextButton(
            onPressed: _name.text.trim().isEmpty ? null : _save,
            child: Text(S.of(context).buttonSaveLabel),
          ),
        ),
      ],
    );
  }
}
