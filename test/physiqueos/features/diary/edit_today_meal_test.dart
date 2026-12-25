// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/calendar_day_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/diary_bloc.dart';
import 'package:opennutritracker/physiqueos/features/diary/presentation/edit_day_meal.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

import '../../../helpers/hive_test_setup.dart';
import '../../physique_app.dart';
import '../meal_templates/log_intakes_usecase_test.dart'
    show logIntakes, templateItems;
import '../targets/goal_harness.dart';
import 'diary_page_test.dart' show registerDiary;

final _l10n = physiqueStringsFor(const Locale('en'));

void main() {
  late GoalHarness h;
  late List<IntakeEntity> amountsAsked;

  setUpAll(registerHiveAdaptersOnce);

  /// Taps the first food of today, as on Today (seam S3).
  Future<void> open(WidgetTester tester) async {
    await tester.runAsync(() async {
      h = await GoalHarness.create(physiqueOS: true);
      await h.targets.recordCutOverDay(noLaterThan: DateTime(2026, 10));
      h.registerForScreens();
      registerDiary(h);
      await logIntakes(
        h,
      ).logItems(templateItems, day: GoalHarness.day, operationId: 'a');
    });
    addTearDown(
      () => tester.runAsync(() async {
        await locator<DiaryBloc>().close();
        await locator<CalendarDayBloc>().close();
        await h.dispose();
      }),
    );
    amountsAsked = [];
    final intake = IntakeEntity.fromIntakeDBO(h.db.intakeBox.values.first);
    await tester.pumpWidget(
      physiqueApp(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => unawaited(
                physiqueOSEditTodayMeal(
                  context,
                  intake,
                  onAmount: amountsAsked.add,
                ),
              ),
              child: const Text('food'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('food'));
    await settleStorage(tester);
  }

  testWidgets('a food of today is removed, and brought back', (tester) async {
    await open(tester);
    final before = h.eatenOn(GoalHarness.day);
    await tester.tapId('diary-edit-remove');
    await settleStorage(tester);
    expect(h.db.intakeBox, hasLength(templateItems.length - 1));
    expect(h.eatenOn(GoalHarness.day), lessThan(before));
    await tester.tap(find.text(_l10n.undo));
    await settleStorage(tester);
    expect(h.db.intakeBox, hasLength(templateItems.length));
    expect(h.eatenOn(GoalHarness.day), closeTo(before, 1e-6));
  });

  testWidgets('its amount is asked for by the page', (tester) async {
    await open(tester);
    await tester.tapId('diary-edit-amount');
    expect(amountsAsked, hasLength(1));
  });
}
