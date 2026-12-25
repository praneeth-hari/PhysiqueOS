// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/utils/id_generator.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/undo.dart';
import 'package:opennutritracker/physiqueos/core/refresh_logged_days.dart';
import 'package:opennutritracker/physiqueos/features/diary/domain/day_timeline.dart';
import 'package:opennutritracker/physiqueos/features/diary/presentation/edit_meal_sheet.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/data/meal_template_repository.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/log_intakes_usecase.dart';
import 'package:opennutritracker/physiqueos/features/meal_templates/domain/meal_template.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/add_meal_photo.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/data/plan_importer.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/training_week_loader.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

final _log = Logger('EditDayMeal');

/// The user's plan for a day, as imported.
Future<List<TemplateItem>> loadDayPlan() async {
  if (!locator.isRegistered<MealTemplateRepository>()) return const [];
  final templates = await locator<MealTemplateRepository>().getAll();
  return templates
          .firstWhereOrNull(
            (template) => template.id == PlanImporter.dayTemplateId,
          )
          ?.items ??
      const [];
}

/// Opens [EditMealSheet] for a food of [day] and does what the user chose.
/// True when a picture was added.
Future<bool> editDayMeal(
  BuildContext context,
  TimelineEntry entry, {
  required DateTime day,
  required ProfileStamp stamp,

  /// Asks for another amount of a food that is not the plan's.
  required void Function(IntakeEntity intake) onAmount,
}) async {
  final edit = await showModalBottomSheet<MealEdit>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => EditMealSheet(entry: entry),
  );
  if (edit == null || !context.mounted) return false;
  switch (edit) {
    case MealEaten(:final item):
      await logDayMeal(
        context,
        item,
        day: day,
        stamp: stamp,
        replacing: entry.intake,
      );
    case MealPictured():
      return addMealPhoto(
        context,
        day: day,
        meal: entry.mealKey,
        name: entry.name,
        startedOn: stamp,
      );
    case MealAmount():
      onAmount(entry.intake!);
    case MealRemoved():
      await _remove(context, entry, day: day, stamp: stamp);
  }
  return false;
}

/// Logs [item] on [day], in place of [replacing], and says how it went.
Future<void> logDayMeal(
  BuildContext context,
  TemplateItem item, {
  required DateTime day,
  required ProfileStamp stamp,
  IntakeEntity? replacing,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final done = replacing == null
      ? S.of(context).infoAddedIntakeLabel
      : S.of(context).itemUpdatedSnackbar;
  final failed = physiqueStringsOf(context).templatesLogError;
  final logged = await _try(
    () => locator<LogIntakesUsecase>().logItems(
      [item],
      day: day,
      operationId: IdGenerator.getUniqueID(),
      startedOn: stamp,
      replacing: replacing,
    ),
  );
  messenger.showSnackBar(SnackBar(content: Text(logged ? done : failed)));
}

/// Takes a food out of [day], and its meal out of that day's plan.
Future<void> _remove(
  BuildContext context,
  TimelineEntry entry, {
  required DateTime day,
  required ProfileStamp stamp,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = physiqueStringsOf(context);
  final intake = entry.intake;
  final slot = switch (entry.planned) {
    final item? => MealTemplateRepository.slotOf(item),
    null => null,
  };

  Future<void> tell(Future<bool> Function() change) async {
    if (await _try(change)) return;
    messenger
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.physiqueSaveError)));
  }

  await tell(() async {
    if (slot != null) {
      await _changeLeftOut(day, stamp, (all) => {...all, slot});
    }
    final isDone =
        intake == null ||
        await locator<LogIntakesUsecase>().logItems(
          const [],
          day: day,
          operationId: IdGenerator.getUniqueID(),
          startedOn: stamp,
          replacing: intake,
        );
    if (isDone) {
      showUndo(
        messenger,
        l10n,
        l10n.removed(entry.name ?? '?'),
        () => unawaited(
          tell(() async {
            if (slot != null) {
              await _changeLeftOut(day, stamp, (all) => {...all}..remove(slot));
            }
            return intake == null ||
                await locator<LogIntakesUsecase>().putBack(
                  intake,
                  day: day,
                  startedOn: stamp,
                );
          }),
        ),
      );
    }
    return isDone;
  });
}

Future<void> _changeLeftOut(
  DateTime day,
  ProfileStamp stamp,
  Set<String> Function(Set<String> all) change,
) async {
  final repository = locator<MealTemplateRepository>();
  await repository.setLeftOut(
    day,
    change(await repository.leftOutOn(day, startedOn: stamp)),
    startedOn: stamp,
  );
}

/// Whether [change] worked. The day's pages follow it.
Future<bool> _try(Future<bool> Function() change) async {
  var isDone = false;
  try {
    isDone = await change();
  } on Object catch (e, stack) {
    _log.severe('Could not change a meal of the day', e, stack);
  }
  refreshLoggedDays();
  return isDone;
}

/// On Today (seam S3): what the Diary offers for [intake], with its place in
/// the user's plan.
Future<void> physiqueOSEditTodayMeal(
  BuildContext context,
  IntakeEntity intake, {
  required void Function(IntakeEntity intake) onAmount,
}) async {
  final stamp = ProfileStamp.now();
  final day = await loadToday();
  var plan = const <TemplateItem>[];
  try {
    plan = await loadDayPlan();
  } on Object catch (e, stack) {
    _log.warning('Could not read the meal plan', e, stack);
  }
  if (!context.mounted) return;
  final entry = DayTimeline.of(
    intakes: [intake],
    plan: plan,
    showsPlanned: false,
  ).entries.single;
  await editDayMeal(context, entry, day: day, stamp: stamp, onAmount: onAmount);
}
