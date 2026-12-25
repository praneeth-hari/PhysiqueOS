# PhysiqueOS privacy policy

Last updated: 25 December 2026

PhysiqueOS is a free, open-source app by Hari Praneeth. Ask questions on
[its issue page](https://github.com/praneeth-hari/PhysiqueOS/issues). That page
is public: do not write anything private there.

## In short

What you record stays on your phone, unless you turn on the backup to your own
Google Drive. PhysiqueOS has no server of ours, and works without signing in. It
sends something out only when you search for or scan a product, or use an
optional feature described below. There are no ads and no analytics.

## What is kept on your phone

- your profile: picture, birthday, sex, height, weight, activity level and goals;
- what you log: food, water, fasting, activities, workouts, steps, weight,
  notes, photos of food and of your progress, the meal pictures you keep and the reminders you write;
- your own foods, recipes, templates, targets, and whether you avoid dairy;
- settings, copies of products you looked up, and your music playlists;
- the address of your Google account, if you sign in for the backup.

This is kept in the app's private storage, encrypted with a key in the phone's
secure storage. Photos, and what the home screen widgets show (calories and
macros, water, and the names of your workouts), are in the app's private storage
without that extra encryption. If you place a widget, whoever sees your home
screen sees its figures. The app is excluded from Android's automatic cloud
backup.

Music is played from the files on your phone. The app reads their titles,
artists and lengths to list them, and sends nothing about them anywhere. A plan
you import from a PDF is read on your phone, and the file itself is not kept.

## What leaves your phone

**Open Food Facts** (openfoodfacts.org). When you search for food, the words you
typed and your language are sent. When you scan or open a packaged product, its
barcode is sent. Product pictures are loaded from their servers. As with any
website, they see your internet address, and the app's name, version and
platform. They are independent of us; see their privacy policy. The built-in
list of foods is searched on your phone.

**Backup to your own Google Drive**, only if you sign in with Google. The app then
saves a backup to your Drive, by itself when you leave the app, and when you ask
for it. The backup holds what is listed above, with your birthday, sex, height,
weight and goals, but without your name, your profile picture, your progress
photos, your AI keys and the address of your Google account. Your food and meal
pictures are in it only if you turn on "Meal pictures too". It goes straight from
your phone to Google over an encrypted connection; the file itself has no extra
encryption, so whoever can open your Drive can read it. We cannot.

The app asks Google only for access to the files it makes itself. It cannot see
anything else in your Drive. It uses this access, and the address of your account,
only to save, list and restore your backups and to show you which account you use.
Nothing from Google is given to anyone else, and none of it is used for
advertising. PhysiqueOS's use of information received from Google APIs adheres to
the [Google API Services User Data Policy](https://developers.google.com/terms/api-services-user-data-policy),
including the Limited Use requirements. Google keeps your files under its own
privacy policy.

**AI assistance** for logging food, only if you set it up with your own key or your own server.
The meal text or meal photo you submit is sent to the service you chose:
OpenAI, Anthropic, OpenRouter, or the server you entered. Your agreement with
that service applies. Progress photos are never sent. Your key is kept in the phone's secure storage.

**Speech input**, only when you use the microphone. Your phone's speech service
turns speech into text, and may do so on its maker's servers. PhysiqueOS keeps
only the text.

**Links and sharing.** Web links open in your browser. A backup or a meal goes
wherever you send it. **A backup file is not encrypted**, and holds everything
listed above except your profile details and AI keys. Your progress photos are
in it only if you turned that on. Keep it somewhere safe. A comparison of
progress photos is shared only after you confirm.

**Barcode scanning** happens on your phone with a Google component (ML Kit).
Google states that it may collect technical and performance data about the
component. Pictures are not sent.

**Crash reports** are not sent by this version, even with the setting on.

## Permissions

| Permission | For |
|---|---|
| Camera | scanning barcodes, taking photos |
| Microphone | speech input |
| Notifications, start after a restart | reminders, if you turn them on or add one |
| Music and audio (files, on Android 12 and older) | playing the songs on your phone, if you allow it in Music |
| Physical activity | counting steps with the phone, if you turn it on |
| Health Connect: exercise and calories burned | importing workouts, if you turn it on |
| Health Connect: steps | your day's steps, if you turn it on |
| Internet | the services above, and the backup |

Each can be refused or taken back in Android's settings; the rest of the app
keeps working.

## Health Connect

If you allow it, PhysiqueOS reads exercise sessions and calories burned, to add
workouts to your diary. They are kept on your phone and never used for
advertising. If you allow steps, it reads the day's step total, keeps it on your
phone and shows it on Today. Both are sent to no one, except to your own Google
Drive if you turn on the backup there. PhysiqueOS writes nothing to
Health Connect.

## Deleting your data

Settings can delete everything in the current profile. Your own foods, recipes,
activity templates and copies of products stay, because all profiles on the
phone share them; removing the app, or clearing its storage in Android's
settings, deletes those too. We cannot delete what Open Food Facts or an AI
service received; ask them.

Backups in your Google Drive stay there when you delete the data in the app, sign
out or remove the app. Delete the folder "PhysiqueOS" in your Drive to remove
them. You can take the app's access back in your
[Google account](https://myaccount.google.com/connections).

## Not medical advice

Calorie, dairy and other information can be wrong or incomplete. Do not rely on
PhysiqueOS for an allergy or a medical condition.

## Children

PhysiqueOS is made for adults, 18 and older.

## Your rights

Your data is on your own phone, so you see, correct, export and delete it in the
app, without asking us. We hold no copy. For what Open Food Facts or an AI
service received, ask them.

## Changes

A new version of this text appears on this page with a new date. Its
[history](https://github.com/praneeth-hari/PhysiqueOS/commits/main/docs/physiqueos/PRIVACY_POLICY.md)
shows every change.
