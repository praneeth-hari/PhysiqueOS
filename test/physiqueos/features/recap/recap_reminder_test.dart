// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/utils/notification_service.dart';
import 'package:opennutritracker/physiqueos/features/recap/domain/recap_reminder.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../../helpers/hive_test_setup.dart';
import '../targets/goal_harness.dart';

class _FakeNotifications extends Fake implements NotificationService {
  bool allows = true;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermission() async => allows;
}

class _FakePlugin extends Fake implements FlutterLocalNotificationsPlugin {
  /// By id.
  final scheduled = <int, tz.TZDateTime>{};

  @override
  Future<void> zonedSchedule({
    required int id,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails notificationDetails,
    required AndroidScheduleMode androidScheduleMode,
    String? title,
    String? body,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    expect(matchDateTimeComponents, DateTimeComponents.dayOfWeekAndTime);
    scheduled[id] = scheduledDate;
  }

  @override
  Future<void> cancel({required int id, String? tag}) async =>
      scheduled.remove(id);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final l10n = physiqueStringsFor(const Locale('en'));
  late GoalHarness h;
  late _FakeNotifications notifications;
  late _FakePlugin plugin;
  late RecapReminder reminder;

  setUpAll(() {
    registerHiveAdaptersOnce();
    tz.initializeTimeZones();
  });
  setUp(() async {
    h = await GoalHarness.create(physiqueOS: true);
    notifications = _FakeNotifications();
    plugin = _FakePlugin();
    reminder = RecapReminder(h.store, notifications, plugin);
  });
  tearDown(() => h.dispose());

  test('is off until the user turns it on, and one at most', () async {
    await reminder.refresh(l10n);
    expect(await reminder.isEnabled(), isFalse);
    expect(plugin.scheduled, isEmpty);

    expect(await reminder.enable(l10n), isTrue);
    await reminder.refresh(l10n);
    expect(await reminder.isEnabled(), isTrue);
    expect(plugin.scheduled, hasLength(1));
    // Upstream's reminder and fasting notification.
    expect(plugin.scheduled.keys, isNot(anyOf(contains(0), contains(1))));

    await reminder.disable();
    expect(await reminder.isEnabled(), isFalse);
    expect(plugin.scheduled, isEmpty);
  });

  test('stays off when notifications are not allowed', () async {
    notifications.allows = false;
    expect(await reminder.enable(l10n), isFalse);
    expect(await reminder.isEnabled(), isFalse);
    expect(plugin.scheduled, isEmpty);
  });

  test('is gone once the profile\'s data is', () async {
    await reminder.enable(l10n);
    await h.store.clearActiveProfile();
    await reminder.refresh(l10n);
    expect(plugin.scheduled, isEmpty);
  });

  test('comes on the next Sunday at seven, also after a clock change', () {
    final berlin = tz.getLocation('Europe/Berlin');
    tz.TZDateTime at(int day, int hour) =>
        tz.TZDateTime(berlin, 2026, 10, day, hour);
    for (final (now, next) in [
      (at(19, 0), at(25, 19)),
      (at(24, 23), at(25, 19)),
      (at(25, 18), at(25, 19)),
      (at(25, 19), tz.TZDateTime(berlin, 2026, 11, 1, 19)),
    ]) {
      expect(RecapReminder.nextSunday(now), next, reason: '$now');
    }
  });
}
