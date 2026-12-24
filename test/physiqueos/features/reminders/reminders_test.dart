// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/physiqueos/features/reminders/data/reminder_repository.dart';
import 'package:opennutritracker/physiqueos/features/reminders/domain/reminder.dart';

import '../../memory_store.dart';

void main() {
  test('a reminder reads back as it was stored', () {
    final reminder = const Reminder(
      id: 'a',
      text: 'Soak chia seeds',
      minute: 21 * 60,
      slot: 3,
    ).done(DateTime(2026, 10, 14));
    final read = Reminder.fromJson('a', reminder.toJson());
    expect(read.toJson(), reminder.toJson());
    expect(read.isDoneOn(DateTime(2026, 10, 14)), isTrue);
    expect(read.isDoneOn(DateTime(2026, 10, 15)), isFalse);
    expect(
      () => Reminder.fromJson('b', {'text': 'x', 'minute': 1440, 'slot': 0}),
      throwsFormatException,
    );
  });

  test(
    'reminders come by time, each with a free number, up to a limit',
    () async {
      final repository = ReminderRepository(MemoryHive().store);
      final late = (await repository.add('Late', 1300))!;
      final early = (await repository.add('Early', 60))!;
      expect((await repository.getAll()).map((r) => r.text), ['Early', 'Late']);
      expect({late.slot, early.slot}, {0, 1});

      await repository.delete(late);
      expect((await repository.add('Next', 600))!.slot, 0);
      for (var i = 2; i < ReminderRepository.most; i++) {
        await repository.add('$i', i);
      }
      expect(await repository.add('One too many', 1), isNull);
    },
  );
}
