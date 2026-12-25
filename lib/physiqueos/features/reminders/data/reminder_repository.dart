// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:collection/collection.dart';
import 'package:opennutritracker/physiqueos/core/backup/backup_contributor.dart';
import 'package:opennutritracker/physiqueos/core/store/json_records.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/reminders/domain/reminder.dart';

/// The active profile's reminders, and their place in its backup.
class ReminderRepository {
  /// More than fit a day, and the end of the notification numbers.
  static const most = 20;

  final JsonRecords<Reminder> _records;

  ReminderRepository(PhysiqueStore store)
    : _records = JsonRecords(
        store,
        prefix: 'reminder',
        fromJson: Reminder.fromJson,
        toJson: (reminder) => reminder.toJson(),
      );

  BackupContributor get backup =>
      RecordsBackupContributor('physiqueos/reminders.json', [_records]);

  /// In the order of the day.
  Future<List<Reminder>> getAll() async =>
      (await _records.getAll()).values.sorted((a, b) {
        final byTime = a.minute.compareTo(b.minute);
        return byTime != 0 ? byTime : a.id.compareTo(b.id);
      });

  /// Null when there are [most] already.
  Future<Reminder?> add(String text, int minute) async {
    final taken = {for (final reminder in await getAll()) reminder.slot};
    final slot = Iterable<int>.generate(
      most,
    ).firstWhereOrNull((slot) => !taken.contains(slot));
    if (slot == null) return null;
    final reminder = Reminder(
      // Two made in the same moment must not share it.
      id: '${DateTime.now().microsecondsSinceEpoch}-$slot',
      text: text,
      minute: minute,
      slot: slot,
    );
    await save(reminder);
    return reminder;
  }

  Future<void> save(Reminder reminder) =>
      _records.put(reminder.id, reminder).orThrow;

  Future<void> delete(Reminder reminder) =>
      _records.delete(reminder.id).orThrow;
}
