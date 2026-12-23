// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:opennutritracker/physiqueos/features/trends/domain/training_history.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/training_plan.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// "1 September", with the year when it is another one.
String describeSince(BuildContext context, TrainingHistory history) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  return (history.since.year == history.today.year
          ? DateFormat.MMMMd(locale)
          : DateFormat.yMMMd(locale))
      .format(history.since);
}

/// Every day of the period as a square, brighter the more was done, with a
/// column for each week.
class TrainingDaysCard extends StatelessWidget {
  final TrainingHistory history;

  const TrainingDaysCard(this.history, {super.key});

  static const _pitch = 18.0;

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final texts = theme.textTheme;
    final quiet = isDark ? const Color(0xFFE5B5BE) : const Color(0xFF7D2436);
    final weekday = DateFormat.E(
      Localizations.localeOf(context).toLanguageTag(),
    );
    final isEmpty = history.setsByDay.isEmpty;
    return Semantics(
      identifier: 'trends-days',
      label: isEmpty
          ? null
          : l10n.trendsDaysSpoken(
              history.setsByDay.length,
              describeSince(context, history),
            ),
      child: Container(
        padding: const EdgeInsets.all(Dimens.spacing20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [Color(0xFF240A11), Color(0xFF471020)]
                : const [Color(0xFFFFE9ED), Color(0xFFFFD3DB)],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Dimens.spacing12,
          children: [
            Text(l10n.trendsDays, style: texts.titleMedium),
            ExcludeSemantics(
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.2,
                child: Row(
                  spacing: Dimens.spacing12,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var day = 0; day < 7; day++)
                          SizedBox(
                            height: _pitch,
                            child: day.isEven
                                ? Text(
                                    weekday.format(
                                      addDays(history.firstMonday, day),
                                    ),
                                    style: texts.labelSmall?.copyWith(
                                      color: quiet,
                                      height: 1.3,
                                    ),
                                  )
                                : null,
                          ),
                      ],
                    ),
                    Expanded(
                      child: SizedBox(
                        height: 7 * _pitch,
                        child: CustomPaint(
                          painter: _DaysPainter(
                            history,
                            none: isDark
                                ? const Color(0x24FF4F6E)
                                : const Color(0x1FB3243F),
                            colors: isDark
                                ? const [
                                    Color(0xFF8E2C42),
                                    Color(0xFFC43E57),
                                    PhysiqueOSColors.progress,
                                  ]
                                : const [
                                    Color(0xFFF292A3),
                                    Color(0xFFE4506B),
                                    Color(0xFFB3243F),
                                  ],
                            isRtl:
                                Directionality.of(context) == TextDirection.rtl,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Text(
              isEmpty ? l10n.trendsDaysEmpty : l10n.trendsDaysHelp,
              style: texts.bodySmall?.copyWith(color: quiet),
            ),
          ],
        ),
      ),
    );
  }
}

class _DaysPainter extends CustomPainter {
  final TrainingHistory history;
  final Color none;

  /// By level, the most last.
  final List<Color> colors;
  final bool isRtl;

  const _DaysPainter(
    this.history, {
    required this.none,
    required this.colors,
    required this.isRtl,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width / history.weeks;
    final height = size.height / 7;
    final gap = width < 10 ? 1.4 : 3.0;
    for (var week = 0; week < history.weeks; week++) {
      for (var weekday = 0; weekday < 7; weekday++) {
        final day = addDays(history.firstMonday, 7 * week + weekday);
        if (day.isAfter(history.today)) return;
        final level = history.levelOf(day);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              (isRtl ? history.weeks - 1 - week : week) * width,
              weekday * height,
              width - gap,
              height - 3,
            ),
            Radius.circular(width < 10 ? 2 : 4),
          ),
          Paint()..color = level == 0 ? none : colors[level - 1],
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DaysPainter old) =>
      history != old.history || none != old.none || isRtl != old.isRtl;
}
