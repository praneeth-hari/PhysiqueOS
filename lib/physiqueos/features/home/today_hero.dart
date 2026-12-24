// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/body_figure.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/muscle_map.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/live_workout.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The large card on Today: a workout, beside a body with its muscles lit. It
/// is dark on every page, as the body is.
class TodayHero extends StatelessWidget {
  final String id;
  final String title;
  final String? detail;

  /// Counted in place of [detail].
  final List<SessionExercise>? exercises;

  /// The sets of each muscle the workout trains, to light them up.
  final Map<Muscle, int> muscles;
  final bool isDone;
  final VoidCallback onTap;

  /// What the button does. There is none without it.
  final VoidCallback? onStart;
  final String? startLabel;

  const TodayHero({
    super.key,
    required this.id,
    required this.title,
    this.detail,
    this.exercises,
    this.muscles = const {},
    this.isDone = false,
    required this.onTap,
    this.onStart,
    this.startLabel,
  });

  static const _bodyHeight = 270.0;

  @override
  Widget build(BuildContext context) {
    // Large text needs the whole width.
    final isWide = MediaQuery.textScalerOf(context).scale(10) <= 13;
    return Semantics(
      identifier: id,
      container: true,
      child: Material(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(32),
          side: BorderSide(
            color: PhysiqueOSColors.training.withValues(alpha: 0.22),
          ),
        ),
        child: Ink(
          decoration: trainingGlow,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(Dimens.spacing16),
              child: isWide
                  ? Row(
                      spacing: Dimens.spacing16,
                      children: [
                        _body(),
                        Expanded(child: _words(context)),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: Dimens.spacing16,
                      children: [
                        Center(child: _body()),
                        _words(context),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  /// From the side that shows more of the workout.
  Widget _body() {
    int setsOn(BodyFigure figure) => [
      for (final MapEntry(:key, :value) in muscles.entries)
        if (figure.muscles.containsKey(key)) value,
    ].sum;
    final figure = setsOn(BodyFigure.back) > setsOn(BodyFigure.front)
        ? BodyFigure.back
        : BodyFigure.front;
    return ExcludeSemantics(
      child: SizedBox(
        height: _bodyHeight,
        width: _bodyHeight * BodyFigure.size.aspectRatio,
        child: BodyView(figure, {
          for (final muscle in muscles.keys) muscle: PhysiqueOSColors.training,
        }, glows: true),
      ),
    );
  }

  Widget _words(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final texts = Theme.of(
      context,
    ).textTheme.apply(bodyColor: Colors.white, displayColor: Colors.white);
    final quiet = texts.bodyMedium?.copyWith(color: const Color(0xFFCFC9C4));
    final exercises = this.exercises;
    Widget count(int count, String label) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$count', style: texts.displaySmall?.copyWith(height: 1.1)),
        Text(label, style: quiet),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: Dimens.spacing12,
      children: [
        Text(
          title,
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
          style: texts.titleLarge?.copyWith(fontSize: 19, height: 1.2),
        ),
        if (exercises != null)
          MergeSemantics(
            child: Wrap(
              spacing: Dimens.spacing20,
              children: [
                if (exercises
                        .map((e) => e.sets.where((s) => !s.isWarmUp).length)
                        .sum
                    case final sets)
                  count(sets, l10n.todaySetsLabel(sets)),
                count(
                  exercises.length,
                  l10n.todayExercisesLabel(exercises.length),
                ),
              ],
            ),
          )
        else if (detail case final detail?)
          Text(detail, style: quiet),
        if (isDone)
          const Align(
            alignment: AlignmentDirectional.centerStart,
            child: CircleAvatar(
              radius: 22,
              backgroundColor: PhysiqueOSColors.training,
              foregroundColor: Color(0xFF1B0C02),
              child: Icon(Icons.check_rounded),
            ),
          )
        else if (onStart != null)
          Semantics(
            identifier: 'home-workout-start',
            container: true,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: PhysiqueOSColors.training,
                foregroundColor: const Color(0xFF1B0C02),
                minimumSize: const Size(0, 48),
              ),
              onPressed: onStart,
              child: Text(startLabel ?? ''),
            ),
          ),
      ],
    );
  }
}
