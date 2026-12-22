// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/personal_records.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/record_widgets.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// An exercise over time: a chart of the best of each workout, and every
/// record. Takes no space before the exercise was done.
class ExerciseProgress extends StatefulWidget {
  final Exercise exercise;
  final List<WorkoutSession> sessions;
  final LiftUnit unit;

  const ExerciseProgress({
    super.key,
    required this.exercise,
    required this.sessions,
    required this.unit,
  });

  @override
  State<ExerciseProgress> createState() => _ExerciseProgressState();
}

class _ExerciseProgressState extends State<ExerciseProgress> {
  RecordKind? _picked;

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final progressions = {
      for (final kind in RecordKind.values)
        if (progressionOf(widget.exercise.id, kind, widget.sessions)
            case final points when points.isNotEmpty)
          kind: points,
    };
    if (progressions.isEmpty) return const SizedBox.shrink();
    final kind = progressions.containsKey(_picked)
        ? _picked!
        : progressions.keys.first;
    final points = progressions[kind]!;
    final records = [
      for (final event in recordTimeline(widget.sessions))
        if (event.record.exercise.id == widget.exercise.id) event,
    ];
    return Padding(
      padding: const EdgeInsets.all(Dimens.spacing16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Dimens.spacing8,
        children: [
          Text(l10n.recordsProgress, style: text.titleMedium),
          if (progressions.length > 1)
            Wrap(
              spacing: Dimens.spacing8,
              children: [
                for (final option in progressions.keys)
                  Semantics(
                    identifier: 'exercise-progress-${option.name}',
                    child: ChoiceChip(
                      label: Text(option.label(l10n)),
                      selected: option == kind,
                      onSelected: (_) => setState(() => _picked = option),
                    ),
                  ),
              ],
            ),
          if (points.length < 2)
            Text(l10n.recordsChartHint)
          else
            _Chart(kind: kind, points: points, unit: widget.unit),
          if (kind == RecordKind.oneRepMax)
            Text(l10n.recordsEstimateHint, style: text.bodySmall),
          if (records.isNotEmpty) ...[
            const SizedBox.shrink(),
            Text(l10n.records, style: text.titleMedium),
            for (final event in records)
              RecordTile(
                record: event.record,
                unit: widget.unit,
                detail: DateFormat.yMMMd(locale).format(event.session.start),
                opensExercise: false,
                namesExercise: false,
              ),
          ],
        ],
      ),
    );
  }
}

/// A line through the best of each workout; the records have bigger dots.
class _Chart extends StatelessWidget {
  final RecordKind kind;

  /// At least two.
  final List<ExercisePoint> points;
  final LiftUnit unit;

  const _Chart({required this.kind, required this.points, required this.unit});

  double _shown(double value) => switch (kind) {
    RecordKind.weight || RecordKind.oneRepMax => unit.fromKg(value),
    RecordKind.repetitions || RecordKind.time => value,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final day = DateFormat.yMMMd(locale);
    final values = [for (final point in points) _shown(point.value)];
    final low = values.reduce((a, b) => a < b ? a : b);
    final high = values.reduce((a, b) => a > b ? a : b);
    // At most five steps between the labels, on round numbers.
    final step = const [
      1.0,
      2.0,
      5.0,
      10.0,
      20.0,
      50.0,
      100.0,
      200.0,
      500.0,
    ].firstWhere((step) => (high - low) / step <= 4, orElse: () => 1000);
    final first = points.first.time;
    String at(ExercisePoint point) => kind.format(context, unit, point.value);
    return Semantics(
      label: physiqueStringsOf(context).recordsChart(
        kind.label(physiqueStringsOf(context)),
        at(points.first),
        day.format(first),
        at(points.last),
        day.format(points.last.time),
      ),
      excludeSemantics: true,
      child: Column(
        spacing: Dimens.spacing4,
        children: [
          SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                minY: (low / step).floor() * step - step / 2,
                maxY: (high / step).ceil() * step + step / 2,
                gridData: FlGridData(
                  drawVerticalLine: false,
                  horizontalInterval: step,
                  getDrawingHorizontalLine: (_) =>
                      FlLine(color: colors.outlineVariant, strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  bottomTitles: const AxisTitles(),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 44,
                      interval: step,
                      minIncluded: false,
                      maxIncluded: false,
                      getTitlesWidget: (value, _) => Text(
                        '${value.round()}',
                        style: theme.textTheme.labelSmall,
                      ),
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    fitInsideHorizontally: true,
                    fitInsideVertically: true,
                    getTooltipColor: (_) => colors.inverseSurface,
                    getTooltipItems: (spots) => [
                      for (final spot in spots)
                        LineTooltipItem(
                          '${at(points[spot.spotIndex])}\n'
                          '${day.format(points[spot.spotIndex].time)}',
                          theme.textTheme.labelMedium!.copyWith(
                            color: colors.onInverseSurface,
                          ),
                        ),
                    ],
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: [
                      for (final (i, point) in points.indexed)
                        FlSpot(
                          point.time.difference(first).inMinutes / (24 * 60),
                          values[i],
                        ),
                    ],
                    color: colors.primary,
                    barWidth: 2.5,
                    dotData: FlDotData(
                      getDotPainter: (_, _, _, i) => FlDotCirclePainter(
                        radius: points[i].isRecord ? 5 : 2.5,
                        color: colors.primary,
                        strokeWidth: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 44),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              spacing: Dimens.spacing8,
              children: [
                for (final time in [first, points.last.time])
                  Flexible(
                    child: Text(
                      day.format(time),
                      style: theme.textTheme.labelSmall,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
