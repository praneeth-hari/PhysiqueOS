// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/core/presentation/day_strip.dart';
import 'package:opennutritracker/physiqueos/core/presentation/slide_action.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_plan.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_week.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/body_figure.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/muscle_map.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/plan_week_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/week_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/week_widgets.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The week on the Gym tab, a day at a time, or the way to plan one.
class WeekCard extends StatelessWidget {
  final TrainingWeek? week;
  final TrainedMuscles? Function(Exercise) musclesOf;

  /// The day that is shown, one of the week's.
  final DateTime? day;
  final ValueChanged<DateTime> onChoose;

  /// Null while a workout is running.
  final ValueChanged<Routine>? onStart;

  const WeekCard({
    super.key,
    required this.week,
    required this.musclesOf,
    required this.day,
    required this.onChoose,
    required this.onStart,
  });

  static List<DateTime> _daysOf(TrainingWeek week) => [
    for (var i = 0; i < 7; i++) addDays(week.monday, i),
  ];

  /// The day to show when the user chose [chosen]: today without one, and when
  /// it is of last week, on a page that stayed open.
  static DateTime dayOf(TrainingWeek week, DateTime? chosen) =>
      chosen != null && _daysOf(week).contains(chosen) ? chosen : week.today;

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final week = this.week;
    if (week == null) {
      return AppCard(
        child: Semantics(
          identifier: 'week-plan',
          child: ListTile(
            leading: const Icon(Icons.calendar_month_rounded),
            title: Text(l10n.weekPlan),
            subtitle: Text(l10n.weekPlanHelp),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => PlanWeekScreen.open(context),
          ),
        ),
      );
    }
    final day = this.day ?? week.today;
    final missed = week.missed;
    final due = week.dueToday;
    final workouts = [
      for (final workout in week.workouts)
        if (workout.day == day) workout,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Dimens.spacing12,
      children: [
        _WeekStrip(
          week: week,
          days: _daysOf(week),
          selected: day,
          onSelect: onChoose,
        ),
        if (workouts.isEmpty)
          AppCard(
            child: ListTile(
              leading: const Icon(Icons.bedtime_outlined),
              title: Text(l10n.weekRest),
              subtitle: Text(weekdayName(context, day)),
            ),
          ),
        for (final workout in workouts)
          _WorkoutBody(
            key: ValueKey((workout.day, workout.routine.id)),
            workout: workout,
            detail: workout.state == WorkoutState.planned
                ? weekdayName(context, day)
                : '${weekdayName(context, day)}, '
                      '${workout.state.label(l10n).toLowerCase()}',
            musclesOf: musclesOf,
          ),
        if (missed.isNotEmpty)
          AppCard(
            padding: const EdgeInsets.all(Dimens.spacing16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Dimens.spacing8,
              children: [
                Text(describeMissed(context, missed)),
                Semantics(
                  identifier: 'week-see',
                  child: FilledButton(
                    onPressed: () => WeekScreen.open(context),
                    child: Text(l10n.weekSee),
                  ),
                ),
              ],
            ),
          ),
        if (onStart case final onStart? when due != null && day == due.day)
          SlideAction(
            id: 'week-start',
            icon: Icons.fitness_center_rounded,
            label: l10n.liveSlideStart,
            onDone: () => onStart(due.routine),
          ),
      ],
    );
  }
}

/// The seven days, with a mark under those with a workout.
class _WeekStrip extends StatelessWidget {
  final TrainingWeek week;
  final List<DateTime> days;
  final DateTime selected;
  final ValueChanged<DateTime> onSelect;

  const _WeekStrip({
    required this.week,
    required this.days,
    required this.selected,
    required this.onSelect,
  });

  WeekWorkout? _workoutOn(DateTime day) =>
      week.workouts.firstWhereOrNull((workout) => workout.day == day);

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return DayStrip(
      id: 'week-day',
      days: days,
      selected: selected,
      onSelect: onSelect,
      describe: (day) => switch (_workoutOn(day)) {
        null => l10n.weekRest,
        final workout =>
          '${workout.routine.name}, ${workout.state.label(l10n)}',
      },
      mark: (day, color, isSelected) => switch (_workoutOn(day)?.state) {
        null => null,
        WorkoutState.planned => Icon(
          Icons.circle,
          size: 6,
          color: isSelected ? color : PhysiqueOSColors.training,
        ),
        final state => Icon(state.icon, size: 14, color: color),
      },
    );
  }
}

