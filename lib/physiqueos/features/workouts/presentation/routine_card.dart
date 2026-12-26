// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/safe_url_launcher.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/exercise_library.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/warm_up.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_picture.dart';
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

  /// Opens a move's videos; replaceable in tests.
  final UrlOpener open;

  /// The bundled files, to find pictures in. Null to ask the app's bundle.
  final Set<String>? assets;

  const RoutineCard({
    super.key,
    required this.sessionId,
    required this.isWarmUp,
    required this.moves,
    this.open = tryLaunchExternalUrl,
    this.assets,
  });

  @override
  State<RoutineCard> createState() => _RoutineCardState();
}

class _RoutineCardState extends State<RoutineCard> {
  static final _ticked = <String, Set<RoutineMove>>{};

  /// For the moves the exercise library has no picture of.
  static const _ownPictures = 'assets/physiqueos/moves';

  late Set<String> _assets = widget.assets ?? const {};

  @override
  void initState() {
    super.initState();
    if (widget.assets == null) _readAssets();
  }

  Future<void> _readAssets() async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    if (mounted) setState(() => _assets = manifest.listAssets().toSet());
  }

  /// The start and the end of [move], or its one picture. Empty in a build
  /// without the exercise pictures.
  List<String> _picturesOf(RoutineMove move) {
    final name = movePictures[move];
    if (name == null) return const [];
    return [
      for (final folder in const [_ownPictures, ExerciseLibrary.folder])
        for (final part in const ['start', 'peak', 'main'])
          if (_assets.contains('$folder/$name-$part.webp'))
            '$folder/$name-$part.webp',
    ];
  }

  void _watch(String name) => openUrlOrShowError(
    context,
    Uri.https('www.youtube.com', '/results', {
      'search_query': 'how to do $name',
    }).toString(),
    open: widget.open,
  );

  Future<void> _preview(String name, List<String> pictures) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(name),
      content: SizedBox(
        width: 320,
        child: ExerciseMotion(name: name, pictures: pictures),
      ),
      actions: [
        TextButton(
          onPressed: () => _watch(name),
          child: Text(physiqueStringsOf(context).routineVideo),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).closeButtonLabel),
        ),
      ],
    ),
  );

  /// A picture to tap, a video button where there is none.
  Widget _help(String name, List<String> pictures) {
    final video = IconButton(
      tooltip: physiqueStringsOf(context).routineVideo,
      icon: const Icon(Icons.smart_display_rounded),
      onPressed: () => _watch(name),
    );
    if (pictures.isEmpty) return video;
    return IconButton(
      tooltip: physiqueStringsOf(context).gymPictureOf(name),
      padding: EdgeInsets.zero,
      onPressed: () => _preview(name, pictures),
      icon: ClipRRect(
        borderRadius: BorderRadius.circular(Dimens.spacing8),
        child: Image.asset(
          pictures.last,
          width: 48,
          height: 48,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => const Icon(Icons.image_rounded),
        ),
      ),
    );
  }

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
                    // Lighter sets are the user's own first exercise.
                    secondary: move == RoutineMove.lighterSets
                        ? null
                        : Semantics(
                            identifier: '$id-help-${move.name}',
                            child: _help(
                              l10n.routineMove(move.name),
                              _picturesOf(move),
                            ),
                          ),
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
