// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/calc/unit_calc.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/brand/physiqueos_logo.dart';
import 'package:opennutritracker/physiqueos/features/recap/domain/weekly_recap.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

bool _fontLicenseRegistered = false;

/// Lists Inter's licence on the licence page.
void registerRecapFontLicense() {
  if (_fontLicenseRegistered) return; // Entries cannot be removed.
  _fontLicenseRegistered = true;
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Inter',
    ], await rootBundle.loadString('assets/physiqueos/fonts/Inter-OFL.txt'));
  });
}

enum RecapTemplate { training, nutrition, complete }

enum RecapFormat {
  story(Size(1080, 1920)),
  post(Size(1080, 1080));

  /// In pixels of the shared picture.
  final Size size;

  const RecapFormat(this.size);
}

enum RecapStyle {
  dark(
    background: PhysiqueOSBrandColors.ink,
    text: Color(0xFFF5F6F4),
    muted: Color(0xFF8E979F),
    line: Color(0xFF262B30),
    accent: PhysiqueOSBrandColors.lime,
    quiet: Color(0xFF3A4147),
  ),
  light(
    background: Color(0xFFF5F6F4),
    text: PhysiqueOSBrandColors.ink,
    muted: Color(0xFF5F6870),
    line: Color(0xFFDADDDA),
    accent: PhysiqueOSBrandColors.ink,
    quiet: Color(0xFFC3C8C5),
  );

  final Color background;
  final Color text;
  final Color muted;
  final Color line;

  /// The symbol, and the bars of days that count.
  final Color accent;

  /// The bars of the other days.
  final Color quiet;

  const RecapStyle({
    required this.background,
    required this.text,
    required this.muted,
    required this.line,
    required this.accent,
    required this.quiet,
  });
}

typedef _Cell = ({String label, String value, String? unit});

/// A week's recap as a picture, laid out in the pixels of [format]. What was
/// not logged is left out.
class RecapPicture extends StatelessWidget {
  final WeeklyRecap recap;
  final RecapTemplate template;
  final RecapFormat format;
  final RecapStyle style;
  final LiftUnit weightUnit;
  final bool usesFluidOunces;
  final bool showWeight;

  /// At most two, for [RecapTemplate.complete].
  final List<ImageProvider> photos;

  const RecapPicture({
    super.key,
    required this.recap,
    required this.template,
    required this.format,
    required this.style,
    required this.weightUnit,
    this.usesFluidOunces = false,
    this.showWeight = true,
    this.photos = const [],
  });

  bool get _isStory => format == RecapFormat.story;

  TextStyle _text(double size, {Color? color, int weight = 400}) => TextStyle(
    fontFamily: 'Inter',
    fontSize: size,
    fontWeight: FontWeight.values[weight ~/ 100 - 1],
    color: color ?? style.text,
    height: 1.2,
    letterSpacing: size > 60 ? size * -0.04 : 0,
    fontFeatures: const [FontFeature.tabularFigures()],
    decoration: TextDecoration.none,
  );

