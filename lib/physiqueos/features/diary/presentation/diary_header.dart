// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/extensions.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/calendar_day_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/diary_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/widgets/diary_table_calendar.dart';
import 'package:opennutritracker/physiqueos/core/presentation/day_strip.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Whether the Diary looks like ours (seam S16). Not in upstream's own tests.
bool get isPhysiqueOSDiary => locator.isRegistered<PhysiqueStore>();

/// Whether the Diary draws [state] (seam S16). It shows what it has while it
/// reads again, which takes a moment: a spinner would throw the page back to
/// its top after every food that is logged.
bool keepsDiaryWhileLoading(Object previous, Object state) =>
    !isPhysiqueOSDiary ||
    !(state is DiaryLoadingState || state is CalendarDayLoading);

/// Upstream's calendar behind a strip with the week (seam S16).
Widget physiqueOSDiaryHeader(DiaryTableCalendar calendar) =>
    isPhysiqueOSDiary ? DiaryHeader(calendar: calendar) : calendar;

class DiaryHeader extends StatefulWidget {
  final DiaryTableCalendar calendar;

  const DiaryHeader({super.key, required this.calendar});

  @override
  State<DiaryHeader> createState() => _DiaryHeaderState();
}

class _DiaryHeaderState extends State<DiaryHeader> {
  bool _showsMonth = false;

  DiaryTableCalendar get _calendar => widget.calendar;

  void _select(DateTime day) =>
      _calendar.onDateSelected(day, _calendar.trackedDaysMap);

  /// The same weekday a week on or back, within the calendar.
  void _turnWeek(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity == 0) return;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final isForward = (velocity < 0) != isRtl;
    final today = _calendar.currentDate;
    final day = DateUtils.addDaysToDate(
      _calendar.selectedDate,
      isForward ? 7 : -7,
    );
    if (day.isBefore(today.subtract(_calendar.calendarDurationDays)) ||
        day.isAfter(today.add(_calendar.calendarDurationDays))) {
      return;
    }
    _select(day);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final today = _calendar.currentDate;
    final selected = DateUtils.dateOnly(_calendar.selectedDate);
    final monday = DateUtils.addDaysToDate(selected, 1 - selected.weekday);
    final date = selected.year == today.year
        ? DateFormat.MMMMEEEEd(locale)
        : DateFormat.yMMMMEEEEd(locale);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing16),
          child: Row(
            children: [
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Semantics(
                    identifier: 'diary-month',
                    container: true,
                    button: true,
                    expanded: _showsMonth,
                    hint: l10n.diaryMonth,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(Dimens.radiusS),
                      onTap: () => setState(() => _showsMonth = !_showsMonth),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 44),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Dimens.spacing4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: Dimens.spacing4,
                            children: [
                              Flexible(
                                child: Text(
                                  date.format(selected),
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              Icon(
                                _showsMonth
                                    ? Icons.keyboard_arrow_up_rounded
                                    : Icons.keyboard_arrow_down_rounded,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (!DateUtils.isSameDay(selected, today))
                Semantics(
                  identifier: 'diary-today',
                  container: true,
                  child: TextButton(
                    onPressed: () => _select(today),
                    child: Text(l10n.weekToday),
                  ),
                ),
            ],
          ),
        ),
        if (_showsMonth)
          _calendar
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing16),
            child: GestureDetector(
              onHorizontalDragEnd: _turnWeek,
              child: DayStrip(
                id: 'diary-day',
                days: [
                  for (var i = 0; i < 7; i++)
                    DateUtils.addDaysToDate(monday, i),
                ],
                selected: selected,
                onSelect: _select,
                describe: (day) => _hasEntries(day) ? l10n.diaryLogged : null,
                mark: (day, color, isSelected) => _hasEntries(day)
                    ? Icon(
                        Icons.circle,
                        size: 6,
                        color: isSelected ? color : theme.colorScheme.primary,
                      )
                    : null,
              ),
            ),
          ),
      ],
    );
  }

  bool _hasEntries(DateTime day) =>
      _calendar.daysWithEntries.contains(day.toParsedDay());
}
