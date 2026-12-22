// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/exercise_library.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Builds with the bundled library, at once when it has been read before.
class WithExerciseLibrary extends StatelessWidget {
  final Widget Function(BuildContext context, ExerciseLibrary library) builder;

  const WithExerciseLibrary({super.key, required this.builder});

  @override
  Widget build(BuildContext context) => FutureBuilder(
    initialData: ExerciseLibraryLoader.loaded,
    future: ExerciseLibraryLoader.library,
    builder: (context, library) =>
        builder(context, library.data ?? ExerciseLibrary.empty),
  );
}

/// A small picture of the exercise for a list, or [otherwise].
class ExerciseThumbnail extends StatelessWidget {
  static const _size = 48.0;

  final Exercise exercise;
  final Widget otherwise;

  /// Around the picture only.
  final EdgeInsetsGeometry padding;

  const ExerciseThumbnail(
    this.exercise, {
    super.key,
    this.otherwise = const SizedBox.shrink(),
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) => WithExerciseLibrary(
    builder: (context, library) {
      // The end of the movement says more than its start.
      final picture = library.picturesOf(exercise).lastOrNull;
      if (picture == null) return otherwise;
      return Padding(
        padding: padding,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Dimens.spacing8),
          child: Image.asset(
            picture,
            width: _size,
            height: _size,
            fit: BoxFit.cover,
            cacheWidth: (_size * MediaQuery.devicePixelRatioOf(context))
                .round(),
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => otherwise,
          ),
        ),
      );
    },
  );
}

/// The start and the end of the movement in turn. A tap stops it. Side by side
/// for someone who turned animations off.
class ExerciseMotion extends StatefulWidget {
  final String name;
  final List<String> pictures;

  const ExerciseMotion({super.key, required this.name, required this.pictures});

  @override
  State<ExerciseMotion> createState() => _ExerciseMotionState();
}

class _ExerciseMotionState extends State<ExerciseMotion> {
  Timer? _timer;
  int _shown = 0;

  @override
  void initState() {
    super.initState();
    _play();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _play() {
    if (widget.pictures.length < 2) return;
    _timer = Timer.periodic(
      const Duration(milliseconds: 1200),
      (_) => setState(() => _shown = (_shown + 1) % widget.pictures.length),
    );
  }

  void _toggle() => setState(() {
    if (_timer case final timer?) {
      timer.cancel();
      _timer = null;
    } else {
      _play();
    }
  });

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final moves = widget.pictures.length > 1 && !still;
    return Semantics(
      identifier: 'exercise-picture',
      image: true,
      button: moves,
      label: moves
          ? physiqueStringsOf(context).gymPictureOf(widget.name)
          : widget.name,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: moves ? _toggle : null,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Dimens.spacing16),
          child: still
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final picture in widget.pictures)
                      Flexible(child: _image(picture)),
                  ],
                )
              : Stack(
                  alignment: Alignment.center,
                  children: [
                    // All are drawn, so none has to be read when its turn comes.
                    for (final (index, picture) in widget.pictures.indexed)
                      AnimatedOpacity(
                        opacity: index == 0 || index == _shown ? 1 : 0,
                        duration: const Duration(milliseconds: 250),
                        child: _image(picture),
                      ),
                    if (moves && _timer == null)
                      const CircleAvatar(child: Icon(Icons.play_arrow_rounded)),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _image(String picture) => AspectRatio(
    aspectRatio: 1,
    child: Image.asset(
      picture,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    ),
  );
}
