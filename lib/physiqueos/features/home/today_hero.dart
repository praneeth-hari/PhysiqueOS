// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The large card on Today: a workout, beside a photo. It is dark on every
/// page, as the photo is.
class TodayHero extends StatelessWidget {
  final String id;
  final String title;
  final String? detail;

  /// Counted in place of [detail].
  final List<SessionExercise>? exercises;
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
    this.isDone = false,
    required this.onTap,
    this.onStart,
    this.startLabel,
  });

  static const _ground = Color(0xFF0B0705);
  static const _photo = AssetImage('assets/physiqueos/photos/barbell.webp');

  @override
  Widget build(BuildContext context) {
    // Large text needs the whole width.
    final isWide = MediaQuery.textScalerOf(context).scale(10) <= 13;
    return Semantics(
      identifier: id,
      container: true,
      child: Material(
        color: _ground,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(32),
          side: BorderSide(
            color: PhysiqueOSColors.training.withValues(alpha: 0.22),
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: isWide ? _beside(context) : _above(context),
        ),
      ),
    );
  }

  Widget _beside(BuildContext context) => LayoutBuilder(
    builder: (context, space) => Stack(
      children: [
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: space.maxWidth * 0.62,
          child: _fading(
            const Alignment(0.05, 0),
            Alignment.centerRight,
            const Alignment(-0.6, -1),
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 256),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              space.maxWidth * 0.53,
              Dimens.spacing20,
              Dimens.spacing20,
              Dimens.spacing20,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              heightFactor: 1,
              child: _words(context),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _above(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(
        height: 220,
        child: _fading(
          const Alignment(0, 0.3),
          Alignment.bottomCenter,
          const Alignment(0, -0.6),
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(Dimens.spacing20),
        child: _words(context),
      ),
    ],
  );

  /// The photo, gone into the ground of the card by [end].
  Widget _fading(Alignment begin, Alignment end, Alignment alignment) =>
      ExcludeSemantics(
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: begin,
              end: end,
              colors: [_ground.withValues(alpha: 0), _ground],
            ),
          ),
          child: Image(image: _photo, fit: BoxFit.cover, alignment: alignment),
        ),
      );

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