/// A workout on the body: its muscles shine, with their sets beside them.
class _WorkoutBody extends StatefulWidget {
  final WeekWorkout workout;
  final String detail;
  final TrainedMuscles? Function(Exercise) musclesOf;

  const _WorkoutBody({
    super.key,
    required this.workout,
    required this.detail,
    required this.musclesOf,
  });

  @override
  State<_WorkoutBody> createState() => _WorkoutBodyState();
}

class _WorkoutBodyState extends State<_WorkoutBody> {
  bool? _showsBack;

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final sets = setsPerMuscle(
      widget.workout.routine.exercises,
      widget.musclesOf,
    );
    int setsOn(BodyFigure figure) => [
      for (final MapEntry(:key, :value) in sets.entries)
        if (figure.muscles.containsKey(key)) value,
    ].sum;
    final showsBack =
        _showsBack ?? setsOn(BodyFigure.back) > setsOn(BodyFigure.front);
    final figure = showsBack ? BodyFigure.back : BodyFigure.front;
    final texts = Theme.of(
      context,
    ).textTheme.apply(bodyColor: Colors.white, displayColor: Colors.white);
    return Semantics(
      identifier: 'week-open',
      container: true,
      child: Material(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(32),
          side: BorderSide(
            color: PhysiqueOSColors.training.withValues(alpha: 0.25),
          ),
        ),
        child: Ink(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, 0.35),
              radius: 0.9,
              colors: [Color(0xFF6B2C04), Color(0xFF26130A), Color(0xFF0F0A08)],
              stops: [0, 0.55, 1],
            ),
          ),
          child: InkWell(
            onTap: () => WeekScreen.open(context),
            child: Padding(
              padding: const EdgeInsets.all(Dimens.spacing16),
              child: Column(
                spacing: Dimens.spacing12,
                children: [
                  Column(
                    children: [
                      Text(
                        widget.workout.routine.name,
                        textAlign: TextAlign.center,
                        style: texts.titleLarge?.copyWith(fontSize: 19),
                      ),
                      Text(
                        widget.detail,
                        textAlign: TextAlign.center,
                        style: texts.bodyMedium?.copyWith(
                          color: const Color(0xFFCFC9C4),
                        ),
                      ),
                    ],
                  ),
                  if (sets.isNotEmpty) ...[
                    CupertinoSlidingSegmentedControl<bool>(
                      groupValue: showsBack,
                      backgroundColor: const Color(0x3DFFFFFF),
                      thumbColor: const Color(0xFF6C6460),
                      onValueChanged: (value) =>
                          setState(() => _showsBack = value),
                      children: {
                        for (final (value, label) in [
                          (false, l10n.musclesFront),
                          (true, l10n.musclesBack),
                        ])
                          value: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: Dimens.spacing16,
                              vertical: Dimens.spacing8,
                            ),
                            child: Text(label, style: texts.labelLarge),
                          ),
                      },
                    ),
                    _LabelledBody(figure: figure, sets: sets),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// How many sets each muscle gets as a main one, without the warm-up.
Map<Muscle, int> setsPerMuscle(
  List<SessionExercise> exercises,
  TrainedMuscles? Function(Exercise) musclesOf,
) {
  final sets = <Muscle, int>{};
  for (final exercise in exercises) {
    final count = exercise.sets.where((set) => !set.isWarmUp).length;
    if (count == 0) continue;
    for (final muscle
        in musclesOf(exercise.exercise)?.main ?? const <Muscle>{}) {
      sets[muscle] = (sets[muscle] ?? 0) + count;
    }
  }
  return sets;
}

/// A body whose muscles in [sets] shine, and those with the most sets labelled
/// beside it, or below it where there is no room.
class _LabelledBody extends StatelessWidget {
  final BodyFigure figure;
  final Map<Muscle, int> sets;

  const _LabelledBody({required this.figure, required this.sets});

  static const _height = 330.0;
  static const _labelHeight = 46.0;
  static const _most = 5;

  /// How wide the body is without its hands, to its height.
  static const _torso = 0.45;

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final shown = sets.entries
        .where((entry) => figure.muscles.containsKey(entry.key))
        .sortedBy<num>((entry) => -entry.value)
        .take(_most)
        .toList();
    final body = SizedBox(
      height: _height,
      width: _height * BodyFigure.size.aspectRatio,
      child: BodyView(figure, {
        for (final muscle in sets.keys) muscle: PhysiqueOSColors.training,
      }, glows: true),
    );
    Widget label(MapEntry<Muscle, int> entry) => MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xCC1A100A),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0x33FFFFFF)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                entry.key.label(l10n),
                style: Theme.of(
                  context,
                ).textTheme.labelMedium?.copyWith(color: Colors.white),
              ),
            ),
            Text(
              l10n.gymSets(entry.value),
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: const Color(0xFFCFC9C4)),
            ),
          ],
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, space) {
        final width = space.maxWidth;
        // The labels may reach over the hands.
        final beside = (width - _height * _torso) / 2 + 18;
        if (beside < 100 || MediaQuery.textScalerOf(context).scale(10) > 12) {
          return Column(
            spacing: Dimens.spacing12,
            children: [
              ExcludeSemantics(child: body),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: Dimens.spacing8,
                runSpacing: Dimens.spacing8,
                children: [for (final entry in shown) label(entry)],
              ),
            ],
          );
        }
        // From top to bottom, one left and one right.
        final byHeight = shown.sortedBy<num>((e) => _spot(e.key, true).dy);
        final places = <(MapEntry<Muscle, int>, bool, double, Offset)>[];
        for (final isLeft in [true, false]) {
          final side = [
            for (final (index, entry) in byHeight.indexed)
              if (index.isEven == isLeft) entry,
          ];
          var free = 0.0;
          for (final (index, entry) in side.indexed) {
            final spot = _spot(entry.key, isLeft);
            final below = side.length - 1 - index;
            final top = (spot.dy - _labelHeight / 2)
                .clamp(free, _height - (below + 1) * (_labelHeight + 6))
                .toDouble();
            free = top + _labelHeight + 6;
            places.add((
              entry,
              isLeft,
              top,
              spot + Offset((width - body.width!) / 2, 0),
            ));
          }
        }
        return SizedBox(
          height: _height,
          child: Stack(
            children: [
              Positioned.fill(
                child: ExcludeSemantics(child: Center(child: body)),
              ),
              Positioned.fill(
                child: CustomPaint(
                  painter: _LinesPainter([
                    for (final (_, isLeft, top, spot) in places)
                      (
                        Offset(
                          isLeft ? beside - 26 : width - beside + 26,
                          top + _labelHeight / 2,
                        ),
                        spot,
                      ),
                  ]),
                ),
              ),
              for (final (entry, isLeft, top, _) in places)
                Positioned(
                  top: top,
                  left: isLeft ? 0 : null,
                  right: isLeft ? null : 0,
                  width: beside - 26,
                  child: label(entry),
                ),
            ],
          ),
        );
      },
    );
  }

  /// The middle of [muscle] on one side of the drawn body.
  Offset _spot(Muscle muscle, bool isLeft) {
    final parts = [
      for (final metric in figure.muscles[muscle]!.computeMetrics())
        metric.extractPath(0, metric.length).getBounds(),
    ].sortedBy<num>((part) => -part.width * part.height);
    final middle = BodyFigure.size.width / 2;
    final part =
        parts.firstWhereOrNull(
          (part) => isLeft ? part.center.dx < middle : part.center.dx > middle,
        ) ??
        parts.first;
    return part.center * (_height / BodyFigure.size.height);
  }
}

class _LinesPainter extends CustomPainter {
  final List<(Offset, Offset)> lines;

  const _LinesPainter(this.lines);

  @override
  void paint(Canvas canvas, Size size) {
    for (final (from, to) in lines) {
      canvas
        ..drawLine(
          from,
          to,
          Paint()
            ..strokeWidth = 1.3
            ..color = const Color(0xFFFFC9A3),
        )
        ..drawCircle(to, 3.5, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_LinesPainter old) => !lines.equals(old.lines);
}
