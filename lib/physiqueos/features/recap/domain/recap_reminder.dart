// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:meta/meta.dart';
import 'package:opennutritracker/core/utils/notification_service.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';
import 'package:timezone/timezone.dart' as tz;

/// The notification on Sunday evening that the week's recap is ready. Off until
/// the user turns it on, per profile.
class RecapReminder {
  static const hour = 19;

  // Upstream's own are 0 and 1.
  static const _notificationId = 7001;
  static const _key = 'recap-reminder';

  final PhysiqueStore _store;
  final NotificationService _notifications;
  final FlutterLocalNotificationsPlugin _plugin;
  bool _scheduled = false;

  RecapReminder(this._store, this._notifications, this._plugin);

  Future<bool> isEnabled() async =>
      await _store.run((boxes) async => boxes.profile.get(_key) == 'on') ??
      false;

  /// Returns false, having changed nothing, when the user does not allow
  /// notifications.
  Future<bool> enable(PhysiqueStrings l10n) async {
    await _notifications.initialize();
    if (!await _notifications.requestPermission()) return false;
    await _schedule(l10n);
    await _store.run((boxes) => boxes.profile.put(_key, 'on'));
    return true;
  }

  Future<void> disable() async {
    await _cancel();
    await _store.run((boxes) => boxes.profile.delete(_key));
  }

  /// For the profile that is active now, in the language used now.
  Future<void> refresh(PhysiqueStrings l10n) async {
    if (await isEnabled()) {
      await _schedule(l10n);
    } else if (_scheduled) {
      await _cancel();
    }
  }

  Future<void> _cancel() async {
    await _notifications.initialize();
    await _plugin.cancel(id: _notificationId);
    _scheduled = false;
  }

  /// Replaces the one that is scheduled.
  Future<void> _schedule(PhysiqueStrings l10n) async {
    await _notifications.initialize();
    await _plugin.zonedSchedule(
      id: _notificationId,
      title: l10n.recapReady,
      body: l10n.recapReadyHint,
      scheduledDate: nextSunday(tz.TZDateTime.now(tz.local)),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'weekly_recap',
          l10n.recap,
          channelDescription: l10n.recapReminder,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
    _scheduled = true;
  }

  /// The next Sunday at [hour] after [now], by the calendar, so a clock change
  /// in between does not move it.
  @visibleForTesting
  static tz.TZDateTime nextSunday(tz.TZDateTime now) {
    tz.TZDateTime at(int days) =>
        tz.TZDateTime(now.location, now.year, now.month, now.day + days, hour);
    final days = DateTime.sunday - now.weekday;
    return at(days).isAfter(now) ? at(days) : at(days + 7);
  }
}
