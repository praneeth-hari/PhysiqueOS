# Backup in Google Drive

You → **Google backup**. Signing in with Google is optional. It gives the app
access to the files it makes in the user's own Google Drive, and nothing else
there (the scope `drive.file`). There is no account and no server of ours.

## What it does

- **By itself:** when the user leaves the app, if anything changed and the last
  backup is 15 minutes old. If that did not get through, the next start of the
  app makes up for it once the last backup is a day old. With meal pictures it
  saves once a day.
- **Files:** one zip a day in the folder `PhysiqueOS`, for the last 7 days. It is
  the app's own JSON backup, so it can also be downloaded there and imported in
  You → Backup and privacy.
- **In it:** everything the JSON backup has, and the profile (birthday, sex,
  height, weight, goals, units), which is only restored where there is none.
- **Never in it:** progress photos, the name and picture of the profile, AI keys.
  Meal pictures only with the switch "Meal pictures too".
- **A fresh installation cannot replace older backups.** Each profile of each
  installation marks its files, and only writes and deletes its own. Deleting all
  data starts a new mark too.
- **Restore:** on the backup page, and on the first page of the setup. It adds to
  what is on the phone, like the import.

The code is in `lib/physiqueos/features/cloud_backup/`.

## Setting it up at Google

Once per app, by its publisher, with their own Google account. It is free, and
needs no payment card. Until it is done, signing in ends with "Google does not
know this app yet" or closes again.

There is **no key or client ID in the code**: Google knows an Android app by its
package name and the certificate it is signed with.

1. Open [console.cloud.google.com](https://console.cloud.google.com), sign in, and
   make a new project, such as `PhysiqueOS`.
2. Open the
   [Google Drive API](https://console.cloud.google.com/apis/library/drive.googleapis.com)
   and press **Enable**.
3. Open [Google Auth Platform](https://console.cloud.google.com/auth/overview) and
   press **Get started**. App name `PhysiqueOS`, a support email, audience
   **External**, a contact email. The support email is shown to everyone who signs
   in.
4. Under **Audience**, press **Publish app**, so it says "In production". Left on
   "Testing", only listed people can sign in, and Google asks them again every 7
   days.
5. Under **Clients**, press **Create client**:
   - Application type: **Android**
   - Package name: `com.praneethhari.physiqueos`
   - SHA-1: the fingerprint of the certificate the APK is signed with:

     ```bash
     apksigner verify --print-certs PhysiqueOS.apk
     ```

6. Wait: Google says it can take 5 minutes to a few hours.

Every certificate needs its own Android client in the **same project**: one for
the test key, and one for the release key. Backups made with one are then seen by
the other, because access belongs to the project. A build for another package name
(`develop`) needs its own too.

`drive.file` is not a sensitive scope, so Google does not have to review the app.

## If it does not work

| The app says | Look at |
|---|---|
| Google does not know this app yet | steps 2 and 5: the Drive API, the package name, the SHA-1 |
| Signing in with Google was not finished | the window was closed, or step 5 is wrong or too new |
| Google wants you to sign in again | access was taken back, or the app is still on "Testing" |
