// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/id_generator.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/meal_type_suggester.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/features/diary/presentation/widgets/day_info_widget.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/segments.dart';
import 'package:opennutritracker/physiqueos/core/refresh_logged_days.dart';
import 'package:opennutritracker/physiqueos/features/add_sheet/add_sheet.dart';
import 'package:opennutritracker/physiqueos/features/diary/domain/day_timeline.dart';
import 'package:opennutritracker/physiqueos/features/diary/presentation/eaten_card.dart';
import 'package:opennutritracker/physiqueos/features/diary/presentation/timeline_row.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/data/meal_template_repository.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/log_intakes_usecase.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/meal_template.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/presentation/meal_labels.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/data/plan_importer.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// A day of the Diary (seam S16): what was eaten against the goals, and the
/// day's foods in time order, or upstream's lists by meal.
class DiaryDay extends StatefulWidget {
  final DayInfoWidget day;
  final void Function(BuildContext context, IntakeEntity intake)
  onIntakeLongPressed;

  /// Upstream's page of the day, without its summary.
  final Widget byMeal;

  const DiaryDay({
    super.key,
    required this.day,
    required this.onIntakeLongPressed,
    required this.byMeal,
  });

  @override
  State<DiaryDay> createState() => _DiaryDayState();
}

class _DiaryDayState extends State<DiaryDay> {
  static final _log = Logger('DiaryDay');

  bool _showsDetails = false;
  List<TemplateItem> _plan = const [];
  ProfileStamp _stamp = ProfileStamp.now();
  bool _logging = false;

  /// The planned meal the user tapped to read all of it.
  String? _open;

  DayInfoWidget get _day => widget.day;

  List<IntakeEntity> get _intakes => [
    ..._day.breakfastIntake,
    ..._day.lunchIntake,
    ..._day.snackIntake,
    ..._day.dinnerIntake,
  ];

  @override
  void initState() {
    super.initState();
    unawaited(_readPlan());
  }

  // The plan changes on other screens, and with the profile.
  @override
  void didUpdateWidget(DiaryDay oldWidget) {
    super.didUpdateWidget(oldWidget);
    unawaited(_readPlan());
  }

  Future<void> _readPlan() async {
    if (!locator.isRegistered<MealTemplateRepository>()) return;
    final stamp = ProfileStamp.now();
    var plan = const <TemplateItem>[];
    try {
      final templates = await locator<MealTemplateRepository>().getAll();
      plan =
          templates
              .firstWhereOrNull(
                (template) => template.id == PlanImporter.dayTemplateId,
              )
              ?.items ??
          plan;
    } on Object catch (e, stack) {
      _log.warning('Could not read the meal plan', e, stack);
    }
    if (!mounted) return;
    setState(() {
      _plan = plan;
      _stamp = stamp;
    });
  }

  Future<void> _logPlanned(TemplateItem item) async {
    if (_logging) return;
    final messenger = ScaffoldMessenger.of(context);
    final done = S.of(context).infoAddedIntakeLabel;
    final failed = physiqueStringsOf(context).templatesLogError;
    setState(() => _logging = true);
    var logged = false;
    try {
      logged = await locator<LogIntakesUsecase>().logItems(
        [item],
        day: _day.selectedDay,
        operationId: IdGenerator.getUniqueID(),
        startedOn: _stamp,
      );
    } on Object catch (e, stack) {
      _log.severe('Could not log a planned meal', e, stack);
    }
    messenger.showSnackBar(SnackBar(content: Text(logged ? done : failed)));
    if (logged) refreshLoggedDays();
    if (mounted) setState(() => _logging = false);
  }

  void _add() => unawaited(
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => AddSheet(
        startsWithMeals: true,
        day: _day.selectedDay,
        showsActivities: _day.showActivityTracking,
        usesImperialUnits: _day.usesImperialUnits,
        meal: MealTypeSuggester.suggestFromTime(
          DateTime.now(),
          mealSharesPct: {
            ConfigEntity.mealKeyBreakfast: _day.breakfastSharePct,
            ConfigEntity.mealKeyLunch: _day.lunchSharePct,
            ConfigEntity.mealKeyDinner: _day.dinnerSharePct,
            ConfigEntity.mealKeySnack: _day.snackSharePct,
          },
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Dimens.spacing12,
            children: [
              EatenCard(intakes: _intakes, goals: _day.trackedDayEntity),
              PhysiqueSegments(
                selected: _showsDetails,
                onSelect: (value) => setState(() => _showsDetails = value),
                segments: [
                  (
                    value: false,
                    id: 'diary-timeline',
                    label: l10n.diaryTimeline,
                  ),
                  (value: true, id: 'diary-details', label: l10n.diaryDetails),
                ],
              ),
            ],
          ),
        ),
        if (_showsDetails) widget.byMeal else _timeline(context, l10n),
      ],
    );
  }

  Widget _timeline(BuildContext context, PhysiqueStrings l10n) {
    final isToday = DateUtils.isSameDay(_day.selectedDay, _day.currentDay);
    final timeline = DayTimeline.of(
      intakes: _intakes,
      plan: _plan,
      showsPlanned: isToday,
    );
    final next = isToday ? timeline.next : null;
    final entries = timeline.entries;
    final hasTimes = entries.any((entry) => entry.planned?.when != null);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Dimens.spacing8,
        Dimens.spacing8,
        Dimens.spacing8,
        Dimens.spacing16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, entry) in entries.indexed)
            TimelineRow(
              key: ValueKey(entry.intake?.id ?? 'planned-$index'),
              id: 'diary-entry-${index + 1}',
              entry: entry,
              meal: entry.type.label(context),
              hasTimes: hasTimes,
              isNext: identical(entry, next),
              isFirst: index == 0,
              isOpen: !entry.isLogged && _open == entry.name,
              usesImperialUnits: _day.usesImperialUnits,
              onTap: switch (entry.intake) {
                final intake? => () => _day.onEditIntake?.call(
                  context,
                  intake,
                  _day.usesImperialUnits,
                ),
                null => () => setState(
                  () => _open = _open == entry.name ? null : entry.name,
                ),
              },
              onLongPress: switch (entry.intake) {
                final intake? => () => widget.onIntakeLongPressed(
                  context,
                  intake,
                ),
                null => null,
              },
              onLog: entry.isLogged || _logging
                  ? null
                  : () => _logPlanned(entry.planned!),
            ),
          TimelineAdd(
            hasTimes: hasTimes,
            isFirst: entries.isEmpty,
            isNext: isToday && next == null,
            onAdd: _add,
          ),
        ],
      ),
    );
  }
}
