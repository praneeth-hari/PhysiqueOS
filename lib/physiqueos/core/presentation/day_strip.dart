// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';

/// Days side by side, one of them chosen.
class DayStrip extends StatelessWidget {
  /// Before the number of the weekday, in the identifier of a day.
  final String id;
  final List<DateTime> days;
  final DateTime selected;
  final ValueChanged<DateTime> onSelect;

  /// What a screen reader says after the day.
  final String? Function(DateTime day) describe;

  /// A small sign below the day, in the given color.
  final Widget? Function(DateTime day, Color color, bool isSelected) mark;

  const DayStrip({
    super.key,
    required this.id,
    required this.days,
    required this.selected,
    required this.onSelect,
    required this.describe,
    required this.mark,
  });

  @override
  Widget build(BuildContext context) => AppCard(
    borderRadius: 28,
    padding: const EdgeInsets.all(6),
    // Seven days side by side have no room to grow much.
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: Row(
        children: [for (final day in days) Expanded(child: _day(context, day))],
      ),
    ),
  );

  Widget _day(BuildContext context, DateTime day) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isSelected = DateUtils.isSameDay(day, selected);
    // Bright on black, black on white.
    final ground = isDark ? scheme.primary : scheme.onSurface;
    final onGround = isDark ? scheme.onPrimary : scheme.surface;
    final strong = isSelected ? onGround : scheme.onSurface;
    final quiet = isSelected ? onGround : scheme.onSurfaceVariant;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Semantics(
      identifier: '$id-${day.weekday}',
      button: true,
      selected: isSelected,
      label: [
        DateFormat.MMMMEEEEd(locale).format(day),
        ?describe(day),
      ].join(', '),
      excludeSemantics: true,
      onTap: () => onSelect(day),
      child: Material(
        color: isSelected ? ground : Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => onSelect(day),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              spacing: 2,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    DateFormat.E(locale).format(day),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: quiet,
                      fontSize: 12,
                    ),
                  ),
                ),
                Text(
                  '${day.day}',
                  style: theme.textTheme.titleMedium?.copyWith(color: strong),
                ),
                SizedBox(height: 14, child: mark(day, quiet, isSelected)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