  // The strings are English, so the layout is left to right in any language.
  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: format.size,
    child: MediaQuery.withNoTextScaling(
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: style.background,
          child: Padding(
            // An app that shows stories covers the top and the bottom.
            padding: _isStory
                ? const EdgeInsets.fromLTRB(96, 236, 96, 176)
                : const EdgeInsets.fromLTRB(80, 76, 80, 68),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _brand(context),
                ...switch (template) {
                  RecapTemplate.training => _training(context),
                  RecapTemplate.nutrition => _nutrition(context),
                  RecapTemplate.complete => _complete(context),
                },
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _brand(BuildContext context) => Row(
    children: [
      SizedBox(height: 44, child: PhysiqueOSSymbol(color: style.accent)),
      const SizedBox(width: 20),
      Text('PhysiqueOS', style: _text(29, weight: 500)),
      const SizedBox(width: 20),
      Expanded(
        child: Text(
          recapWeekLabel(context, recap.monday),
          style: _text(29, color: style.muted),
          textAlign: TextAlign.end,
          maxLines: 1,
        ),
      ),
    ],
  );

  /// The one number the picture is about.
  List<Widget> _hero(String title, String value, String unit, double size) => [
    SizedBox(height: _isStory ? 96 : 48),
    Text(title, style: _text(40, color: style.muted, weight: 500)),
    SizedBox(height: _isStory ? 44 : 26),
    FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            value,
            style: _text(
              size,
              weight: 300,
            ).copyWith(height: 0.95, letterSpacing: size * -0.055),
          ),
          const SizedBox(width: 26),
          Text(unit, style: _text(42, color: style.muted)),
        ],
      ),
    ),
  ];

  List<Widget> _training(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final cells = [
      ?_time(context),
      ?_burned(context),
      ?_steps(context),
      (
        label: l10n.recapActiveDays,
        value: '${recap.activeDays}',
        unit: l10n.recapOfDays(7),
      ),
      if (recap.report.records > 0)
        (
          label: l10n.progressRecords,
          value: '${recap.report.records}',
          unit: null,
        ),
    ];
    return [
      ..._hero(
        l10n.recapTraining,
        '${recap.workouts}',
        l10n.recapWorkouts(recap.workouts),
        _isStory ? 300 : 190,
      ),
      SizedBox(height: _isStory ? 100 : 44),
      _bars(context, [
        for (final day in recap.days)
          (value: day.workoutMinutes, counts: day.workouts > 0),
      ]),
      const Spacer(),
      ..._grid(cells.take(_isStory ? 4 : 2).toList()),
    ];
  }

  List<Widget> _nutrition(BuildContext context) {
    final food = recap.report.food;
    if (food == null) return const [];
    final l10n = physiqueStringsOf(context);
    final macros = [
      (l10n.recapProtein, food.protein, style.accent),
      (l10n.recapCarbs, food.carbs, style.text),
      (l10n.recapFat, food.fat, style.muted),
    ];
    return [
      ..._hero(
        food.days < 7
            ? l10n.recapDaysLogged(l10n.recapNutrition, food.days)
            : l10n.recapNutrition,
        _number(context, EnergyDisplay.convert(context, food.kcal)),
        l10n.recapADay(EnergyDisplay.unitLabel(context)),
        _isStory ? 230 : 170,
      ),
      SizedBox(height: _isStory ? 84 : 44),
      _bars(context, [
        for (final day in recap.days)
          (value: day.kcal ?? 0, counts: day.onKcalGoal),
      ], goal: food.kcalGoal),
      if (_isStory) ...[
        const SizedBox(height: 22),
        for (final (label, macro, color) in macros)
          if (macro != null) _macro(context, label, macro, color),
      ],
      const Spacer(),
      if (_isStory)
        ..._grid([
          (
            label: l10n.recapCaloriesOnGoal,
            value: '${food.onTarget}',
            unit: l10n.recapOfDays(food.days),
          ),
          if (recap.protein case final protein?)
            (
              label: l10n.recapProteinOnGoal,
              value: '${protein.reached}',
              unit: l10n.recapOfDays(protein.days),
            ),
        ])
      else
        ..._grid([
          for (final (label, macro, _) in macros)
            if (macro != null)
              (label: label, value: _number(context, macro.eaten), unit: 'g'),
        ], columns: 3),
    ];
  }

  List<Widget> _complete(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final food = recap.report.food;
    final weight = showWeight ? recap.report.weightKg : null;
    final cells = <_Cell>[
      if (recap.workouts > 0)
        (label: l10n.recapCount, value: '${recap.workouts}', unit: null),
      ?_time(context),
      if (food != null) ...[
        (
          label: l10n.recapCaloriesADay,
          value: _number(context, EnergyDisplay.convert(context, food.kcal)),
          unit: EnergyDisplay.unitLabel(context),
        ),
        if (food.protein case final protein?)
          (
            label: l10n.recapProteinADay,
            value: _number(context, protein.eaten),
            unit: 'g',
          ),
      ],
      ?_steps(context),
      if (weight != null)
        (
          label: l10n.progressWeight,
          value: weightUnit.number(weight.last),
          unit: [
            weightUnit.label(context),
            ?_change(weight.last - weight.first),
          ].join('  '),
        ),
      ?_burned(context),
      ?_water(context),
    ];
    final hasPhotos = photos.isNotEmpty;
    final shown = cells.take(_isStory ? 8 : (hasPhotos ? 4 : 6)).toList();
    return [
      if (_isStory || !hasPhotos) ...[
        SizedBox(height: _isStory ? 84 : 56),
        Text(
          l10n.recapReview,
          style: _text(_isStory ? 96 : 76, weight: 300),
          maxLines: 1,
        ),
      ],
      if (hasPhotos) ...[
        SizedBox(height: _isStory ? 48 : 36),
        Expanded(child: _photos(l10n)),
        SizedBox(height: _isStory ? 56 : 40),
      ] else
        const Spacer(),
      ..._grid(shown, large: _isStory && !hasPhotos),
    ];
  }

  Widget _photos(PhysiqueStrings l10n) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 24,
    children: [
      for (final (i, photo) in photos.take(2).indexed)
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image(image: photo, fit: BoxFit.cover, gaplessPlayback: true),
                if (photos.length > 1)
                  Positioned(
                    left: 24,
                    top: 24,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: PhysiqueOSBrandColors.ink.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 9,
                        ),
                        child: Text(
                          i == 0 ? l10n.recapBefore : l10n.recapNow,
                          style: _text(27, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
    ],
  );

  _Cell? _time(BuildContext context) {
    final minutes = recap.workoutMinutes.round();
    if (minutes == 0) return null;
    final l10n = physiqueStringsOf(context);
    return (
      label: l10n.recapTime,
      value: minutes < 60
          ? l10n.gymMinutes(minutes)
          : l10n.recapHoursMinutes(minutes ~/ 60, minutes % 60),
      unit: null,
    );
  }

  _Cell? _burned(BuildContext context) {
    final kcal = recap.burnedKcal;
    if (kcal == null) return null;
    final l10n = physiqueStringsOf(context);
    return (
      label: l10n.recapBurned,
      value: _number(context, EnergyDisplay.convert(context, kcal)),
      unit: l10n.recapEstimated(EnergyDisplay.unitLabel(context)),
    );
  }

  _Cell? _steps(BuildContext context) {
    final steps = recap.report.averageSteps;
    if (steps == null) return null;
    return (
      label: physiqueStringsOf(context).recapSteps,
      value: _number(context, steps),
      unit: null,
    );
  }

  _Cell? _water(BuildContext context) {
    final ml = recap.averageWaterMl;
    if (ml == null) return null;
    return (
      label: physiqueStringsOf(context).recapWaterADay,
      value: usesFluidOunces
          ? _number(context, UnitCalc.mlToFlOz(ml))
          : NumberFormat('0.0', _locale(context)).format(ml / 1000),
      unit: usesFluidOunces ? S.of(context).flOzUnit : 'L',
    );
  }

  /// Null when it shows as no change.
  String? _change(double kg) {
    final number = weightUnit.number(kg.abs());
    if (number == '0') return null;
    return kg > 0 ? '+$number' : '−$number';
  }

  static String _number(BuildContext context, double value) =>
      NumberFormat.decimalPattern(_locale(context)).format(value.round());

  /// Seven slim bars. A day without any is a dot.
  Widget _bars(
    BuildContext context,
    List<({double value, bool counts})> days, {
    double? goal,
  }) {
    const width = 22.0;
    final height = _isStory ? (goal == null ? 320.0 : 270.0) : 170.0;
    final highest = [for (final day in days) day.value, ?goal].reduce(math.max);
    double scaled(double value) => highest == 0 ? 0 : value / highest * height;
    final weekday = DateFormat('ccccc', _locale(context));
    return Column(
      children: [
        SizedBox(
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final day in days)
                    Container(
                      width: width,
                      height: math.max(width, scaled(day.value)),
                      decoration: BoxDecoration(
                        color: day.counts ? style.accent : style.quiet,
                        borderRadius: BorderRadius.circular(width / 2),
                      ),
                    ),
                ],
              ),
              if (goal != null) ...[
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: scaled(goal) - 1,
                  height: 2,
                  child: CustomPaint(painter: _Dashes(style.muted)),
                ),
                Positioned(
                  left: 46,
                  bottom: scaled(goal) + 6,
                  child: Text(
                    physiqueStringsOf(context).recapGoal(
                      _number(context, EnergyDisplay.convert(context, goal)),
                    ),
                    style: _text(25, color: style.muted),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < 7; i++)
              SizedBox(
                width: width,
                height: 34,
                child: OverflowBox(
                  maxWidth: 80,
                  child: Text(
                    weekday.format(
                      DateTime(
                        recap.monday.year,
                        recap.monday.month,
                        recap.monday.day + i,
                      ),
                    ),
                    style: _text(27, color: style.muted),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _macro(
    BuildContext context,
    String label,
    ({double eaten, double goal}) macro,
    Color color,
  ) => Padding(
    padding: const EdgeInsets.only(top: 28),
    child: Column(
      spacing: 14,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(label, style: _text(31, color: style.muted)),
            ),
            Text('${_number(context, macro.eaten)} g', style: _text(44)),
            if (macro.goal > 0) ...[
              const SizedBox(width: 14),
              Text(
                physiqueStringsOf(
                  context,
                ).recapOfGoal('${_number(context, macro.goal)} g'),
                style: _text(29, color: style.muted),
              ),
            ],
          ],
        ),
        if (macro.goal > 0)
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: SizedBox(
              height: 6,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: style.line),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: (macro.eaten / macro.goal).clamp(0, 1),
                    child: ColoredBox(color: color),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );

  List<Widget> _grid(
    List<_Cell> cells, {
    int columns = 2,
    bool large = false,
  }) => [
    for (var i = 0; i < cells.length; i += columns)
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: columns == 2 ? 56 : 40,
        children: [
          for (var column = 0; column < columns; column++)
            Expanded(
              child: i + column < cells.length
                  ? _cell(
                      cells[i + column],
                      large: large,
                      isLast: i + columns >= cells.length,
                    )
                  : const SizedBox.shrink(),
            ),
        ],
      ),
  ];

  Widget _cell(_Cell cell, {required bool large, required bool isLast}) =>
      Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: style.line, width: 2)),
        ),
        padding: EdgeInsets.only(
          top: large ? 40 : 28,
          bottom: isLast ? 0 : (large ? 60 : 36),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Text(
              cell.label,
              style: _text(large ? 32 : 29, color: style.muted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text.rich(
                TextSpan(
                  text: cell.value,
                  children: [
                    if (cell.unit case final unit?)
                      TextSpan(
                        text: '  $unit',
                        style: _text(32, color: style.muted),
                      ),
                  ],
                ),
                style: _text(large ? 84 : 66),
                maxLines: 1,
              ),
            ),
          ],
        ),
      );
}

class _Dashes extends CustomPainter {
  final Color color;

  const _Dashes(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var x = 0.0; x < size.width; x += 12) {
      canvas.drawRect(
        Rect.fromLTWH(x, 0, math.min(6, size.width - x), size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Dashes oldDelegate) => oldDelegate.color != color;
}

String _locale(BuildContext context) =>
    Localizations.localeOf(context).toLanguageTag();

/// "14 – 20 December", "28 Dec – 3 Jan", and the year when it is not this one.
String recapWeekLabel(BuildContext context, DateTime monday) {
  final sunday = DateTime(monday.year, monday.month, monday.day + 6);
  final locale = _locale(context);
  final label = monday.month == sunday.month
      ? '${DateFormat('d', locale).format(monday)} – '
            '${DateFormat('d MMMM', locale).format(sunday)}'
      : '${DateFormat('d MMM', locale).format(monday)} – '
            '${DateFormat('d MMM', locale).format(sunday)}';
  return sunday.year == DayBoundaryCalc.currentLogicalDayMinutes(0).year
      ? label
      : '$label ${sunday.year}';
}
