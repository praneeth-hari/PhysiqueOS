// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/features/reminders/data/reminder_repository.dart';
import 'package:opennutritracker/physiqueos/features/reminders/domain/reminder.dart';
import 'package:opennutritracker/physiqueos/features/reminders/presentation/reminders_card.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

import '../../../helpers/hive_test_setup.dart';
import '../../physique_app.dart';
import '../targets/goal_harness.dart';

final _l10n = physiqueStringsFor(const Locale('en'));

void main() {
  late GoalHarness h;
  late ReminderRepository reminders;

  setUpAll(registerHiveAdaptersOnce);

  Future<void> show(WidgetTester tester) async {
    await tester.runAsync(() async {
      h = await GoalHarness.create(physiqueOS: true);
      h.registerForScreens();
      reminders = ReminderRepository(h.store);
      locator.registerSingleton(reminders);
      final chia = (await reminders.add('Soak chia', 21 * 60))!;
      await reminders.save(chia.done(GoalHarness.day));
      await reminders.add('Stretch', 8 * 60);
    });
    addTearDown(() => tester.runAsync(h.dispose));
    await tester.pumpWidget(
      physiqueApp(
        const Scaffold(body: SingleChildScrollView(child: RemindersCard())),
      ),
    );
    await settleStorage(tester);
  }

  Future<List<Reminder>> stored(WidgetTester tester) async =>
      (await tester.runAsync(reminders.getAll))!;

  testWidgets('a reminder can be reworded, and keeps its tick and number', (
    tester,
  ) async {
    await show(tester);
    final before = (await stored(tester)).last;
    await tester.tapId('home-reminder-edit-2');
    expect(find.text(_l10n.reminderEdit), findsOneWidget);
    await tester.enterId('reminder-text', 'Soak chia seeds');
    await tester.tapId('reminder-save');
    expect(find.text('Soak chia seeds'), findsOneWidget);
    final after = (await stored(tester)).last;
    expect(after.toJson(), {...before.toJson(), 'text': 'Soak chia seeds'});
  });

  testWidgets('a deleted reminder can be brought back', (tester) async {
    await show(tester);
    final before = (await stored(tester)).last.toJson();
    await tester.tapId('home-reminder-delete-2');
    expect(await stored(tester), hasLength(1));
    expect(find.text(_l10n.removed('Soak chia')), findsOneWidget);
    await tester.tap(find.text(_l10n.undo));
    await settleStorage(tester);
    expect((await stored(tester)).last.toJson(), before);
    expect(find.text('Soak chia'), findsOneWidget);
  });
}
