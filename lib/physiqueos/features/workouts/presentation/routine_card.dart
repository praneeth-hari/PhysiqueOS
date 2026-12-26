// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/warm_up.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The main muscles of [exercises], in their order.
List<Muscle> mainMuscles(
  List<SessionExercise> exercises,
  TrainedMuscles? Function(Exercise) musclesOf,
) =>
    {for (final done in exercises) ...?musclesOf(done.exercise)?.main}.toList();

/// The warm-up or the stretches of a workout, to tick off. The ticks last until
/// the app is closed.
class RoutineCard extends StatefulWidget {
  final String sessionId;
  final bool isWarmUp;
  final List<RoutineMove> moves;

  const RoutineCard({
    super.key,
    required this.sessionId,
    required this.isWarmUp,
    required this.moves,
  });

  @override
  State<RoutineCard> createState() => _RoutineCardState();
}

class _RoutineCardState extends State<RoutineCard> {
  static final _ticked = <String, Set<RoutineMove>>{};

  Set<RoutineMove> get _done =>
      _ticked.putIfAbsent('${widget.sessionId}/${widget.isWarmUp}', () => {});

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final id = widget.isWarmUp ? 'warm-up' : 'relax';
    final done = widget.moves.where(_done.contains).length;
    return AppCard(
      // For the ripples of the rows, above the card's colour.
      child: Material(
        type: MaterialType.transparency,
        child: Semantics(
          identifier: id,
          child: ExpansionTile(
            shape: const Border(),
            collapsedShape: const Border(),
            leading: Icon(
              widget.isWarmUp
                  ? Icons.local_fire_department_rounded
                  : Icons.self_improvement_rounded,
            ),
            title: Text(
              widget.isWarmUp ? l10n.routineWarmUp : l10n.routineRelax,
            ),
            subtitle: Text(l10n.routineDone(done, widget.moves.length)),
            children: [
              for (final move in widget.moves)
                Semantics(
                  identifier: '$id-${move.name}',
                  child: CheckboxListTile(
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(l10n.routineMove(move.name)),
                    value: _done.contains(move),
                    onChanged: (on) => setState(
                      () => on == true ? _done.add(move) : _done.remove(move),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
