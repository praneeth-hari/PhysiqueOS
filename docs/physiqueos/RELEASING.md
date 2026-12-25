# Releasing on GitHub

A release is an APK on the
[releases page](https://github.com/praneeth-hari/PhysiqueOS/releases). Nothing
does it by itself: upstream's release jobs do not run in this repository (seam
C1 in [SEAMS.md](SEAMS.md)), and [upstream's guide](../RELEASING.md) is not
ours.

## The signing key

Android updates an app only when the new version is signed with the same key.
**Lose the key, and nobody can update.** Make it once, on the publisher's own
computer; `keytool` comes with Java and with Android Studio. It asks for a
password.

```bash
keytool -genkeypair -keystore physiqueos-release.jks -alias physiqueos -keyalg RSA -keysize 4096 -validity 10000
```

Keep the file and the password in two safe places. Never commit or send them.

Google knows the app by its key: after making the release key, add an Android
client with its SHA-1 to the Google project, or the
[backup to Drive](CLOUD_BACKUP.md#setting-it-up-at-google) stops working.

## Each release

1. The [phone tests](DEVICE_TESTS.md) pass, and `main` is green.
2. Raise the build number: Android refuses a lower one. Upstream owns `version:`
   in `pubspec.yaml`, so ours are given to the build. The first release is 1.0.0,
   build 70.

   ```bash
   dart run tool/physiqueos/exercises/fetch_exercises.dart
   ```

   ```bash
   flutter build apk --flavor full --release --target-platform android-arm64 --build-name 1.0.0 --build-number 70
   ```

3. Sign it with `apksigner`, from the Android SDK's `build-tools`. An APK signed
   with a test key can be signed again this way; the test signature is replaced.

   ```bash
   apksigner sign --ks physiqueos-release.jks --out PhysiqueOS-1.0.0.apk app-full-release.apk
   ```

   ```bash
   apksigner verify --print-certs PhysiqueOS-1.0.0.apk
   ```

4. Install it on a phone and open it.
5. Create the release with the tag `physiqueos-v1.0.0` on the commit it was built
   from, and attach the APK. That commit is the source the GPL asks for. `v*` tags
   are upstream's.

Test APKs have another key: whoever has one makes a backup, uninstalls it, and
then installs the release.

## Answers for Google Play

What the code supports. The declarant answers for them; check Play's wording
when filling in the forms. Reasons are in `docs/play-data-safety.md`, which is
about upstream's app (it also has a backend and crash reports).

| Data | Collected | Shared | Why |
|---|---|---|---|
| App activity: in-app search history | yes, required for search | yes | search words and barcodes go to Open Food Facts |
| App activity: other user-generated content | yes, optional | yes | meal text to the chosen AI service |
| Photos | yes, optional | yes | meal photo to the chosen AI service |
| Audio | check | check | speech goes to the phone's own service, not through the app |
| Health and fitness | check | no | only to the user's own Google Drive, if they sign in for the backup; nothing reaches us |
| Personal info: email address | no | no | of the Google account, to show it; stays on the phone |
| Crash logs, diagnostics | check | check | Sentry is off; ML Kit's own disclosure says what to declare for it |
| Location | no | no | no permission; nothing derives it |

- **Health apps declaration:** needed for `READ_EXERCISE`,
  `READ_TOTAL_CALORIES_BURNED` and `READ_STEPS`. A refused one has to be removed
  ([steps](STEPS.md#health-connect)).
- **Encrypted in transit:** every address above is HTTPS, except an AI server
  the user runs in their own network, which may be plain HTTP.
- **Account deletion:** there are no accounts of ours. Signing in with Google only
  opens the user's own Drive; the privacy policy says how to delete the backups.
