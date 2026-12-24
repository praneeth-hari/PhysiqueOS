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
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/core/presentation/segments.dart';
import 'package:opennutritracker/physiqueos/core/refresh_logged_days.dart';
import 'package:opennutritracker/physiqueos/features/add_sheet/add_sheet.dart';
import 'package:opennutritracker/physiqueos/features/diary/domain/day_timeline.dart';
import 'package:opennutritracker/physiqueos/features/diary/presentation/eaten_card.dart';
import 'package:opennutritracker/physiqueos/features/diary/presentation/edit_meal_sheet.dart';
import 'package:opennutritracker/physiqueos/features/diary/presentation/timeline_row.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/data/meal_template_repository.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/log_intakes_usecase.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/meal_template.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/presentation/meal_labels.dart';
import 'package:opennutritracker/physiqueos/features/photos/data/meal_photo_repository.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/add_meal_photo.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/meal_photos_screen.dart';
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

  /// Meals of the plan the user took out of this day.
  Set<String> _leftOut = const {};

  /// The user's meal pictures; null until read.
  MealAlbum? _pictures;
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

  Future<void> _readPictures() async {
    if (!locator.isRegistered<MealPhotoRepository>()) return;
    try {
      final pictures = await locator<MealPhotoRepository>().getAlbum();
      if (mounted) setState(() => _pictures = pictures);
    } on Object catch (e) {
      // The error can have a picture's path in it.
      _log.warning('Could not read the meal pictures: ${e.runtimeType}');
    }
  }

  Future<void> _readPlan() async {
    unawaited(_readPictures());
    if (!locator.isRegistered<MealTemplateRepository>()) return;
    final stamp = ProfileStamp.now();
    final day = _day.selectedDay;
    var plan = const <TemplateItem>[];
    var leftOut = const <String>{};
    try {
      final repository = locator<MealTemplateRepository>();
      leftOut = await repository.leftOutOn(day);
      final templates = await repository.getAll();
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
    if (!mounted || day != _day.selectedDay) return;
    setState(() {
      _plan = plan;
      _leftOut = leftOut;
      _stamp = stamp;
    });
  }

  Future<void> _edit(TimelineEntry entry) async {
    // Both can move on while the sheet is open.
    final day = _day.selectedDay;
    final stamp = _stamp;
    final edit = await showModalBottomSheet<MealEdit>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => EditMealSheet(entry: entry),
    );
    if (edit == null || !mounted) return;
    final intake = entry.intake;
    switch (edit) {
      case MealEaten(:final item):
        await _logItem(item, day: day, stamp: stamp, replacing: intake);
      case MealPictured():
        final added = await addMealPhoto(
          context,
          day: day,
          meal: entry.mealKey,
          name: entry.name,
          startedOn: stamp,
        );
        if (added) await _readPictures();
      case MealAmount():
        _day.onEditIntake?.call(context, intake!, _day.usesImperialUnits);
      case MealRemoved():
        if (entry.planned case final item?) {
          final slot = MealTemplateRepository.slotOf(item);
          final isSaved = await _saveLeftOut(
            day,
            stamp,
            (all) => {...all, slot},
          );
          if (!isSaved || !mounted) return;
        }
        if (intake != null) _day.onDeleteIntake(intake, day);
    }
  }

  Future<bool> _saveLeftOut(
    DateTime day,
    ProfileStamp stamp,
    Set<String> Function(Set<String> all) change,
  ) async {
    final repository = locator<MealTemplateRepository>();
    final isSaved = await saveOrTell(
      context,
      () async => repository.setLeftOut(
        day,
        change(await repository.leftOutOn(day, startedOn: stamp)),
        startedOn: stamp,
      ),
    );
    if (mounted) await _readPlan();
    return isSaved;
  }

  Future<void> _logItem(
    TemplateItem item, {
    required DateTime day,
    required ProfileStamp stamp,
    IntakeEntity? replacing,
  }) async {
    if (_logging) return;
    final messenger = ScaffoldMessenger.of(context);
    final done = replacing == null
        ? S.of(context).infoAddedIntakeLabel
        : S.of(context).itemUpdatedSnackbar;
    final failed = physiqueStringsOf(context).templatesLogError;
    setState(() => _logging = true);
    var logged = false;
    try {
      logged = await locator<LogIntakesUsecase>().logItems(
        [item],
        day: day,
        operationId: IdGenerator.getUniqueID(),
        startedOn: stamp,
        replacing: replacing,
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
      isLeftOut: (item) =>
          _leftOut.contains(MealTemplateRepository.slotOf(item)),
    );
    final entries = timeline.entries;
    final leftOut = isToday
        ? _plan.length - entries.where((entry) => entry.planned != null).length
        : 0;
    final next = isToday ? timeline.next : null;
    final hasTimes = entries.any((entry) => entry.planned?.when != null);
    final pictures = _pictures;
    final rows = [
      for (final (index, entry) in entries.indexed)
        (
          index,
          entry,
          switch (entry.mealKey) {
            final key? => pictures?.latestOf(key),
            null => null,
          },
        ),
    ];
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
          for (final (index, entry, photo) in rows)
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
                  : () => _logItem(
                      entry.planned!,
                      day: _day.selectedDay,
                      stamp: _stamp,
                    ),
              onEdit: () => unawaited(_edit(entry)),
              picture: photo == null ? null : pictures!.fileOf(photo),
              onPicture: photo == null
                  ? null
                  : () async {
                      await MealPhotosScreen.openPhoto(
                        context,
                        pictures!,
                        photo,
                        _stamp,
                      );
                      if (mounted) await _readPictures();
                    },
            ),
          TimelineAdd(
            hasTimes: hasTimes,
            isFirst: entries.isEmpty,
            isNext: isToday && next == null,
            onAdd: _add,
          ),
          if (locator.isRegistered<MealPhotoRepository>())
            Semantics(
              identifier: 'diary-pictures',
              child: TextButton.icon(
                icon: const Icon(Icons.photo_library_rounded),
                label: Text(l10n.mealPhotos),
                onPressed: () async {
                  await MealPhotosScreen.open(context);
                  if (mounted) await _readPictures();
                },
              ),
            ),
          if (leftOut > 0)
            Semantics(
              identifier: 'diary-put-back',
              child: TextButton(
                onPressed: () => unawaited(
                  _saveLeftOut(_day.selectedDay, _stamp, (_) => const {}),
                ),
                child: Text(l10n.diaryPutBack(leftOut)),
              ),
            ),
        ],
      ),
    );
  }
}
