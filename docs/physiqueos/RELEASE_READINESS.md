# Release readiness

Audit of 22 December 2026.

**Verdict: ready for testing on phones, not ready for Google Play.** The code
has no open critical or high finding known to this audit. What blocks a release
is outside the code: no phone has run it, there is no privacy policy of our
own, no signing key, and Google has not approved the Health Connect use.

## 1. What was inspected

`praneeth-hari/PhysiqueOS`, branch `main` at `542a1559` (all of M0 to M8).
The fixes are on the branch `fix/release-audit`.

## 2. What was audited

- Read in full: most of `lib/physiqueos/`, its strings, Gradle files, manifest,
  startup (`main.dart`), export and import, crash-report and log setup,
  workflows other than the main one, `SEAMS.md`, `STEPS.md`.
- Searched, and read where something turned up: the rest of `lib/`, `test/`,
  `tool/`, the main workflow, the other documents.
- Measured: all 254 catalog foods; the release APK; reading a three-year
  history.
- Not reviewed line by line: upstream's own screens and tests; iOS.

## 3. Results by milestone

"Verified" means by code and automated tests. Nothing has been verified on a
phone.

| | Status | Result |
|---|---|---|
| M0 build and CI | FIXED | No secret in the tree or its history; no job can release upstream's app. Two more upstream-only workflows are now guarded |
| M1 identity | FIXED | Name, app ID, icons, no tip jar, no billing permission. Saved files still carried the old name. Privacy links are upstream's: see 15 |
| M2 shell and theme | FIXED | Tabs, narrow screens and double text size are tested. Two lists of switches that did nothing are hidden |
| M3 targets | FIXED | Calculations, day types and history hold. Marked future days were missing from backups |
| M4 food catalog | VERIFIED | No duplicates; energy agrees with macros; nothing invented. Gaps are in [CATALOG.md](CATALOG.md#known-gaps) |
| M5 dairy | FIXED | Common sweets and cheeses were "not known"; now recognised. Never claims a food is free of dairy |
| M6 templates | FIXED | A photo only a template showed was missing from backups |
| M7a workouts | VERIFIED | At most one diary activity per workout, also after a crash or a restore. Calories are an estimate from MET tables |
| M7b steps | PARTIAL | Logic is tested, the sensor is not. Health Connect steps are off and correctly absent from the app |
| M8 progress | VERIFIED | 7, 30 and 90 days from real data; empty and missing days handled. 780 workouts read in under 0.1 s on this server |

## 4 to 9. Issues found and fixed

Severity: P0 critical, P1 high, P2 medium, P3 low. The tests for 1 to 9 were
run against the old code and failed there; 1, 7 and 8 share one test.

| # | | Issue and cause | Fix | Test |
|---|---|---|---|---|
| 1 | P1 | **Backups lost the user's own foods.** Upstream exports only copies in logged meals, and says so only in a document | `custom_meals_backup.dart`, `physiqueos_locator.dart` | `full_backup_test.dart` |
| 2 | P1 | **A release build could stop at the splash screen** for users who allowed crash reports: Sentry throws on the placeholder address in `.env` before it starts the app | `crash_reporting_config.dart`, `main.dart` | `crash_reporting_config_test.dart` |
| 3 | P2 | **CSV export silently left out** targets, diet, templates, workouts, steps, water and fasting | the dialog says so: `export_import_dialog.dart` | `csv_backup_note_test.dart` |
| 4 | P2 | **A weight added in Weight history** did not reach Home, the profile or today's goal | `weight_history_screen.dart` | `weight_history_refresh_test.dart` |
| 5 | P2 | **Food database switches did nothing** without a backend | hidden in `settings_screen.dart` and onboarding | `settings_rows_test.dart` |
| 6 | P2 | **Dairy filter missed** cheesecake, gulab jamun, mishti doi, dairy whitener and others | `dairy_words.dart` | `dairy_words_test.dart` |
| 7 | P2 | **Days marked ahead** were not in the backup | `targets_backup.dart`, `target_repository.dart` | `full_backup_test.dart` |
| 8 | P3 | A photo only a template shows was not in the backup | `json_records.dart`, `meal_template_repository.dart` | `full_backup_test.dart` |
| 9 | P3 | Steps kept saying "on" after Android's permission was taken back | `steps_screen.dart` | `steps_screens_test.dart` |
| 10 | P3 | Steps after the evening's last look count for the next day, and the app did not say so | help text | none: text only |
| 11 | P3 | Saved files were named `opennutritracker-…` | three files, seam B8 | `export_import_bloc_failure_test.dart` |
| 12 | P3 | Upstream's issue and policy workflows ran on the fork | guards; `ci_checks.dart` | `ci_checks_test.dart` |
| 13 | P3 | Unused `xml` dependency; `SEAMS.md` described a removed file | removed; corrected | the PhysiqueOS checks |

Added without a bug: `full_backup_test.dart` fills every kind of data, restores
it on an empty installation, compares, imports again, and damages each file in
turn; and the Diet widgets on a narrow phone with double text size.

Two existing tests changed, both because what they pin was changed on purpose:
the file names in `export_import_bloc_failure_test.dart`, and the number of
guarded jobs in `ci_checks_test.dart`.

## 10 and 11. Checks and builds

Run on the final code, on Linux, on 22 December 2026:

| Command | Result |
|---|---|
| `flutter pub get --offline` | resolves; no version changed |
| `dart format --set-exit-if-changed` on PhysiqueOS's files | no change needed |
| `flutter analyze` | no issues |
| `flutter test`, everything, in two halves | 4,231 passed, 6 skipped, 0 failed |
| the same two files as `just test_dst`, in Berlin time | 12 passed |
| `dart run --no-enable-asserts tool/physiqueos/ci_checks.dart` | passed |
| the scripts of `just check_agents_md` and `just check_l10n` | passed |
| `git diff --check` | clean |
| `flutter build apk --flavor full --release` | built, 109.8 MB |
| `flutter build appbundle --flavor full --release` | built, 98.0 MB |
| `flutter build apk --flavor full --debug` | **failed**: Maven Central refused the download of `androidx.test:runner` (429, too many requests), which only debug builds need. Not a fault in the code as far as can be seen; CI built it on `542a1559` |

Four of the 6 skipped tests need a time zone with summer time; the Berlin run
covers those.

The release APK, signed with the **debug** key: app ID
`com.praneethhari.physiqueos`, 2.7.0 (69), Android 8.0 and up, target Android
16, about 110 MB for all processors (Google Play sends each phone only its
part), libraries ready for 16 KB pages. No billing, location, contacts or
`READ_STEPS` permission.

Not run: the integration tests on the changes. They need an emulator, which
only CI has; they last passed on `542a1559`. No APK has been installed.

## 12. Remaining technical debt

- If reading Home's data fails, Home shows its spinner for ever. No way to
  cause it was found; it needs an error state in upstream's `HomeBloc`.
- Ticking a set without repetitions is accepted and does not count; nothing
  says so.
- The profile (height, birthday, …) and app settings are not in the backup, by
  upstream's design. Onboarding asks again.
- The backup is not encrypted.
- Upstream's log prints scanned barcodes to Android's system log in release
  builds. Other apps cannot read it.
- The crash report switch still shows although nothing is sent.
- "Delete all data" keeps shared libraries and Open Food Facts copies, by
  upstream's design.
- Every open of Today reads all workouts and steps. Fine for years of use.
- `flutter_secure_storage` options are deprecated; changing them needs a
  careful migration, or users lose their data.
- PhysiqueOS's own strings are English only.
- Upstream's `docs/export-format.md` describes its own backup: the old file name,
  and not PhysiqueOS's files, which are in [SEAMS.md](SEAMS.md).

## 13. On a phone

[DEVICE_TESTS.md](DEVICE_TESTS.md): 35 tests with the expected result and what
counts as failure. Do 1 to 10 first.

## 14. What only the publisher can do

1. Run the phone tests.
2. Complete and publish the privacy policy
   ([draft](PRIVACY_POLICY_DRAFT.md)) and give its address for the app.
3. Decide on a contact address; Google Play requires one.
4. Create the upload key, keep a copy in a safe place, and put its details in
   `android/key.properties`. Neither may be committed; both are ignored by git.
5. Google Play Console: account, listing, screenshots, Data safety, Health apps
   declaration, content rating, target audience.
6. Decide the first version number (now upstream's 2.7.0, build 69).

## 15. Google Play blockers

| Blocker | Needs |
|---|---|
| The app's privacy links open upstream's policy | 14.2, then a one-file change |
| No upload key | 14.4 |
| Health apps declaration for exercise and calories burned | Google's approval, or removing the workout import |
| No store listing or answers to the forms | 14.5 |
| Never run on a phone | 14.1 |
| Possibly a closed test with testers first, for new personal accounts | check in the console |

## 16. Remaining actions, in order

1. Let CI pass on these changes, with its integration tests, and merge them.
2. Phone tests 1 to 10, then the rest.
3. Privacy policy published and linked.
4. Upload key; signed bundle.
5. Play forms and the health declaration; internal test track.
6. Error state for Home; feedback for sets without repetitions.
7. Fill the largest food gaps from a source with a suitable licence.
8. Steps from Health Connect, after Google approves `READ_STEPS`
   ([how](STEPS.md#health-connect)).
