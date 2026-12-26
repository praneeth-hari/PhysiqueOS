# PhysiqueOS seams

A seam is a marked change to an **upstream** OpenNutriTracker file. Each one is
tagged in the file with a comment, `// PhysiqueOS seam: <ID>` in Dart or
`# PhysiqueOS seam: <ID>` in YAML (one comment may list several IDs, for
example `S1, S6, S10`). Everything else PhysiqueOS adds lives in its own files
under `lib/physiqueos/`, `test/physiqueos/`, `tool/physiqueos/`,
`assets/physiqueos/` and `docs/physiqueos/`, which upstream never touches.

`tool/physiqueos/ci_checks.dart` (run in `linux-checks`) reads the table below
and fails when:

- a marker names an ID that is not listed, or that is still `planned`;
- a marker sits in a file that is not listed for its ID;
- an `active` seam has no marker in one of its listed files.

When syncing with upstream (plan §9), walk this table: every `active` row is a
place where an upstream change can conflict with PhysiqueOS.

## Seam table

Only the `ID`, `Status` and `Files` columns are read by the checker. `Files` is
a comma-separated list of repository paths in backticks.

| ID | Status | Files | Change | Milestone |
|---|---|---|---|---|
| S1 | active | `lib/core/utils/locator.dart` | `await registerPhysiqueOS(...)` after the last upstream registration (`HealthService`) and before `ensureConfigInitialized`; the import block's last lines | M0b |
| S2 | active | `lib/core/presentation/main_screen.dart` | the page list, app-bar list and nav items come from `physiqueOSShellTabs(context)` (`lib/physiqueos/features/shell/`) instead of hard-coded lists; the notch gap sits after `shellTabsLeftOfFab(n)` tabs; nav labels get `maxLines: 1` and an ellipsis. Upstream's four tabs are unchanged (`nav-home`, `nav-diary`, `nav-trends`, `nav-you`); M7a adds Gym (`nav-gym`) between Diary and Trends, and a `flex` per item (`shellTabFlex`) that keeps the gap centred with an odd number of tabs. See [WORKOUTS.md](WORKOUTS.md). Where `PhysiqueStore` is registered the pages are shown in `PhysiqueShell` (`physique_shell.dart`): a large title per page in place of the app bars, and a floating bar with the tabs and the Add button (`fab-add-item`) beside it in place of upstream's bar; upstream's own tests keep upstream's. New tabs are added by the module that owns them, never as placeholders | M2 / M7a |
| S3 | active | `lib/features/home/home_page.dart`, `lib/core/presentation/widgets/intake_card.dart` | `...physiqueOSTodayTop(context)` first in the list: the greeting and the day's or the running workout (`today_top.dart`); `CaloriesCard` in place of `DashboardWidget`, with the same numbers; `TodayTiles` (`today_tiles.dart`) with the day's water in place of the water chip, and the steps (M7b), hidden with upstream's activity tracking; the weight chip below them. Then `...physiqueOSTodayCards(context)` between the calories and the empty-day hint (`lib/physiqueos/features/home/physiqueos_today_cards.dart`). M3 adds the day type card (`lib/physiqueos/features/targets/presentation/day_type_card.dart`), which takes no space until the user has targets to choose between; M8 adds the last week, shown once there is something to report ([PROGRESS.md](PROGRESS.md)); the meal ideas add what is left to eat ([DIET.md](DIET.md)); while the profile has no name, a card asks for the one to greet with (`name_card.dart`). The names of the logged foods have one size (`intake_card.dart`). A tap on a logged food opens the Diary's edit sheet (`edit_day_meal.dart`), which can also remove it. Every other upstream card stays | M2 / M3 / M7a / M7b / M8 |
| S4 | active | `lib/features/settings/settings_screen.dart`, `lib/features/onboarding/presentation/widgets/onboarding_other_options_page_body.dart` | guarded settings rows: `PhysiqueOSSettingsRows` (`lib/physiqueos/features/settings/physiqueos_settings_rows.dart`, registered by `registerPhysiqueOS`) decides which upstream rows show; without it every row shows, so upstream's tests run unchanged. M1 hides the Support row (the tip jar, and rating, sharing and translating upstream's app). The food database switches, here and in onboarding, are hidden while there is no backend (S10), because the offline catalog ignores them. The theme row in Settings and the light or dark choice in onboarding are hidden, because the app is always dark (S9); the accent colour stays. M3 wraps the Goals rows in `physiqueOSGoalTiles` (`lib/physiqueos/features/targets/presentation/targets_settings_tiles.dart`): it adds the Targets row (and Diet in M5), and the kcal-adjustment and macro-split rows open Targets once no day uses them | M1 / M3 |
| S5 | active | `lib/features/settings/presentation/widgets/kcal_goal_info_screen.dart` | `TargetsGoalInfo` around the screen's body (`lib/physiqueos/features/targets/presentation/targets_goal_info.dart`): explains today's goal from the user's own targets, and shows upstream's explanation while they have none and in onboarding. The wrapped code keeps upstream's indentation | M3 |
| S6 | active | `lib/features/settings/domain/usecase/export_data_usecase.dart`, `lib/features/settings/domain/usecase/import_data_usecase.dart`, `lib/core/utils/locator.dart`, `lib/features/settings/presentation/widgets/export_import_dialog.dart` | optional `backupContributors` parameter; export adds their files inside the JSON branch; import validates them with the rest before any write and runs their writes inside upstream's import lock; the locator passes the registered contributors (water, fasting and the user's own foods,  targets in M3, diet in M5, meal templates in M6, workouts in M7a, steps in M7b). The export dialog says what CSV leaves out | M0b |
| S7 | active | `lib/features/add_meal/presentation/widgets/meal_item_card.dart`, `lib/features/add_meal/presentation/add_meal_screen.dart`, `lib/features/meal_detail/meal_detail_screen.dart`, `lib/features/meal_detail/presentation/widgets/meal_detail_macro_nutrients.dart` | `DietBadge` under a food's source line; `DietFilterChip` and `DietFilterNote` with the source chips, and `DietFiltered` around each result; `DietDetailCard` above the source button (`lib/physiqueos/features/diet/presentation/diet_widgets.dart`). All of them take no space until the user turns on avoiding dairy, or where PhysiqueOS is not registered. See [DIET.md](DIET.md); the food page's three macros stay beside each other with large text (`meal_detail_macro_nutrients.dart`) | M5 |
| S8 | active | `lib/core/presentation/widgets/add_item_bottom_sheet.dart`, `lib/features/add_meal/presentation/add_meal_screen.dart`, `lib/features/add_meal/presentation/widgets/meal_search_bar.dart` | the Add sheet (`lib/physiqueos/features/add_sheet/`): `AddSheet` in place of upstream's list, with every entry of it, meal templates, the scanner, water and workouts. Its search opens upstream's page with the keyboard up (`startsSearch`, `autofocus`). Upstream's sheet is unchanged where PhysiqueOS is not registered. See [MEAL_TEMPLATES.md](MEAL_TEMPLATES.md) | M6, design |
| S9 | active | `lib/core/styles/app_palette.dart`, `lib/core/styles/app_theme.dart`, `lib/core/presentation/widgets/app_card.dart`, `lib/main.dart`, `test/unit_test/app_palette_on_accent_contrast_test.dart` | the app is always dark: `main.dart` pins `ThemeMode.dark`, whatever was saved. `AppPalette.dark` points at `physiqueOSDarkPalette` (`lib/physiqueos/core/theme/physique_theme.dart`); `AppPalette.light` is upstream's own and unused. `AppCard` gets a quiet light from above (`cardLight`), which a shadow cannot give on black. Moved here from `lib/main.dart` because 65 call sites read the static palettes directly by brightness, so a wrapper in `main.dart` would leave them on upstream's neutrals. Material You and a saved accent still replace only the accent through `withAccent`; the brand is the default. `buildAppTheme` passes its text theme through `physiqueTextTheme` (`physique_look.dart`) for the Inter font, and its result through `physiqueThemeData` for the look of iPhones; `main.dart` sets `PhysiqueScrollBehavior`, and `PhysiquePageGround` behind every page. **Upstream-test exception:** the pinned default `onAccent` colour of `AppPalette.dark` in `app_palette_on_accent_contrast_test.dart`'s "hand-tuned default palettes keep their onAccent", nothing else | M2 |
| S10 | active | `lib/core/utils/locator.dart` | `if (supabaseConfigured) { ... }` around upstream's `Supabase.initialize` and `SupabaseClient` registration, using `isSupabaseConfigured(Env.supabaseProjectUrl, Env.supabaseProjectAnonKey)` | M0b |
| S11 | active | `lib/main.dart` | starts Sentry only when `isCrashReportingConfigured(Env.sentryDns)` (`lib/physiqueos/core/config/crash_reporting_config.dart`): Sentry throws on a placeholder address before it runs the app, so a release build would stop at the splash screen for a user who agreed to crash reports | audit |
| S12 | active | `lib/features/profile/presentation/weight_history_screen.dart` | a weight added there goes through `ProfileBloc.updateUser`, as after the other weight dialogs, so Home, the profile and today's goal follow; a tap on an entry changes its weight, and a deleted one can be brought back, as can one that a moved reading takes the place of; taking away today's reading puts the profile back to the one before it. Meant to be offered upstream | audit |
| S13 | active | `lib/main.dart`, `android/app/src/main/kotlin/com/opennutritracker/ont/opennutritracker/MainActivity.kt` | app sounds. `PhysiqueBinding` (`lib/physiqueos/core/sound/`) instead of `WidgetsFlutterBinding`: it answers Flutter's request for the phone's click, which every Material control makes when tapped, with the app's own tap sound. `PhysiqueSounds.attach` plays the sounds; its file and `res/raw/physiqueos_*.wav` (made by `tool/physiqueos/sounds/make_sounds.py`) are PhysiqueOS's own. Off in Settings → Display (S4) restores upstream's behaviour | after M8 |
| S14 | active | `lib/core/domain/entity/user_weight_goal_entity.dart`, `lib/features/profile/presentation/widgets/set_goal_dialog.dart`, `lib/features/profile/profile_page.dart`, `lib/features/onboarding/presentation/widgets/onboarding_goal_page_body.dart`, `lib/features/onboarding/onboarding_screen.dart`, `lib/features/onboarding/presentation/bloc/onboarding_bloc.dart` | body recomposition as a fourth goal ([RECOMPOSITION.md](RECOMPOSITION.md)). Stored as upstream's "maintain weight" plus a mark of PhysiqueOS's own, so no upstream enum, data class or calculation changes. The seams add the choice to the goal dialog and onboarding, show its name, and give onboarding's overview its macros | after M8 |
| S15 | active | `android/app/build.gradle`, `android/app/src/main/AndroidManifest.xml`, `android/app/src/main/kotlin/com/opennutritracker/ont/opennutritracker/MainActivity.kt` | music from the phone (`lib/physiqueos/features/music/`). AndroidX Media3 (Apache-2.0) plays it in `PhysiqueMusicService`, not exported, so it goes on while the phone is locked; `PhysiqueMusic` lists the songs and passes commands on. Permissions: reading audio files (asked for in Music, never before), and a media foreground service. A release on Google Play has to declare that service in the Play Console. Playlists hold this phone's song numbers, so they are per profile and not in a backup | new design |
| S16 | active | `lib/features/diary/diary_page.dart`, `lib/features/diary/presentation/widgets/day_info_widget.dart`, `lib/features/diary/presentation/bloc/calendar_day_bloc.dart` | the Diary (`lib/physiqueos/features/diary/`). `physiqueOSDiaryHeader` shows the week and opens upstream's calendar on demand; `DiaryDay` shows the day against its goals and its foods in the order of the imported meal plan, and upstream's lists by meal, activities and nutrients under Details; `keepsDiaryWhileLoading` keeps the page while it reads again, so it does not jump to its top; `CalendarDayBloc.shownDay` tells the scan button the day. Upstream's page is unchanged where PhysiqueOS is not registered | design |
| S17 | active | `lib/features/trends/presentation/trends_page.dart` | Trends (`lib/physiqueos/features/trends/`). `physiqueOSTrends` puts the training days, weeks in a row, workouts, the way to the target weight and the best sets above upstream's cards; `physiqueOSRange` shows upstream's choice of days as on an iPhone; `keepsTrendsWhileLoading` keeps the page while it reads again; `trendsWaterColor` and `physiqueBold` give upstream's cards our blue and calm numbers. Upstream's page is unchanged where PhysiqueOS is not registered | design |
| S18 | active | `lib/features/profile/profile_page.dart`, `lib/features/profile/presentation/widgets/bmi_overview.dart`, `lib/features/settings/settings_screen.dart`, `lib/features/settings/presentation/widgets/settings_rows.dart`, `lib/core/presentation/widgets/section_group.dart`, `lib/features/add_meal/presentation/widgets/meal_item_card.dart` | You (`lib/physiqueos/features/you/`). The tab shows `YouPage`; its first row opens upstream's profile (`showsDetails`), without the settings below it, which `YouPage` leads to. `SettingsPart` limits upstream's settings to a few groups, found by their headers. `keepsYouWhileLoading` keeps the page while it reads again, and `physiqueBold` gives upstream's titles our calm weight. Upstream's page is unchanged where PhysiqueOS is not registered | design |
| S19 | active | `lib/features/home/home_page.dart`, `lib/features/profile/profile_page.dart`, `lib/main.dart` | no fasting timer: the chip on Today, the row in the profile and the page's route are left out. Upstream's code for it stays, so a sync does not conflict, and so do the sessions a user already has: they are still in the backup (S6) and go with "delete all data" | after M8 |
| S20 | active | `lib/features/onboarding/presentation/onboarding_intro_page_body.dart` | `RestoreOnSetup` (`lib/physiqueos/features/cloud_backup/`) on the first page of the setup: signs in with Google and restores a backup from the user's Drive, which answers the setup's questions too. Nothing where PhysiqueOS is not registered | after M8 |
| S21 | active | `android/app/src/main/kotlin/com/opennutritracker/ont/opennutritracker/CalorieWidgetProvider.kt`, `android/app/src/main/AndroidManifest.xml` | the widgets on the phone's home screen (`lib/physiqueos/features/home_widgets/`, `PhysiqueWidget*.kt`): calories, water, workout, and all of them in one. Upstream's calorie widget keeps its component name, so one that is already placed stays, and hands its drawing to `PhysiqueWidgets`; `WidgetView.kt` is unused. `PhysiqueCalorieWidgetStore` updates ours whenever upstream updates its own. The pictures in the phone's list of widgets (`res/drawable-nodpi/physique_widget_preview_*.png`) are drawn by `PhysiqueWidgetArt.kt` too | after M8 |
| S22 | active | `lib/features/profile/presentation/screens/profile_editor_screen.dart`, `lib/features/recipes/presentation/screens/recipe_builder_screen.dart`, `lib/features/edit_meal/presentation/edit_meal_screen.dart`, `lib/features/activity_detail/presentation/widget/activity_detail_bottom_sheet.dart`, `lib/core/presentation/widgets/edit_dialog.dart` | nothing is lost by leaving, and nothing stays that cannot be removed: the stored picture of a profile, a recipe or a food changes with Save only (`PictureDraft`), the profile and the food editor ask before what was entered is lost (`AskBeforeLeaving`), a recipe that was copied can get a picture, a saved activity can be deleted, and an amount has to be a number above 0. Meant to be offered upstream | after M8 |
| S23 | active | `lib/features/add_meal/presentation/log_tray.dart`, `lib/features/meal_detail/meal_detail_screen.dart` | with imperial food units, a food not known to be solid or liquid starts at 100 g/ml, not at 1, which was one gram. Behind the + and on the food's page. Meant to be offered upstream | after M8 |
| S24 | active | `lib/core/domain/entity/config_entity.dart`, `test/unit_test/water_goal_seed_test.dart` | the daily water goal starts at 4000 ml for the male reference, not 1900. A goal the user saved stays; the female and averaged figures are upstream's | after M8 |
| S25 | active | `test/unit_test/ai_architecture_doc_test.dart`, `test/unit_test/ai_l10n_parity_test.dart` | the front-page README is PhysiqueOS's only. Upstream's is `docs/UPSTREAM_README.md`, `docs/ai-architecture.md` links to it there, and these tests read it there. **Upstream-test exception:** the path of that file, nothing else | after M8 |
| B1 | active | `android/app/build.gradle` | `applicationId` → `com.praneethhari.physiqueos` (develop: `….develop` through upstream's suffix), so PhysiqueOS installs alongside OpenNutriTracker. `namespace`, the Kotlin package and the manifests' `package` stay upstream's (plan D1, R1). Release signing already reads `key.properties` | M1 |
| B3a | active | `android/app/src/main/AndroidManifest.xml`, `test/unit_test/health_connect_permissions_test.dart` | removes the Play `BILLING` permission the billing library merges in (`tools:node="remove"`); adds `ACTIVITY_RECOGNITION` for the phone's step counter, and Health Connect's `READ_STEPS`, with `test/unit_test/health_connect_permissions_test.dart` expecting it (M7b, [STEPS.md](STEPS.md); **upstream-test exception**, that expected set only) | M1 / M7b |
| B4 | active | `android/app/src/main/res/values/strings.xml`, `android/app/src/main/res/values/styles.xml`, `android/app/src/develop/res/values/strings.xml`, `android/app/src/main/AndroidManifest.xml`, `android/app/src/main/res/values-v31/styles.xml`, `android/app/src/main/res/values-night-v31/styles.xml`, `android/app/src/main/res/values/colors.xml`, `android/app/src/main/res/values-night/colors.xml`, `lib/core/presentation/splash_screen.dart`, `lib/core/presentation/widgets/home_appbar.dart`, `lib/core/presentation/widgets/app_banner_version.dart`, `lib/features/settings/settings_screen.dart` | app name: "PhysiqueOS", and "PhysiqueOS Develop" for the develop flavor; the launcher icon (`@mipmap/ic_launcher_physiqueos`) and the Android 12+ splash icon, both drawn from the "P" symbol (see `BRAND.md`); a black window behind the app also on a light phone, because the app is always dark (S9); in the app, the Flutter splash mark and the logo in the home app bar, the version banner and the About dialog (`lib/physiqueos/core/brand/physiqueos_logo.dart`); the developer's name on the splash, the banner and the About dialog, the last two with the credit to OpenNutriTracker (`app_credits.dart`); six lights that burst into the "P", then a greeting by the active profile's name while the splash plays (`splash_greeting.dart`), on black as the system splash before it; it takes 4 s where upstream's takes 1.7, and a tap skips it. Upstream's icon files and `flutter_launcher_icons` config stay, unused | M1 |
| B5 | active | `lib/core/utils/app_const.dart`, `lib/features/settings/settings_screen.dart`, `.github/ISSUE_TEMPLATE/bug_report.yml`, `.github/ISSUE_TEMPLATE/config.yml`, `.github/ISSUE_TEMPLATE/question.yml`, `.github/ISSUE_TEMPLATE/feature_request.yml`, `test/features/settings/presentation/support/support_screen_test.dart` | `userAgentAppName` → "PhysiqueOS"; `sourceCodeUrl` → the fork (`newIssueUrl` and `contributingUrl` derive from it); "Report Error" opens `newIssueUrl` through `openUrlOrShowError`, not a `mailto:` (`reportErrorEmail` is removed; PhysiqueOS has no support address); the bug-report template is branded and warns that issues are public; the question and feature-request templates get the same branding, public-issue warning and required checkbox; the issue-chooser `config.yml` drops upstream's privacy-policy and Discussions links (the Open Food Facts link stays). **Upstream-test exception:** the three source, issues and contributing URLs in `support_screen_test.dart`'s "each row opens its target", nothing else. **Unchanged (AD-12):** `playStoreUrl`, `appStoreUrl`, `translateUrl` and the calculations-wiki URL | M1 |
| B6 | active | `integration_test/app_boot_test.dart` | the app's text says "PhysiqueOS": `tool/physiqueos/rebrand_arb.dart` replaces "OpenNutriTracker" in every user-facing string (top-level values, not `@` metadata) of every `lib/l10n/intl_*.arb`. ARB files hold no comments, so they carry no marker; instead `test/physiqueos/l10n/rebrand_arb_test.dart` fails while any string still has the old name. Re-run the script, then `just gen_l10n`, after every upstream sync. PhysiqueOS has no Weblate project, so editing every language is safe here. **Upstream-test exception:** the English `appDescription` copy pinned in `app_boot_test.dart`. **Unchanged:** file names and identifiers (`opennutritracker-export.zip`, the sample files, method channels, the iOS app group) | M1 |
| B7 | active | `pubspec.yaml` | PhysiqueOS asset declarations (the offline catalog, the exercise pictures, the muscle map's body pictures, the photos, the Inter font) and the local `physiqueos_l10n` package (M3), the catalog builder's `crypto` dev dependency (M4), `pedometer` and `permission_handler` for the phone's step counter (M7b), `dart_pdf_reader` for importing a plan, `google_sign_in_android` and its platform interface for the backup to Google Drive; later, new dependencies. Never `version:` | M0b+ |
| B8 | active | `lib/features/settings/presentation/bloc/export_import_bloc.dart`, `lib/features/settings/domain/usecase/download_sample_json_usecase.dart`, `lib/features/settings/domain/usecase/download_sample_csv_usecase.dart`, `test/unit_test/export_import_bloc_failure_test.dart` | the names of files the user saves start with `physiqueos-`. Import takes a zip of any name. **Upstream-test exception:** the two file names expected in `export_import_bloc_failure_test.dart`, nothing else | audit |
| B9 | active | `lib/core/utils/url_const.dart`, `test/unit_test/privacy_policy_url_test.dart` | the privacy policy the app opens is PhysiqueOS's own ([PRIVACY_POLICY.md](PRIVACY_POLICY.md)), in English for every language. **Upstream-test exception:** the two tests in `privacy_policy_url_test.dart` that want a German document of its own, nothing else | first release |
| C1 | active | `.github/workflows/default_workflow.yml`, `.github/workflows/play-screenshots.yml`, `.github/workflows/add-issues-to-projects.yml`, `.github/workflows/policy-snapshot.yml`, `android/fastlane/Appfile` | the PhysiqueOS checks step in `linux-checks`; the upstream-repository guard on every release and iOS job (see below); fastlane's `package_name` (M1) | M0b / M1 |

Seams without a marker comment (they are not hand-edited):

- **B3b** (Health Connect permissions) is applied by a release decision, not
  by a marked edit: Google Play has to approve them. The ARB files of **B6** are written only by the rebrand
  script (see its row).
- **G1** `lib/hive_registrar.g.dart` is regenerated only, never hand-edited.
  The generated-files check enforces this.

## S1: dependency registration

`registerPhysiqueOS` (`lib/physiqueos/physiqueos_locator.dart`) is the only
PhysiqueOS entry point into upstream's GetIt locator. It runs after every
upstream registration and before the first startup step that resolves one, so
`replaceLazySingleton` can swap an upstream lazy singleton that nothing has
created yet. The helper checks with `if`/`throw` (never `assert`, so release
builds check too) that the type is registered, is a lazy singleton, and has
not been resolved; otherwise startup stops with a `StateError`.

Replaced so far:

| Type | PhysiqueOS implementation | When |
|---|---|---|
| `SpFoodDataSource` | `OfflineCatalogFoodDataSource` | only when Supabase is not configured (S10) |
| `DeleteAllUserDataUsecase` | `PhysiqueDeleteAllUserDataUsecase` (also clears the active profile's PhysiqueOS box) | always |
| `DeleteProfileUsecase` | `PhysiqueDeleteProfileUsecase` (also deletes that profile's PhysiqueOS box) | always |
| `TipStore` | `NoopTipStore` (store never available; Play Billing never started) | always (M1) |
| `GetKcalGoalUsecase` | `PhysiqueGetKcalGoalUsecase` | always (M3); calls upstream's while the profile has no targets of its own |
| `GetMacroGoalUsecase` | `PhysiqueGetMacroGoalUsecase` | as above |
| `AddTrackedDayUsecase` | `PhysiqueAddTrackedDayUsecase` | as above |

The goal use cases must also be checked at every upstream sync for new code
that writes a day's goals without them.
`test/physiqueos/features/targets/upstream_goal_baseline_test.dart` runs the
same tests against upstream's use cases and PhysiqueOS's with targets off.

Upstream also writes day rows without them: a meal copied into another
profile, a day-boundary move, an import. `CatchUp`
(`lib/physiqueos/core/catch_up.dart`), started by `registerPhysiqueOS`, has
`TargetService.captureUpstreamDays` record those
days' goals once the app has started, after a profile switch and on every
resume. It relies on `HiveDBProvider` notifying its listeners after the swap,
and on upstream never moving a row to another day or removing one (#1440);
check both at every sync. How targets behave is described in
[TARGETS.md](TARGETS.md).

## S6: backup contributors

Upstream's JSON backup writer is private, so S6 adds one hook to each of
`ExportDataUsecase` and `ImportDataUsecase`: an optional
`backupContributors` list (default empty, so every existing caller and test
compiles unchanged). A `BackupContributor`
(`lib/physiqueos/core/backup/backup_contributor.dart`):

- adds its files to the zip inside upstream's export lock (JSON exports only;
  CSV exports are unchanged, and the dialog says so);
- on import, reads and validates its files together with upstream's, before
  anything is written, so a bad file aborts the whole import with upstream's
  "unreadable or wrong format" error and changes nothing;
- writes inside upstream's import lock, as an upsert by id, so importing the
  same zip twice changes nothing and rows that exist only on the device stay.

A zip without a contributor's files (one made by upstream, or by an older
PhysiqueOS) still imports.

Registered in M0b (`lib/physiqueos/core/backup/water_fasting_backup.dart`):

| File in the zip | Data | Note |
|---|---|---|
| `user_water_intake.json` | water log entries | upstream's backup leaves them out |
| `user_fasting_sessions.json` | fasting sessions | upstream's backup leaves them out |
| `user_custom_meals.json` | the foods the user created | upstream's backup has only their photos, and copies in logged meals. Added after M8 (`custom_meals_backup.dart`); upserted by barcode, or by name without one |

They sit at the zip root, named like upstream's own files, because they are
upstream data and the change is meant to be offered upstream too (plan AD-14).
PhysiqueOS's own data goes under `physiqueos/`. Like upstream's backup, the
zip is **not encrypted**.

Added in M3 (`lib/physiqueos/features/targets/data/targets_backup.dart`):

| File in the zip | Data | Note |
|---|---|---|
| `physiqueos/targets.json` | the active profile's targets and day snapshots, and the cut-over day | versioned; a newer version is skipped |

Added in M5: `physiqueos/diet.json`, the diet preferences and corrections. It is
written by `RecordsBackupContributor` (`lib/physiqueos/core/store/json_records.dart`),
which backs up every kind of record from M5 on, as an upsert by id. M6 adds
`physiqueos/meal_templates.json` the same way, with the photos its foods show,
M7a `physiqueos/workouts.json`, M7b `physiqueos/steps.json` and the meal ideas
`physiqueos/meal_ideas.json`. Progress photos are in it only if the user turned
that on ([PROGRESS.md](PROGRESS.md)).

Not in the backup, as in upstream's: the user's profile (height, birthday,
goal weight, …), which onboarding asks for again; app settings other than the
goals, such as theme, units and reminders; AI keys.

`test/physiqueos/core/backup/full_backup_test.dart` fills every kind of data,
restores it on an empty installation and compares. Add new kinds to it.

`targets.json` is not an upsert by id. The targets are replaced, as upstream replaces its
goal settings. A snapshot follows its day row: for every day in the archive the
device's snapshot is replaced or, when the archive has none, dropped. The
cut-over day only ever moves back. A CSV import has no contributors, so the
snapshots of the past days it replaces stay as they were; `ActiveTargets.dayOf`
therefore believes a snapshot only when it adds up to the row's goal. A day
type marked for a day travels in `marks`, also when nothing is logged yet; an
older build ignores it.

## S10: Supabase guard

Upstream calls `Supabase.initialize` unconditionally. PhysiqueOS has no
Supabase backend, so S10 skips the call and the `SupabaseClient` registration
unless `.env` holds a real `https` project URL **and** a real anon key
(`lib/physiqueos/core/config/supabase_config.dart`). The stub values CI writes
and the `.env.example` placeholders count as not configured. A configured
self-hosted backend restores upstream's path unchanged. The checker fails if
any `lib/` file other than `sp_food_data_source.dart` references
`SupabaseClient`, `Supabase.instance` or `Supabase.initialize` outside the S10
block.

## C1: release and iOS guard

Upstream's workflows release to Google Play, TestFlight and GitHub Releases
from `main`, and run iOS jobs on paid macOS runners. On the fork, every job
below carries `github.repository == 'simonoppowa/OpenNutriTracker'` in its
`if:`, so it is skipped:

| Workflow | Jobs |
|---|---|
| `default_workflow.yml` | `release-gate` (every package, deploy and GitHub-release job needs its success, so they all skip), `ios-build`, `ios-podfile-lock-guard`, `ios-integration-tests`, `ios-integration-tests-retry`, `ios-integration-tests-result`, `ios-smoke-alarm` |
| `play-screenshots.yml` | `screenshots` (writes the Play listing in `publish` mode) |
| `add-issues-to-projects.yml` | `roadmap`, `contributors` (upstream's project boards; without upstream's token they fail on every new issue) |
| `policy-snapshot.yml` | `check`, `snapshot` (upstream's privacy policy) |

This replaces the temporary protection recorded in M0a (the inherited
`deployed/69` and `v2.7.0` tags), which only held until the next version bump.
The checker fails if a guard is removed, or if a package, deploy or release
job stops depending on `release-gate`. A PhysiqueOS release pipeline, when it
comes, will be added as separate, PhysiqueOS-owned jobs.

## PhysiqueOS strings

New strings go in `packages/physiqueos_l10n/lib/l10n/physiqueos_en.arb`, not in
upstream's ARB files, and are read with `physiqueStringsOf(context)`. After a
change run `flutter gen-l10n` in `packages/physiqueos_l10n` and commit the
output; the PhysiqueOS checks fail if it is stale. English only so far: other
languages show English. Where upstream already has the string, use upstream's.
