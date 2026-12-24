# Steps

Today's steps are on Today; tapping them shows the last 30 days, and lets the
user enter a day by hand. Steps never change the calorie goal: the user's
activity level already covers everyday walking.

A day keeps what each source says, and shows the best one with its name. They
are **never added up**, because each counts the same walking (plan AD-10):

1. entered by the user;
2. Health Connect;
3. the phone's step counter, labelled "Partial (phone sensor)".

Days are in the backup (`physiqueos/steps.json`). The phone's last counter
reading is not: it means nothing on another phone.

## The phone's step counter

Off until the user turns it on (Today says so), which asks for Android's "Physical activity"
permission (`ACTIVITY_RECOGNITION`, seam B3a). The sensor counts in hardware
since the last restart, but Android tells an app only while it is open. So
PhysiqueOS reads it at startup, on every resume and when the steps page opens,
and adds the difference to the day it reads it on. This makes it an estimate:

- steps between the last reading and a restart are missed;
- a restart is noticed only when the counter is lower than before;
- steps from late in the evening count for the next day if the app was not
  opened in between;
- after more than 24 hours without a reading, the steps in between are dropped,
  since they cannot be put on a day;
- turned off and on again within 24 hours, the steps in between are added too;
- people who share a phone through profiles each get what the phone counted
  since their own last reading.

Counting all day would need a foreground service with a permanent notification.
That is out of scope.

## Health Connect

The aggregated total for each of the user's days (today and yesterday, since
watches sync late), which counts nothing twice across apps.

`READ_STEPS` is in the manifest (seam B3b), and nothing is read until the user
taps "Read from Health Connect" on the steps page. On Android 14 and newer,
Health Connect also counts the phone's own steps once an app holds the
permission
([Google](https://developer.android.com/health-and-fitness/health-connect/features/steps)).

Google Play has to approve the permission for `com.praneethhari.physiqueos`
before a release there. Without approval, take out the manifest line, set
`healthConnectStepsDeclared` to false and restore the expected set in
`test/unit_test/health_connect_permissions_test.dart`.

A refused, failed or empty read leaves the other sources as they are. The
plugin's own permission check is not used: it can end the app when Health
Connect does not answer.

Upstream's workout import copes without its permissions: it checks them through
its own guarded channel, reports a refusal in Settings → Health sync, and does
not import (`test/unit_test/health_package_service_test.dart`). So its row
stays.

## To check on a phone

Not done yet; it cannot be tested without a device. On Android 12, 13, 14 and
15:

| Check | Result |
|---|---|
| Turning the counter on asks for the permission once; refusing leads to the settings | |
| Walk 100 steps with the app closed, open it: about 100 more | |
| Walk with the app in the background for an hour, then open it | |
| Restart the phone, walk, open the app: nothing negative, nothing doubled | |
| Turn the permission off in Android's settings, open Steps: it says so | |
| Leave the app closed overnight | |
| A phone without the sensor says so within a few seconds | |
