# Workout Log (working title)

A local-first workout tracker for Android (iOS later), built with Flutter. Users create exercises and categories, log sets (reps and weight), and review history, a calendar, graphs and body measurements. It replaces an old, unmaintained app and is intended for public release.

This file tells you how to work in this repo. The product itself is defined in `docs/`. Read this file fully, then the docs in the order below, before writing code.

**Current work: sprint 2** (routines and the owner's 13 test notes; D32). **Cardio is deferred to the next sprint (D45):** do not build cardio UI or logic; the CARD rules and screens 29 and 30 are a draft to be re-specified. Sprint 1 (the MVP, `docs/MVP_PLAN.md`) is done. Sprint 2's phases are done (S9, 2026-10-16); its summary for the next planner is `docs/SPRINT2_REPORT.md` (technical) and `docs/SPRINT2_PRODUCT_SUMMARY.md` (product).

## Reading order

Sprint 2 first:

1. `docs/TEST_NOTES.md`: the owner's findings (N1 to N13). Mark items `fixed` when done; never delete them.
2. `docs/sprint2/SPRINT2_PLAN.md`: the sprint 2 phases (S0 to S9), acceptance and the coverage of every test note.
3. `docs/sprint2/SPEC_CHANGES.md`, `DATA_MODEL_V2.md`, `EXPORT_FORMAT_V2.md`, `SCREENS_SPRINT2.md`, `DECISIONS_SPRINT2.md`: the sprint 2 change record. Since phase S0 they are merged into the main docs below, which are the ones to work from.

Then the main docs:

1. `docs/PRODUCT_SPEC.md`: behaviour rules. **The source of truth for what the app does.**
2. `docs/DATA_MODEL.md`: database schema and derived data.
3. `docs/SCREENS.md`: screen inventory, states, navigation, and the mapping to the wireframes.
4. `docs/DESIGN_TOKENS.md`: colours, type, spacing, components.
5. `docs/EXPORT_FORMAT.md`: the backup file format.
6. `docs/MVP_PLAN.md`: sprint 1's phased plan (done; history). Sprint 2 follows `docs/sprint2/SPRINT2_PLAN.md`.
7. `docs/DECISIONS.md`: decisions, assumptions, gaps. Keep it updated. Release docs: `docs/RELEASE.md`, `docs/PRIVACY_POLICY.md` (draft), `docs/KNOWN_ISSUES.md`.
8. `docs/OLD_APP_MIGRATION.md`: context only. **Not part of the MVP.**
9. `docs/wireframes/` (the wireframe sources; start with its `README.md`) and `docs/WIREFRAME_SAMPLE_DATA.md` (the data the debug seeder must reproduce).

Precedence when sources disagree: behaviour comes from `PRODUCT_SPEC.md`; visuals come from the wireframes and `DESIGN_TOKENS.md`. Never silently resolve a conflict. Record it in `docs/DECISIONS.md` and continue with the precedence above.

## Non-negotiables

- **Local only.** No accounts, no cloud sync, no analytics, no crash-reporting SDKs, no network calls. The release manifest must not declare `INTERNET`. (Debug builds add it automatically; that is fine.)
- **Ads and purchases are out of the MVP.** Do not add ad SDKs or billing. Keep screens free of anything that would block adding a bottom banner later (one shared scaffold, see Architecture).
- **Dark first.** Dark is the default theme. Light is a full second token set and every screen must follow it.
- **Weights are stored in kg**, always. The unit setting only changes display and input. See `PRODUCT_SPEC.md` section 2.
- **Delete rules differ by kind.** Exercises and categories are **hidden, never deleted**. Entries (sessions) and sets are **hard-deleted after a confirmation dialog**.
- **Sets are saved as a draft immediately and become real only on "Finish exercise".** See `PRODUCT_SPEC.md` sections 5 and 6.
- **Do not copy the sample data from the wireframes.** Names, numbers and dates there are placeholders (some come from the owner's real history). The app starts empty.
- **Do not reuse anything from the old app** (name, icon, strings, assets, downloadable exercise library).

## Stack

| Concern | Choice |
|---|---|
| Language / framework | Dart, Flutter (latest stable). Portrait only for the MVP. |
| State management | `flutter_riverpod` |
| Navigation | `go_router` (drawer shell + pushed routes; modals/sheets via `showModalBottomSheet` / `showDialog`) |
| Database | `drift` on SQLite (`drift_flutter`, `drift_dev`, `build_runner`) |
| IDs | `uuid` (v4, stored as text) |
| Formatting / i18n | `intl` (device locale; strings in English only for the MVP but kept in one place) |
| Files | `file_picker` (import, and "save as" on export), `share_plus` (Home share, export fallback) |
| Sound / notifications | `audioplayers` (or `just_audio`) + `flutter_local_notifications` |
| Charts | Custom `CustomPainter` (the wireframe's "lollipop" chart). Do not add a chart library unless a spike shows it is needed. |
| Icons | One outline icon set with ~2px strokes. Lucide matches the wireframes best. |
| Fonts | Manrope (UI) and JetBrains Mono (numbers), **bundled as assets**, not fetched at runtime. |
| Lints | `flutter_lints` with the stricter options you can sustain; zero analyzer warnings. |

Check pub.dev for current versions and API changes before using any package. If you deviate from this table, record why in `docs/DECISIONS.md`.

## Commands

```bash
flutter pub get
dart run build_runner build                                 # drift codegen; commit the *.g.dart output (this build_runner no longer accepts --delete-conflicting-outputs)
dart format .
flutter analyze
flutter test
flutter run                                                 # connected Android device/emulator
```

Before declaring any task done: `dart format .`, `flutter analyze` (clean), `flutter test` (green).

Check the release build has no network permission (aapt2 from the Android SDK build-tools):

```bash
flutter build apk --release
aapt2 dump permissions build/app/outputs/flutter-apk/app-release.apk   # must not list INTERNET
```

## Gotchas (learned while building)

- **go_router is pinned to 17.x**: 18.x conflicts with `intl` on Dart 3.12 (see `DECISIONS.md`). Don't bump it without upgrading Flutter.
- **Tokens:** read colours with `context.tokens` and text styles with `context.text` (`lib/app/theme/app_theme.dart`). Spacing, radii and sizes are the constants `AppSpace`, `AppRadius` and `AppSize` in `app_tokens.dart`. For accent-coloured *text*, use `accentText`, never `accent`: the lime is unreadable on light backgrounds.
- **Strings:** all UI text is in `lib/core/strings.dart` (`Strings.*`).
- **Screens:** build every screen with `AppScaffold` (`lib/app/app_scaffold.dart`). Pick `leading: menu | back | close`; it handles the drawer, safe areas and the reserved bottom banner slot. The empty banner slot holds the bottom system inset (LAYOUT-2); a `bottomBar` must add the inset to its own padding (`BottomActionBar` does). `test/app/navigation_bar_insets_test.dart` checks every screen at a 48 dp inset: add new screens with a list, FAB or bottom bar there.
- **Routes:** use `Routes.*` (`lib/app/routes.dart`), never string literals. Use `context.go` for drawer destinations and `context.push` for detail screens.
- **Tests:** `test/helpers/pump_app.dart` pumps the whole app with a `FakeClock`. In tests, `containsSemantics` is deprecated; use `isSemantics`.
- **Fonts:** Manrope weights are static instances. If you need another weight, instance it from the variable font (see README) and declare it in `pubspec.yaml`.
- The wireframe PDF's page order is not the `SCREENS.md` numbering; match screens by title.
- **Data layer:** repository interfaces are in `lib/domain/repositories.dart`, drift implementations in `lib/data/repositories/`, and Riverpod providers in `lib/data/providers.dart`. Read settings with `currentSettingsProvider`.
- **Streams over several tables:** use `AppDatabase.watchTables(tables, loader)`. It re-runs the loader after any committed write to those tables, coalescing bursts.
- **Time:** store and pass `ZonedInstant` (UTC ms plus offset). `ZonedInstant.wallClock` is a UTC-flagged `DateTime` whose *fields* are the local wall clock: format its fields, never treat it as UTC. Picked wall-clock times go through `TimeZoneRules` (`timeZoneRulesProvider`).
- **Numbers:** display through `NumberFormatter` (`lib/core/formatters.dart`) and parse input with `NumberInput` (`lib/domain/validation/number_input.dart`). Never `toString()` a weight.
- **Weight units (sprint 2):** an exercise's weights are always shown and typed in `exercise.effectiveWeightUnit(settings)` (`lib/domain/exercise_settings.dart`); only totals across exercises and body weight use `settings.weightUnit` (UNIT-11, UNIT-12). Rest time: `exerciseRestSecondsProvider(id)`. Read an exercise live with `exerciseByIdProvider`.
- **Schema:** v1 creates the `exercises_type_immutable` trigger in `onCreate`. Never edit v1 once shipped; add a migration step instead. **Schema v2** (sprint 2) is in `onUpgrade`, in one transaction. `test/fixtures/schema_v1.sql` is the exact v1 schema: `test/data/migration_test.dart` builds v1 databases from it (`NativeDatabase.memory(setup:)`, `userVersion = 1`) and opens them with the current app. Never edit that fixture. New columns go at the end of a table class, because ALTER TABLE appends them.
- **Backups v2:** `BackupCodec.schemaVersion` is 2; it reads 1 and 2. Fixtures: `backup_v1.json` (keep forever) and `backup_v2.json`. The `counts()` helper in `backup_repository_test.dart` covers every table.
- **Emulator downgrades:** the emulator has held builds up to versionCode 5500 (debug `--build-number=5500`; an x86_64 release split adds 4000 to the build number). Use a higher number, or `pm uninstall` first (`-k` keeps app data); `flutter test integration_test` needs the uninstall. Phone builds stay normal (arm64: 2001).
- **DB tests:** `test/helpers/test_db.dart` (`TestRepos`, `at(...)`) runs on in-memory SQLite. `pumpApp` overrides `appDatabaseProvider` with an in-memory database.
- **Seed data (debug):** the seeder and its profiles live in `lib/debug/` (see Visual fidelity) and are reachable only in debug builds.
- **Screenshots (fidelity protocol):** build once with `flutter build apk --debug -t lib/debug/main_debug.dart`, install it, then launch any state with `adb shell am start -n com.example.workouttracker/.MainActivity --es route "'/settings?profile=base&theme=light'"`. Profiles: `base`, `log`, `graph`, `empty`, `perf`, `logEmpty`, `routineRun`, `routineLog`. AVD `WorkoutTracker_390x844` (1080×2340 at 443 dpi = 390 dp). Seeding takes about 30 s in a debug build. Phase notes: `docs/fidelity/`.
- **Icons:** use `AppIcon(AppIcons.x, size:, strokeWidth:)` with the wireframe's size and stroke. `AppIcons` copies the path data from `docs/wireframes`. Do not add an icon package.
- **Repository streams:** never use drift's `.watch()`; use `AppDatabase.watchTables` (drift's stream cache leaves a timer that breaks widget tests).
- **Screenshots, more:** open an exercise by name with `/exercises/@Bench%20Press?profile=log`. Profile `logEmpty` gives screen 18. Debug builds are slow to open a route the first time (JIT); wait about 8 s after a tap.
- **Rest timer:** the state is `RestTimerState` in `lib/domain/rest_timer.dart` (pure, endsAt-based); the app-global controller is `restTimerProvider`. Never count time down with a ticker. Since sprint 2 it has no duration or done state: idle shows the open exercise's rest time (`exerciseRestSecondsProvider`, pass it as `restSeconds`), a run past its end reads as idle, and `idle(completedAtMillis:)` marks a completion so `TimerAlerts.decide` keeps a due background alert. Tests that start the timer must reset it before ending (`stopTimer` in `test/features/log_test.dart`), or a pending `Timer` fails the test.
- **Exercise tabs (sprint 2):** Log, History and Graph are pages of a `PageView`, kept alive once built. In widget tests, pages that are not on screen count as offstage, so `find.text` only sees the visible tab. Steppers follow `LogRules.prefill` (`lib/domain/prefill.dart`), re-applied after each Add set.
- **Routines (sprint 2):** run rules are pure in `RunRules` (`lib/domain/routine_run.dart`); Done is derived from finished entries, never stored. The data side is `runRepositoryProvider` and the live `activeRunProvider` (`ActiveRun`). Starting, finishing and "next after Finish" go through `lib/features/routines/run_flow.dart`. A Log screen opened from a run is `Routes.exerciseInRun(id)` (`?run=1`). The pickers read `exerciseSummariesProvider` (hidden included) and `visibleSummariesProvider`. In the editor list, buttons inside a card need `container: true` (the list merges each item).
- **Stateful handlers:** compute from the *current* state inside `setState` (see `_update` in `log_tab.dart`), never from values captured in `build`; fast taps otherwise get lost.
- **Line boxes round to whole dp:** Flutter rounds every text line box to a whole logical pixel (12 px Manrope is 16.0 dp, CSS 16.39). It is accepted (S9): measure stacked text blocks relative to their neighbours in layout tests, not by absolute position far down a screen.
- **Line heights:** every `AppText` style pins its height (Manrope 1.366, mono 1.32, CSS `normal`). Never add a style without one: unset heights inherit Material 3's 1.43 from DefaultTextStyle and every line grows.
- **Borders take space:** the wireframes are CSS border-box. Widgets whose outline is painted over their padding (`Material` shapes, input borders) add `AppSize.border` to their padding; `Container` with a `BoxDecoration` border already does.
- **Measuring fidelity:** `CAPTURE_DIR=dir flutter test test/fidelity/capture_test.dart` renders every screen at 390×844 (real fonts, sample profiles, both themes) without an emulator.
- **Emulator on D: (owner request):** start it with `ANDROID_AVD_HOME=D:\AndroidAVD` and `TMP/TEMP=D:\AndroidAVD\tmp` (`emulator -avd WorkoutTracker_390x844 -no-snapshot-save -no-boot-anim -no-audio`); `adb` is in `%LOCALAPPDATA%\Android\Sdk\platform-tools`. The emulator takes about 4.8 GB of RAM: run `android/gradlew --stop` after building, or the guest kills and restarts the app. Shut it down with `adb emu kill`.
- **Min-heights with borders:** markup rows without `box-sizing: border-box` (content-box) add their border to `min-height` (stacked set row: 32 + 1). `Container` constraints include the border, so add `AppSize.border`.
- **Semantics in cards:** an icon button inside a merged card must be its own node (`IconSquareButton` uses `container: true`), or its label covers the whole card.
- **Entry date/time pickers:** use `pickEntryDate` / `pickEntryTime` (`lib/shared/entry_time_pickers.dart`); they keep the wall-clock time, apply zone rules and block future times (TIME-4/5, D22).
- **Sharing:** go through `shareServiceProvider` (`lib/app/services/share_service.dart`); `pumpApp(share: FakeShareService())` records shared text in tests.
- **Draft expiry:** call `purgeExpiredDrafts(ref)` (`lib/app/services/draft_expiry.dart`); it reads the retention setting from the store. `DraftExpiryWatcher` at the app root already covers launch and resume.
- **Import / Export entry points:** call `showImportExport(context)` (`lib/features/tools/import_export/show_import_export.dart`); Phase 7 replaces its body with the real modal.
- **Finders and lazy lists:** items built in a list's cache area count as offstage; use `find.text(x, skipOffstage: false)` for them. `tester.pageBack()` doesn't find our custom back button; tap `find.bySemanticsLabel(...)` instead.
- **Family providers with changing keys** (date ranges, months) start from loading each time the key changes. Keep the last value in the widget's state and show it while the new key loads, so the screen doesn't blank (see `CalendarScreen`).
- **Locale month names:** intl's en_GB writes `Sept`, not `Sep`. Build expected strings with `DateFormatter`, not by hand.
- **Backups:** the format lives in `lib/domain/backup/` (`BackupCodec` encode/decode+validate, `ImportPlanner` matching/merging, `IsoTime`). The data side is `BackupRepository` (`apply` is one transaction). File access goes through `backupFilesProvider`; tests use `pumpApp(files: FakeBackupFiles(toPick: …))`. Fixture: `test/fixtures/backup_v1.json`. Keep `AppInfo.version` equal to pubspec's version (a test checks it).
- **Rest-timer notifications:** `TimerAlerts.decide` (domain) decides; `TimerAlertsWatcher` at the app root applies it through `timerNotifierProvider`. Tests use `pumpApp(notifier: FakeTimerNotifier(...))`, and must walk real lifecycle transitions (resumed → inactive → hidden → paused), or Flutter asserts. To test real alerts on the emulator, use the normal app build (`flutter build apk --debug`). The screenshot build's fixed 2026 clock makes every alarm due at once. `adb shell appops set com.example.workouttracker SCHEDULE_EXACT_ALARM allow|default` toggles exact alarms. **Ongoing countdown (TIMER-12):** `TimerAlerts.ongoing` decides; the watcher calls `showOngoing`/`hideOngoing` (id 2, channel `rest_countdown`; the alert is id 1). The fake records them in `ongoingLog`/`ongoing`. On a device, `adb shell dumpsys notification | grep workouttracker` lists what is posted.
- **Driving the emulator:** `uiautomator dump` lists controls with bounds, but tapping while a dump runs can be dropped. Tap by coordinates (px = dp × 2.77, plus about 34 dp for the status bar), and screenshot to check.
- **Disk space (this machine):** C: is nearly full; the Flutter test compiler crashes writing to the temp folder. Run Flutter commands with `TMP` and `TEMP` set to `D:\AndroidAVD\tmp\flutter`.
- **Android build:** `kotlin.incremental=false` in `android/gradle.properties` is required on this machine (project and pub cache on different drives).
- **Startup:** `main.dart` calls `bootstrap(AppDatabase.open)` (`lib/app/bootstrap.dart`): it opens the DB, loads settings and returns the app, or `StartupErrorApp` (Try again) if the DB can't be opened. Integration tests bootstrap on a file DB the same way.
- **Heavy work off the UI thread:** backup encode/decode/plan go through `backgroundRunnerProvider` (`Isolate.run`). Build the task in a top-level function (`lib/app/services/backup_tasks.dart`), never as a closure inside a widget method: that closure captures `this`, which can't be sent to an isolate ("object is unsendable"). `pumpApp` runs tasks inline unless you pass `runner:`; the "in a real isolate" tests in `import_export_test.dart` use the real one.
- **Semantics on custom buttons:** a `Semantics(button: true, excludeSemantics: true)` wrapper must also pass `onTap:`, or TalkBack can focus it but not activate it. Put `button: true` *inside* `MergeSemantics`, never outside. `activatableButtonGuideline` (`test/helpers/a11y.dart`) enforces both in the a11y tests.
- **Locale / zone in tests:** `pumpApp(locale: 'en_US', zone: FixedOffsetZone(-240))`; en_US times use a narrow no-break space (`'6:30 PM'`).
- **Integration and perf tests (device):** `flutter test integration_test/happy_path_test.dart -d <device>`; perf: `flutter drive --profile --no-dds --driver=test_driver/perf_driver.dart --target=integration_test/perf_test.dart -d <device>` (summaries in `build/perf/`; without `--no-dds` the VM service connection is refused).
- **Release:** signing reads the git-ignored `android/key.properties` (debug-signed fallback); see `docs/RELEASE.md`. Keep `android:allowBackup="false"` (no cloud copy of health data). The launch icon is an adaptive vector (`drawable/ic_launcher_foreground.xml`) plus legacy PNGs; the splash is dark in `launch_background.xml` and `values-v31`.
- **Emulator launcher:** if "Pixel is starting…" never clears, start the app with `adb shell am start -n com.example.workouttracker/.MainActivity`. TalkBack: `settings put secure enabled_accessibility_services com.google.android.marvin.talkback/com.google.android.marvin.talkback.TalkBackService` (and `'""'` to turn it off).
- **Widget tests:** `pumpApp(tester, location:, db:, sound:)` uses a 390×844 viewport and a fake alert sound; `useTallView(tester)` for long screens (semantics finders only see on-screen widgets). Wrap direct repository calls in `db(tester, () => ...)` (that is `runAsync`; drift futures don't complete in fake async), and use `settle(tester)` after taps that load data. `test/flutter_test_config.dart` loads intl date data for every test.

## Architecture

Feature-first, with a pure-Dart domain layer.

```
lib/
  main.dart
  app/            app widget, router, theme (tokens, light/dark), drawer shell, AppScaffold
  core/           Clock, ids, units (UnitConverter), time/offset helpers, formatters (numbers, relative time)
  data/           drift database, tables, DAOs, repositories, settings store
  domain/         pure Dart: models, WorkoutGrouper, metrics (volume, top set), DraftPolicy,
                  export/import (BackupService), validation
  features/       home, exercises, categories, logging, history, graph,
                  tools/{history_all,calendar,weight,import_export}, settings
  shared/widgets/ SegmentedTabs, PillChip, AppCard, SetRow, StepperCard, EmptyState,
                  AppBottomSheet, ConfirmDialog, StatTile, LolliChart, ...
test/             mirrors lib/
```

Rules:

- `domain/` and `core/` import **no Flutter and no drift**. They take and return plain Dart objects, so they are fast to unit test.
- UI never talks to drift directly. Widgets read Riverpod providers that wrap repositories.
- All "now" values come from an injected `Clock`. Never call `DateTime.now()` outside `Clock`'s default implementation.
- All screens are built inside `AppScaffold`, which is the single place that owns safe-area padding and the (future) bottom banner slot.
- One source of truth for tokens: `app/theme`. No hard-coded colours, radii or text styles in feature code.
- Keep widgets small. Extract shared pieces into `shared/widgets` the second time you need them.

## Conventions

- Dart: null-safe, `final` by default, prefer immutable models (records or small classes), `const` constructors where possible.
- Names: the **domain terms** in `PRODUCT_SPEC.md` section 1 are canonical (Exercise, Entry, Set, **Interval** (a cardio entry's row), Workout, Draft, **Routine**, **Run** (the active workout started from a routine)). The UI says "session" for an Entry on exercise screens and "workout" for the derived Workout on Home.
- Database: UUID text primary keys, UTC epoch milliseconds plus a UTC offset for instants, kg for weights (metres and km/h for cardio). Never edit a shipped migration. **Schema version 2** (sprint 2) is the app's first migration: **never edit the shipped v1 schema definition**; add the v1 to v2 step with migration tests (`DATA_MODEL.md`, Migrations).
- Backups: **export format version 2** (sprint 2); the app exports version 2 and must keep importing version 1 files (`EXPORT_FORMAT.md`; keep the v1 fixture forever).
- Money-path logic (units, grouping, drafts, import) must have unit tests before UI is built on it.
- Strings: user-facing text lives in one place (a `strings.dart` or ARB), not scattered through widgets.
- Accessibility: 44x44 minimum touch targets, semantic labels on icon-only buttons, text must survive a 1.3x font scale without clipping, contrast per `DESIGN_TOKENS.md`.
- Commits: small and conventional (`feat:`, `fix:`, `test:`, `docs:`, `refactor:`). One phase may span several commits; a phase ends with a commit "phase S<N>: <summary>" in sprint 2.

## Visual fidelity (mandatory for any UI work)

The wireframes in `docs/wireframes/` are the visual source of truth. The app must look like them, not resemble them.

- Take exact values (hex, sizes, radii, spacing, font sizes, copy) from the matching `docs/wireframes/*.dc.html` file (map in `docs/wireframes/README.md`) and from `docs/DESIGN_TOKENS.md`. Do not estimate from images when the markup gives the number.
- Build from shared components and tokens. No default Material 3 look may leak through: app bars, switches, drawer, dialogs, bottom sheets, snackbars, chips, text fields, date/time pickers are all themed.
- Verify on an emulator window of **390 x 844 dp** with the fixed Clock (Mon 12 Oct 2026, 17:00), using the debug seeder profiles in `docs/WIREFRAME_SAMPLE_DATA.md`. Screenshot every screen state, compare element by element against the wireframe, fix every difference, repeat.
- Also check 360 dp and 412 dp widths, font scale 1.3, and light mode (no light wireframe exists, so judge against the tokens).
- If you think the design is wrong, say so in the report and keep the wireframe version until the owner decides.
- The debug seeder lives in `lib/debug/` and must not be reachable from release builds.

## Testing requirements

- **Unit tests** (mandatory): unit conversion and rounding, input parsing, workout grouping, volume / top set / graph metrics, relative-time formatting, draft expiry, export/import round-trip and idempotency, validation.
- **Database tests**: drift with `NativeDatabase.memory()`; repositories and DAO queries; constraint behaviour (unique names, cascade deletes).
- **Widget tests**: every empty state, the Log screen flow (add set, finish), the draft banner, the settings controls.
- **Integration test**: the main happy path from empty state to a finished exercise visible on Home, History and Calendar.
- Seed tool (debug only): can generate about 3,000 entries and 12,000 sets for performance checks. Lists must be lazy (`ListView.builder`) and queries indexed.

## Workflow

- Follow the current plan one phase at a time (sprint 2: `docs/sprint2/SPRINT2_PLAN.md`; sprint 1 used `docs/MVP_PLAN.md`). At the end of each phase: run the checks, write a short summary (what is done, what deviates, what is next), update `docs/DECISIONS.md`, then stop for review.
- Before any build that migrates the owner's data (schema v2 and later), remind the owner to export a backup first.
- If something in the spec is ambiguous or missing, list it under "Open questions" in `docs/DECISIONS.md` and pick the simplest option that is easy to change. Do not invent features.
- Anything not covered by a wireframe is listed in `docs/DECISIONS.md` under "Not wireframed". Implement it minimally and consistently with neighbouring screens.
- Keep this file current: when you add a command, convention or gotcha that future sessions need, add it here.

## Do not

- Add dependencies that are not needed, or any that phone home.
- Store or log health data (body weight, body fat) anywhere outside the local database and the user's own export file.
- Add Firebase, Play Services analytics, ad SDKs, or in-app purchase libraries.
- Change the export format's meaning without bumping `schemaVersion` (see `docs/EXPORT_FORMAT.md`).
- Build the old-app migration into the app. A separate script will be written later.
