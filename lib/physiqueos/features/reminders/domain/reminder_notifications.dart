// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:opennutritracker/core/utils/notification_service.dart';
import 'package:opennutritracker/physiqueos/features/reminders/data/reminder_repository.dart';
import 'package:opennutritracker/physiqueos/features/reminders/domain/reminder.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';
import 'package:timezone/timezone.dart' as tz;

/// The daily notification of each reminder. It comes around its time: Android
/// may hold it back a little to save power.
class ReminderNotifications {
  /// Upstream's own are 0 and 1, the recap's is 7001.
  static const firstId = 7100;

  final ReminderRepository _repository;
  final NotificationService _notifications;
  final FlutterLocalNotificationsPlugin _plugin;
  final Set<int> _scheduled = {};

  ReminderNotifications(this._repository, this._notifications, this._plugin);

  /// False when the user does not allow notifications.
  Future<bool> allow() async {
    await _notifications.initialize();
    return _notifications.requestPermission();
  }

  /// Makes the phone's alarms those of the profile that is active now.
  Future<void> refresh(PhysiqueStrings l10n) async {
    final reminders = await _repository.getAll();
    // Nothing to set and nothing set: the plugin need not start.
    if (reminders.isEmpty && _scheduled.isEmpty) return;
    await _notifications.initialize();
    for (var slot = 0; slot < ReminderRepository.most; slot++) {
      await _plugin.cancel(id: firstId + slot);
    }
    _scheduled.clear();
    for (final reminder in reminders) {
      await _schedule(reminder, l10n);
    }
  }

  Future<void> _schedule(Reminder reminder, PhysiqueStrings l10n) async {
    final id = firstId + reminder.slot;
    await _plugin.zonedSchedule(
      id: id,
      title: reminder.text,
      body: l10n.reminderBody,
      scheduledDate: NotificationService.computeNextOccurrence(
        tz.TZDateTime.now(tz.local),
        reminder.minute ~/ 60,
        reminder.minute % 60,
      ),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'physiqueos_reminders',
          l10n.reminders,
          channelDescription: l10n.remindersHelp,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
    _scheduled.add(id);
  }
}
