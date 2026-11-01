# Workout Tracker

A local-first workout tracker for Android (iOS later), built with Flutter. Users create exercises and categories, log sets (reps and weight), and review history, a calendar, graphs and body measurements. It replaces an old, unmaintained app and is intended for public release.

This file tells you how to work in this repo. The product itself is defined in `docs/`. Read this file fully, then the docs in the order below, before writing code.

**Current work: sprint 5** (D87; phases V0 to V8 in `docs/sprint5/SPRINT5_PLAN.md`): the owner's items N35 to N39 (`docs/TEST_NOTES.md`: Cardio search, one search row on Exercises, one lit page-bar segment, the bigger centred flame, the perfect streak; N40, clumsy swipes, is parked), the **Log changes** (a note icon instead of the notes field, the routine as a header subtitle instead of the previous/next strip), the 7-exercise Reps only **Bodyweight** pack, **release prerequisites** for a closed test on Google Play (name, id `com.kaselyakbence.workouttracker`, 0.5.0+1, signing, About card with the privacy policy link), and **mock ads**: a banner slot and a "Support the developer" sample ad drawn by the app behind one ads gateway, with a Remove ads switch in the menu. Out of scope: real ads (SDK, consent, ad unit IDs, permissions), the one-time purchase and the Remove ads sheet (board 82), Play billing, and the legal and tax steps (`docs/GO_LIVE.md`); log new requests in the parked list in `docs/DECISIONS.md`. Sprints 1 to 4 are built; the owner reports the sprint 4 phone checks clean (N25 to N34 verified). New findings continue from TEST_NOTES #41.

## Reading order

Sprint 5 first:

1. `docs/TEST_NOTES.md`: the owner's findings (N1 to N13 and N25 to N34 `verified`, N14 to N24 `fixed`, N35 to N39 open, N40 parked). Mark items `fixed` when done; never delete them.
2. `docs/sprint5/SPRINT5_PLAN.md`: the sprint 5 phases (V0 to V8), acceptance and the coverage of every test note and rule.
3. `docs/sprint5/SPEC_CHANGES.md` (wins over `PRODUCT_SPEC.md` where they conflict), `DATA_MODEL_V5.md`, `SCREENS_SPRINT5.md`, `DECISIONS_SPRINT5.md`, `PRESETS.md` and `presets.json`, `SAMPLE_DATA_SPRINT5.md`, `GO_LIVE.md`, `PRIVACY_POLICY.md`, `PRIVACY_POLICY_LIVE.md`: the sprint 5 change record. Since phase V0 they are merged into the main docs below, which are the ones to work from. (Sprint 4's change record is `docs/sprint4/`, sprint 3's `docs/sprint3/`, sprint 2's `docs/sprint2/`.)

Then the main docs:

1. `docs/PRODUCT_SPEC.md`: behaviour rules. **The source of truth for what the app does.**
2. `docs/DATA_MODEL.md`: database schema and derived data.
3. `docs/SCREENS.md`: screen inventory, states, navigation, and the mapping to the wireframes.
4. `docs/DESIGN_TOKENS.md`: colours, type, spacing, components.
5. `docs/EXPORT_FORMAT.md`: the backup file format.
6. `docs/MVP_PLAN.md`: sprint 1's phased plan (done; history). Sprint 2 followed `docs/sprint2/SPRINT2_PLAN.md`, sprint 3 `docs/sprint3/SPRINT3_PLAN.md`, sprint 4 `docs/sprint4/SPRINT4_PLAN.md`; sprint 5 follows `docs/sprint5/SPRINT5_PLAN.md`.
7. `docs/DECISIONS.md`: decisions, assumptions, gaps. Keep it updated. Release docs: `docs/RELEASE.md` (section 7: the closed-test owner tasks), `docs/PRIVACY_POLICY.md` (the hosted text while ads are mock), `docs/PRIVACY_POLICY_LIVE.md` and `docs/GO_LIVE.md` (real ads, later), `docs/KNOWN_ISSUES.md`.
8. `docs/OLD_APP_MIGRATION.md`: context only. **Not part of the MVP.**
9. `docs/wireframes/` (the wireframe sources; start with its `README.md`; screens 54 to 74 are sprint 4, 75 to 86 sprint 5; 77 and 78 are references and 82 is sprint 6: do not build them) and `docs/WIREFRAME_SAMPLE_DATA.md` (the data the debug seeder must reproduce; sprint 4 and 5 appendices at the end).

Precedence when sources disagree: behaviour comes from `PRODUCT_SPEC.md` (during sprint 5, `docs/sprint5/SPEC_CHANGES.md` first); visuals come from the wireframes and `DESIGN_TOKENS.md`. Never silently resolve a conflict. Record it in `docs/DECISIONS.md` and continue with the precedence above.

## Non-negotiables

- **Local only.** No accounts, no cloud sync, no analytics, no crash-reporting SDKs, no network calls. The release manifest must not declare `INTERNET`. (Debug builds add it automatically; that is fine.)
- **Ads are mock; no purchases (sprint 5).** No ads SDK, consent platform, AdMob app or unit ID, network request for ads or new Android permission, and no billing library, purchase screen or entitlement state. The mock gateway draws sample ads (label SAMPLE AD) behind one ads gateway and one "ads allowed" check (ADS-1, ADS-2), so the real implementation (`docs/GO_LIVE.md`) replaces it without touching a screen.
- **Dark first.** Dark is the default theme. Light is a full second token set and every screen must follow it.
- **Weights are stored in kg**, always. The unit setting only changes display and input. See `PRODUCT_SPEC.md` section 2.
- **Delete rules differ by kind.** Exercises, cardio activities, their cardio fields and categories are **hidden, never deleted**. Entries (sessions) and sets are **hard-deleted after a confirmation dialog**.
- **Sets are saved as a draft immediately and become real only on "Finish exercise".** See `PRODUCT_SPEC.md` sections 5 and 6. A cardio session is a draft once its duration is at least 1 second (CARDIO-7).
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
| Files | `file_picker` (import, and "save as" on export), `share_plus` (export fallback only; Home share removed in sprint 3, HOME-5) |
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
- **Tokens:** read colours with `context.tokens` and text styles with `context.text` (`lib/app/theme/app_theme.dart`). Spacing, radii and sizes are the constants `AppSpace`, `AppRadius` and `AppSize` in `app_tokens.dart`. For accent-coloured *text*, *outlines* and *marks* (borders on a transparent background, radios, chart dots, focus rings), use `accentText`, never `accent`: the lime vanishes on light backgrounds (D26). `accent` is for fills only (with `onAccent` text).
- **Strings:** all UI text is in `lib/core/strings.dart` (`Strings.*`).
- **Screens:** build every screen with `AppScaffold` (`lib/app/app_scaffold.dart`). Pick `leading: menu | back | close`; it handles the drawer, safe areas and the bottom inset. Its empty bottom box holds the bottom system inset (LAYOUT-2; the ad banner is outside the navigator since V6); a `bottomBar` must add the inset to its own padding (`BottomActionBar` does). `test/app/navigation_bar_insets_test.dart` checks every screen at a 48 dp inset: add new screens with a list, FAB or bottom bar there.
- **Routes:** use `Routes.*` (`lib/app/routes.dart`), never string literals. Use `context.go` for drawer destinations and `context.push` for detail screens.
- **Tests:** `test/helpers/pump_app.dart` pumps the whole app with a `FakeClock`. In tests, `containsSemantics` is deprecated; use `isSemantics`.
- **Fonts:** Manrope weights are static instances. If you need another weight, instance it from the variable font (see README) and declare it in `pubspec.yaml`.
- The wireframe PDF's page order is not the `SCREENS.md` numbering; match screens by title.
- **Data layer:** repository interfaces are in `lib/domain/repositories.dart`, drift implementations in `lib/data/repositories/`, and Riverpod providers in `lib/data/providers.dart`. Read settings with `currentSettingsProvider`.
- **Streams over several tables:** use `AppDatabase.watchTables(tables, loader)`. It re-runs the loader after any committed write to those tables, coalescing bursts.
- **Time:** store and pass `ZonedInstant` (UTC ms plus offset). `ZonedInstant.wallClock` is a UTC-flagged `DateTime` whose *fields* are the local wall clock: format its fields, never treat it as UTC. Picked wall-clock times go through `TimeZoneRules` (`timeZoneRulesProvider`).
- **Numbers:** display through `NumberFormatter` (`lib/core/formatters.dart`) and parse input with `NumberInput` (`lib/domain/validation/number_input.dart`). Never `toString()` a weight.
- **Weight rounding (sprint 4, U2, FIX-28/29):** `NumberFormatter.weight` shows an exercise weight through `ExerciseWeights.shown` (`lib/core/units.dart`): the typed number when it was typed in the unit shown (2 decimals), else the conversion with **one** decimal (8 kg is 17.6 lb). The typed unit is inferred from the stored kg (D81, no unit column). Body weight uses `bodyWeight` (2 decimals) and `BodyMetrics.stepWeightKg`. A typed stepper value goes through `LogRules.typedWeightKg(..., currentKg:)`, so confirming the number shown keeps the stored kg.
- **Weight units (sprint 2):** an exercise's weights are always shown and typed in `exercise.effectiveWeightUnit(settings)` (`lib/domain/exercise_settings.dart`); only totals across exercises and body weight use `settings.weightUnit` (UNIT-11, UNIT-12). Rest time: `exerciseRestSecondsProvider(id)`. Read an exercise live with `exerciseByIdProvider`.
- **Schema:** v1 creates the `exercises_type_immutable` trigger in `onCreate`. Never edit v1 once shipped; add a migration step instead. **Schema v2** (sprint 2) is in `onUpgrade`, in one transaction. `test/fixtures/schema_v1.sql` is the exact v1 schema: `test/data/migration_test.dart` builds v1 databases from it (`NativeDatabase.memory(setup:)`, `userVersion = 1`) and opens them with the current app. Never edit that fixture. New columns go at the end of a table class, because ALTER TABLE appends them.
- **Schema v3 (sprint 3, phase T5, built):** the second migration, a v2 to v3 step after the v1 to v2 one (`DATA_MODEL.md`, "v2 to v3"): `entries.duration_seconds`, tables `cardio_fields`, `cardio_values`, `routine_completions`, and `cardio_intervals` dropped only after checking it is empty (else `CardioIntervalsNotEmptyException`, nothing changed). All steps run in **one** transaction. The `CardioIntervals` table class is gone: the v1 to v2 step creates it from frozen SQL constants in `app_database.dart`. **Never edit the shipped v1 or v2 schema definitions** (or `schema_v1.sql` / `schema_v2.sql`); `exercises.cardio_metrics` stays, unused. Tests: `migration_test.dart` (v1 through to v3), `migration_v3_test.dart` (v2 to v3), `test/helpers/schema_structure.dart` (fresh vs migrated).
- **Cardio storage (T5):** fields via `cardioFieldRepositoryProvider` (`setPresetEnabled`, `addCustom`, `updateCustom`, `setHidden`; never deleted). A form that saves several field changes at once uses `applyChanges(exerciseId, ops)` (one transaction; names may be swapped between fields), never the single calls in a loop. Display order is derived by `CardioFieldOrder.sorted` (presets in catalog order, then custom by `position`). Sessions: `EntryRepository.saveCardioDraft` / `lastFinishedCardio` / `updateFinishedCardio`; `EntryDetail.cardio` (duration + values) and `cardioFields`. Rules in `CardioRules` (`lib/domain/validation/cardio_rules.dart`). Completions: `routineCompletionRepositoryProvider`. `TestRepos` has `cardioFields` and `completions`.
- **Backups v3:** `BackupCodec.schemaVersion` is 3; it reads 1, 2 and 3 (`EXPORT_FORMAT.md` lists only what changed from version 2; the rest is `docs/sprint2/EXPORT_FORMAT_V2.md`). Fixtures, all kept forever: `backup_v1.json`; `backup_v2_export.json` (a genuine sprint 2 export, must import intact); `backup_v2.json` (sprint 2's hand-made cardio file, **must be refused**, see DECISIONS T5); `backup_v3.json`. The `counts()` helper in `backup_repository_test.dart` covers every table. Hand-edited JSON in tests: compare nested lists/maps as lists, not records (record `==` is identity on collections).
- **Sprint 4 keeps schema v3 and backup v3** (D60, `DATA_MODEL.md` "Sprint 4"). Per-install state (`firstRunDone`, `firstLaunchAt`, `hintsSeen`, `lastExportAt`, `backupHintSnoozedUntil`) goes in the key/value `settings` table as new keys **outside `AppSettings`** (sprint 3's `streakBannerWeek` was one; removed in U6, an old stored value is just ignored), so it never reaches the backup. The week start stays the key `weekStart` (`mon` or `sun`: Saturday was added in U6 and cut in U7, D84, so a stored `sat` reads as Monday; still use `WeekStart.isoWeekday`, never compare against `mon` to pick a weekday). A schema v4 is added only if the owner agrees (phase U0, Q34).
- **Sprint 5 docs (V0):** sprint 5's LOG-1 to LOG-3 (note icon, routine subtitle, one layout) are new rules that reuse the IDs of PRODUCT_SPEC's LOG-1 to LOG-3; they sit in their own subsection of section 5 and are cited as "LOG-1 (sprint 5)" until Q47 is answered (`brief.py LOG-1` prints both). Sprint 5 keeps **schema v3 and backup v3**; its per-install keys (`adsRemoved`, `rewardedCount`, `rewardedCountDate`) go in the `settings` table outside `AppSettings`, like the sprint 4 ones. The preset catalog test reads `docs/sprint5/presets.json` since V1 (a `type` per exercise: `PresetExercise.type`, Bodyweight is Reps only). The new application id (REL-2, V4) installs a second app beside the old one: remind the owner to export a backup from the old install first.
- **Sprint 4 wireframes:** copied from the git-ignored `docs/sprint4/wireframes-sprint4.zip` in U0, without the superseded Categories boards and the rejected `HomeAlt*` options. Several boards are wrappers (`HomeStreak`, `HomeHint*` import `Main`; `ExerciseLogEditSet`, `ExerciseLogHint`, `ExerciseLogDateHint` import `ExerciseLog`; `NewExerciseFromFilter` imports `NewExercise`; `DateTimeModalResumed` imports `DateTimeModal`): read the imported file. Screens 73 and 74 are preset data references, not app screens.
- **Device work (emulator, adb, screenshots, Android and release builds, integration and perf tests):** read `docs/DEVICE_NOTES.md` first. It holds the gotchas for the emulator on D:, launching seeded routes, downgrades, driving and screenshotting the emulator, on-device tests and signing.
- **DB tests:** `test/helpers/test_db.dart` (`TestRepos`, `at(...)`) runs on in-memory SQLite. `pumpApp` overrides `appDatabaseProvider` with an in-memory database.
- **Seed data (debug):** the seeder and its profiles live in `lib/debug/` (see Visual fidelity) and are reachable only in debug builds.
- **Icons:** use `AppIcon(AppIcons.x, size:, strokeWidth:)` with the wireframe's size and stroke. `AppIcons` copies the path data from `docs/wireframes`. Do not add an icon package.
- **Repository streams:** never use drift's `.watch()`; use `AppDatabase.watchTables` (drift's stream cache leaves a timer that breaks widget tests).
- **Rest timer:** the state is `RestTimerState` in `lib/domain/rest_timer.dart` (pure, endsAt-based); the app-global controller is `restTimerProvider`. Never count time down with a ticker. Since sprint 2 it has no duration or done state: idle shows the open exercise's rest time (`exerciseRestSecondsProvider`, pass it as `restSeconds`), a run past its end reads as idle, and `idle(completedAtMillis:)` marks a completion so `TimerAlerts.decide` keeps a due background alert. Tests that start the timer must reset it before ending (`stopTimer` in `test/features/log_test.dart`), or a pending `Timer` fails the test.
- **Exercise tabs (sprint 2):** Log, History and Graph are pages of a `PageView`, kept alive once built. In widget tests, pages that are not on screen count as offstage, so `find.text` only sees the visible tab. Steppers follow `LogRules.prefill` (`lib/domain/prefill.dart`), re-applied after each Add set.
- **Routine completions and Discard (sprint 3, T6):** `RunRepository.finish(at:)` records the completion in its own transaction (`RunRules.completes`); `discard()` deletes an untouched run only (`RunRules.canDiscard`, re-checked inside). Home's line comes from `latestWorkoutRoutineProvider`, the Calendar's from `CalendarRules.daySummary(completions:)`; both draw `RoutineLine` (`lib/shared/widgets/routine_line.dart`). A run screen with nothing done shows Discard, so tests that expect "Finish workout" need something done or a draft.
- **Streaks and Statistics (sprint 3, T7):** rules are pure in `lib/domain/streaks.dart` (`Weeks`, `Workouts.spans`, `StreakRules`) and `lib/domain/statistics.dart` (`StatisticsRules`: windows, buckets, ticks, ranking). Data: `statisticsRepositoryProvider` (`finishedInstants` for workouts, `watchWindow` for SQL totals and rankings; never load sets for statistics). The page is `lib/features/tools/statistics/statistics_screen.dart` (a period page). Its chart is `LolliPlot` with `LolliGeometry.statistics` (the cardio graph uses `LolliChart(geometry: LolliGeometry.cardio)`: wireframe 29's chart is smaller than the exercise graph's) (`lolli_chart.dart`; `LolliChart` is the graph geometry). **Every way of finishing an exercise must call `finishEntry(ref, id)`** (`lib/app/services/finish_entry.dart`). The Home banner and the Statistics streak card are gone (sprint 4, U6, STREAK-16).
- **Streak pill and sheet (sprint 4, U6):** `StreakRules.lastWeeks`/`sheet` (`StreakSheet`, with `trained` and `thisWeekOpen`) in `streaks.dart`; `streakSheetProvider` and `StreakPill` in `lib/features/streak/streak_pill.dart`, `showStreakSheet` in `streak_sheet.dart`. The pill is `MainPager`'s `actions` and is hidden at 0, so tests on a main page see it only with a streak (`find.text(Strings.streakPill(n))`). `finishedInstantsProvider` lives in `data/providers.dart`. `showAppBottomSheet(title: null, semanticLabel: ...)` opens an untitled sheet. A provider that reads "today" from the clock but rebuilds only on data changes must also watch `resumeCountProvider` (bumped on each resume), or it goes stale while the app is in the background.
- **Presets (sprint 4, U7):** rules and the bundled data are pure in `lib/domain/presets.dart` (`PresetCatalog`, kept equal to `docs/sprint5/presets.json` by a test: change both; `PresetRules.plan`/`count`/`toggle`). Loading is `presetRepositoryProvider.load(packs)`, add-only, one transaction through the normal repositories; never route presets through the backup import. The picker is `PresetPacksScreen` (`Routes.loadPresets`, and `Routes.firstRunPresets` for the U8 flow); the debug profile `presets` is screens 63 and 64. `CountTable` and `AppCheckbox` (`shared/widgets`) are shared with the import preview and the routine picker. Main empty pages show a second button through `EmptyState(secondaryLabel:)`.
- **First-run flow (sprint 4, U8):** `bootstrap` calls `InstallStateRepository.prepare` (`installStateRepositoryProvider`; rule `InstallRules.resolve` in `lib/domain/first_run.dart`) after the database opens: `AppDatabase.wasCreated` tells a fresh install (flow, and the region's units written to settings, `RegionDefaults`) from an upgrade (no flow). Unfinished flow = `Routes.firstRun` is the start route; an explicit `initialLocation` wins. `pumpApp` does not go through `bootstrap`, so widget tests start where they say; **integration tests on a fresh file database open on Welcome** (tap `Strings.skip`), and the emulator is en-US, so a fresh install there defaults to lb, mi and Sunday. Steps are separate pushed routes; end the flow only through `finishFirstRun` (sets `firstRunDone`, then `go(home)`). Welcome uses `AppBarLeading.none` (no button, no hard right). Replay tutorial is `resetTutorial()` + `push(Routes.firstRun)`. Seeder profile `firstRun` (59 to 62).
- **Hints and backup reminder (sprint 4, U9):** rules are pure in `lib/domain/hints.dart` (`HintRules.logDue`/`homeDue`, `HintVisit`, `BackupReminderRules`, `ExportAge`); state is `tutorialStateProvider` (`watchTutorial()` over the per-install keys), `backupReminderProvider` and `lastExportProvider` (`features/hints/hint_providers.dart`). A screen with hints mixes in `HintVisitState` and calls `visitHint(due, onShown:)` in build (one per visit, only while its route is current; the seen flag is written when a hint first shows). `onShown` runs after the frame, when the screen may be gone: read the repository in build, never `ref` inside the callback. Frame: `HintCard`/`HintTextButton` (`shared/widgets/hint_card.dart`, token `hintSurface`). Only a completed export calls `setLastExportAt` (never an import). **Tests:** a Log tab with a set shows H1 and a Home with a workout shows H4 unless the hints are seen: layout tests that measure rows call `TestRepos.seeAllHints()`; every seeder profile but `firstRun` and the `hint*` ones has them seen and an export on 21 Sep 2026.
- **Routines (sprint 2):** run rules are pure in `RunRules` (`lib/domain/routine_run.dart`); Done is derived from finished entries, never stored. The data side is `runRepositoryProvider` and the live `activeRunProvider` (`ActiveRun`). Starting, finishing and "next after Finish" go through `lib/features/routines/run_flow.dart`. A Log screen opened from a run is `Routes.exerciseInRun(id)` (`?run=1`). The pickers read `exerciseSummariesProvider` (hidden included) and `visibleSummariesProvider`. In the editor list, buttons inside a card need `container: true` (the list merges each item).
- **Stateful handlers:** compute from the *current* state inside `setState` (see `_update` in `log_tab.dart`), never from values captured in `build`; fast taps otherwise get lost.
- **Line boxes round to whole dp:** Flutter rounds every text line box to a whole logical pixel (12 px Manrope is 16.0 dp, CSS 16.39). It is accepted (S9): measure stacked text blocks relative to their neighbours in layout tests, not by absolute position far down a screen.
- **Line heights:** every `AppText` style pins its height (Manrope 1.366, mono 1.32, CSS `normal`). Never add a style without one: unset heights inherit Material 3's 1.43 from DefaultTextStyle and every line grows.
- **Borders take space:** the wireframes are CSS border-box. Widgets whose outline is painted over their padding (`Material` shapes, input borders) add `AppSize.border` to their padding; `Container` with a `BoxDecoration` border already does.
- **Measuring fidelity:** `CAPTURE_DIR=dir flutter test test/fidelity/capture_test.dart` renders every screen at 390×844 (real fonts, sample profiles, both themes) without an emulator. Robustness variants: add `CAPTURE_WIDTH=360|412`, `CAPTURE_TEXT_SCALE=1.3` or `CAPTURE_INSET=48`, and pick tests with `--name '^log \(dark'`. Run the variants one at a time; a shell loop around several runs failed spuriously. Every `_shot` name must be unique: a repeated name silently overwrites the earlier image.
- **Min-heights with borders:** markup rows without `box-sizing: border-box` (content-box) add their border to `min-height` (stacked set row: 32 + 1). `Container` constraints include the border, so add `AppSize.border`.
- **Semantics in cards:** an icon button inside a merged card must be its own node (`IconSquareButton` uses `container: true`), or its label covers the whole card.
- **Log date/time (sprint 3, T2):** the Log tab has no chips; `DateTimeButton` opens `showDateTimeModal` (`lib/shared/date_time_modal.dart`), reused by the cardio bottom bar in T8. Pass `hasStart: true` when a draft exists: Reset then reads "Reset to start" (DT-2, sprint 4). "Changed" is `LogRules.isTimeChanged(performedAt, createdAtMillis)` (A58); an unchanged new session is stamped at its first Add set. The Weight card's `kg | lb` switch is `UnitSwitch` in `StepperCard.headerTrailing`; it only sets the exercise's unit (the steppers hold kg).
- **Search rows and the page bar (sprint 5, V1):** Exercises and Cardio build their search line with `ListSearchRow` (`shared/widgets/list_search_row.dart`; `trailing:` is the category pill, capped so the field stays at least `minSearchWidth`). On Cardio the search is the first `TextField`, so tests that type in its New cardio sheet scope the finder to `AppBottomSheet`. The pager's lit page (bar, title, label, +, settled route) is `PagerRules.litPage` (`lib/domain/pager_rules.dart`): one segment, switching at 0.5 (FIX-37).
- **Log note and run header (sprint 5, V2):** the Log tab has no notes field: `NoteButton` at the end of the THIS SESSION row (only once there is a set, Q52) opens `showNoteSheet`; tests find it with `find.bySemanticsLabel(Strings.addNote)` (`editNote` when a note exists, dot key `noteDot`). The previous/next `RunStrip` is gone: a page opened from a run passes `RunTitle` as `AppScaffold.titleWidget` (exercise and cardio pages), which falls back to `AppBarTitle` without an active run. Tests look for `Strings.runPosition(...)` in the header and tap it to reach the run screen.
- **Release setup (sprint 5, V4):** id and namespace `com.kaselyakbence.workouttracker` (Kotlin package moved; `adb shell am start -n com.kaselyakbence.workouttracker/.MainActivity`). `AppInfo.version`/`build` must equal pubspec's `version:` (test), and About shows them; bump both for each upload. External links go through `linkOpenerProvider` (`url_launcher`; `pumpApp(links: FakeLinkOpener())`); the Legal notice row through `legalNoticeEnabledProvider` (`pumpApp(legalNotice: true)`). `flutter build appbundle` ends with "failed to strip debug symbols" on this machine (no SDK `cmdline-tools`); the `.aab` is fine. Without `android/key.properties` releases are debug-signed and cannot go to Play.
- **Ads gateway (sprint 5, V5):** rules in `lib/domain/ads.dart`; the interface `AdsGateway`, `MockAdsGateway`, `SampleAdBanner` and the providers (`adsGatewayProvider`, `adsAllowedProvider`, `adsRemovedProvider`) in `lib/app/ads/`. Screens read only `adsAllowedProvider` (ADS-1). `pumpApp(ads: FakeAdsGateway(banners: [...]))`; the default fake never fills. Debug forcing: `--dart-define=ADS_SCENARIO=delay=0,fill=always,height=90`; `ADS_MODE=live` throws at start in debug. The Remove ads row is the drawer's last row (tests: `inDrawer(Strings.removeAds)`); the drawer's column scrolls when it doesn't fit.
- **Banner slot (sprint 5, V6):** `BannerSlotHost` (`lib/app/ads/banner_slot.dart`) sits in `MaterialApp.router(builder:)` below the navigator, so everything in the navigator (routes, sheets, dialogs, menu, +) ends above it; while it shows the navigator has **no bottom inset** (`MediaQuery.padding.bottom` is 0). Never add a per-screen banner or space for it. Rules: `BannerRules` (`domain/ads.dart`); placement list: `BannerPlacement` (one line per hidden route). A raised bottom panel uses `BottomActionBar` (it drops its bottom padding with the banner and tells the separator row its surface); `BannerSlotScope.shownOf(context)` for anything else. Tests: `pumpApp(ads: FakeAdsGateway(banners: [BannerReady(...)]))` shows the slot (finder `ValueKey('bannerSeparator')`, ad `ValueKey('fakeBanner')`); `sampleView: true` draws the real creative. Screenshots: `CAPTURE_BANNER=50|56|90` puts it on every capture; the `banner ...` capture tests are boards 75, 76, 79 to 81, 85. A test that bootstraps the real app on Home must `pump(MockAdsRules.maxDelay)` before unmounting (the mock's request timer).
- **Support the developer (sprint 5, V7):** rules `SupportRules`/`SupportRow` (`domain/ads.dart`); counter keys `rewardedCount`/`rewardedCountDate` via `InstallStateRepository.watchRewardedCount`/`recordRewardedCompletion`; row `supportRowProvider` and flow `supportFlowProvider` (`features/settings/support_flow.dart`). The full-screen sample ad is the route `Routes.sampleAd` (`app/ads/sample_rewarded_ad.dart`), pushed only by the mock gateway; it counts down with a 1 s `Timer.periodic` (tests `pump(Duration(seconds: 1))`). `FakeAdsGateway(rewarded: [...])` returns scripted outcomes; add `fullScreen: true` to show the real screen. With ads allowed, Settings has the SUPPORT card above APPEARANCE: layout tests and captures of the no-ads boards set Remove ads on. The banner slot reads the *top* route's path (`ImperativeRouteMatch`), so pushed routes in `BannerPlacement.hidden` hide it.
- **Both looks (sprint 5, V8):** `test/app/both_looks_test.dart` pumps a screen with and without ads in one test: call its `unmount` (`pumpWidget(SizedBox())` plus a pump) between the two `pumpApp`s, or a timer from the first app fails the test. In a11y tests use `iOSTapTargetGuideline` (44 dp, the project minimum), not the Android 48 dp one.
- **Perfect streak (sprint 5, V3):** the rule is `StreakSheet.perfect` (`domain/streaks.dart`); the sheet draws the flame with `AppIcons.flameCentred` (`AppIcons.flame` is the off-centre original), the ring through `FlameSquare(ringed:)`, the timing in `PerfectStreakMotion`. The animation's ticker starts on the frame after the sheet's first build: tests pump `pump()`, `pump(16 ms)` and then measure from there. Seeder profiles `streakPerfect` and `streakPerfectOpen`.
- **Categories (sprint 3, T3):** there is no Categories page. The Exercises filter is `CategoryFilterPill` + `showCategoryFilterSheet` (`lib/features/exercises/category_filter.dart`), rows from `categoryFilterOptions` (`lib/domain/exercise_filter.dart`); the choice lives in the screen's state so it resets on open. Create and rename are in `CategoryPicker` (Rename mode) with the dialogs in `category_dialogs.dart`; hide and show in Settings > Categories (`Routes.settingsCategories`). Tests: `test/helpers/categories.dart` (`pickCategory`, `inSheet`).
- **Discard changes (sprint 4, U3, DISC):** an edit screen that should ask "Discard changes?" wraps its `AppScaffold` in `DiscardChangesGuard(hasChanges: () => ..., message: ...)` (`lib/shared/discard_changes.dart`) and sets `onLeadingPressed: () => DiscardChangesGuard.close(context)`, so the X, the edge swipe and system Back all go through one `PopScope`. `hasChanges` is read at close time (compare the form with the stored values; no setState per keystroke). Save/Hide/Delete use `context.pop()`/`go`, which bypass it. The dialog itself is `confirmDiscardChanges`.
- **Routine picker chips (sprint 4, U4, FIX-30):** the multi-select picker's chip is a `PickerFilter` (All, the built-in `cardio`, or a category) and its rows come from `pickerGroups` (`lib/domain/exercise_filter.dart`). The Cardio chip is not a category row. Category names go through `NameRules.validateCategory` ("Cardio" is reserved). `PillChip(icon:)` adds a leading icon; without one the label stays a plain `Text` (a `Row` overflows in the robustness test).
- **Editing a draft set (U3, FIX-33):** `EntryRepository.updateDraftSet`; the Log tab keeps `_editingSetId` (by id, so renumbering keeps the edit) and `SetRow(editing:, onEdit:)` draws the outline.
- **Entry date/time pickers:** use `pickEntryDate` / `pickEntryTime` (`lib/shared/entry_time_pickers.dart`); they keep the wall-clock time, apply zone rules and block future times (TIME-4/5, D22).
- **Sharing:** Home's share button and the share text are gone (HOME-5 removed, T1), with `ShareService` and `FakeShareService`. `share_plus` is used only by the export fallback in `backup_files.dart`.
- **Draft expiry:** call `purgeExpiredDrafts(ref)` (`lib/app/services/draft_expiry.dart`); it reads the retention setting from the store. `DraftExpiryWatcher` at the app root already covers launch and resume.
- **Import / Export entry points:** call `showImportExport(context)` (`lib/features/tools/import_export/show_import_export.dart`); Phase 7 replaces its body with the real modal.
- **Finders and lazy lists:** items built in a list's cache area count as offstage; use `find.text(x, skipOffstage: false)` for them. `tester.pageBack()` doesn't find our custom back button; tap `find.bySemanticsLabel(...)` instead.
- **Family providers with changing keys** (date ranges, months) start from loading each time the key changes. Keep the last value in the widget's state and show it while the new key loads, so the screen doesn't blank (see `CalendarScreen`).
- **Locale month names:** intl's en_GB writes `Sept`, not `Sep`. Build expected strings with `DateFormatter`, not by hand.
- **Backups:** the format lives in `lib/domain/backup/` (`BackupCodec` encode/decode+validate, `ImportPlanner` matching/merging, `IsoTime`). The data side is `BackupRepository` (`apply` is one transaction). File access goes through `backupFilesProvider`; tests use `pumpApp(files: FakeBackupFiles(toPick: …))`. Fixture: `test/fixtures/backup_v1.json`. Keep `AppInfo.version` equal to pubspec's version (a test checks it).
- **Rest-timer notifications:** `TimerAlerts.decide` (domain) decides; `TimerAlertsWatcher` at the app root applies it through `timerNotifierProvider`. Tests use `pumpApp(notifier: FakeTimerNotifier(...))`, and must walk real lifecycle transitions (resumed → inactive → hidden → paused), or Flutter asserts. To test real alerts on the emulator, use the normal app build (`flutter build apk --debug`). The screenshot build's fixed 2026 clock makes every alarm due at once. `adb shell appops set com.kaselyakbence.workouttracker SCHEDULE_EXACT_ALARM allow|default` toggles exact alarms. **Ongoing countdown (TIMER-12):** `TimerAlerts.ongoing` decides; the watcher calls `showOngoing`/`hideOngoing` (id 2, channel `rest_countdown`; the alert is id 1). The fake records them in `ongoingLog`/`ongoing`. On a device, `adb shell dumpsys notification | grep workouttracker` lists what is posted.
- **One `flutter test` at a time:** two concurrent runs crash the tool ("Deletion failed, errno 5" on `build/native_assets/windows/sqlite3.dll`). Retry after the other finishes; delete the `flutter_0*.log` crash files it leaves in the repo root.
- **Hidden-tap warnings are bugs in the test:** a "would not hit test" warning means the control sat under a bottom bar (360 dp, 1.3x) and the test never opened what it checks. `ensureVisible` (or scroll the list's own finder) first, then assert it opened.
- **Cardio vs Exercises:** `watchSummaries` / `watchHiddenSummaries` never return cardio activities (CARDIO-1); the Cardio area reads `watchCardioSummaries(hidden:)` (`lastDurationSeconds`). `exerciseSummariesProvider` (routines, runs, strip) merges both. A cardio draft has no sets: the run counts it through `ActiveRun.draftDurations` (pass it to `RunRules.canDiscard`).
- **Cardio area (sprint 3, T8):** `lib/features/cardio/`; pure rules in `lib/domain/cardio.dart` (`CardioDuration`, `CardioUnits`, `CardioLog`, `CardioRows`, `CardioGraph`, `CardioFieldEdits`, `CardioSessionEdit`). Labels and values read through `cardioTextProvider` (`lib/shared/cardio_text.dart`); session rows are `CardioSessionRows`. Routes `/cardio/:id` and `/cardio/:id/edit`; `ExerciseDetailScreen`, `EditExerciseScreen` and `EditSessionScreen` hand a cardio id to the cardio screens, so `Routes.exercise`/`exerciseInRun`/`editEntry` work for cardio too. The Log tab's state is `CardioLogController` (owned by `CardioDetailScreen`, created in `initState`): writes are serialised and save the latest values; opening never creates a draft; 00:00 deletes it. Fields-to-log changes are functions of the parent's *current* state (`CardioFieldsChange`), or fast taps get lost.
- **System gesture insets (NAV-16):** both `EdgeBackStrip` and the main pages' drawer edge (`AppScaffold.drawerEdgeDragWidth`) switch off when `MediaQuery.systemGestureInsetsOf(context).left > 0`.
- **Disk space (this machine):** C: is nearly full; the Flutter test compiler crashes writing to the temp folder. Run Flutter commands with `TMP` and `TEMP` set to `D:\AndroidAVD\tmp\flutter`.
- **Line endings:** `core.autocrlf=true`, so working-tree files are CRLF and git warns "CRLF will be replaced by LF" (harmless). Scripted edits must match either ending (normalise `\r\n` to `\n` before replacing). Python here defaults to cp1250: open files with `encoding='utf-8'` (or set `PYTHONUTF8=1`).
- **Startup:** `main.dart` calls `bootstrap(AppDatabase.open)` (`lib/app/bootstrap.dart`): it opens the DB, loads settings and returns the app, or `StartupErrorApp` (Try again) if the DB can't be opened. Integration tests bootstrap on a file DB the same way.
- **Heavy work off the UI thread:** backup encode/decode/plan go through `backgroundRunnerProvider` (`Isolate.run`). Build the task in a top-level function (`lib/app/services/backup_tasks.dart`), never as a closure inside a widget method: that closure captures `this`, which can't be sent to an isolate ("object is unsendable"). `pumpApp` runs tasks inline unless you pass `runner:`; the "in a real isolate" tests in `import_export_test.dart` use the real one.
- **Semantics on custom buttons:** a `Semantics(button: true, excludeSemantics: true)` wrapper must also pass `onTap:`, or TalkBack can focus it but not activate it. Put `button: true` *inside* `MergeSemantics`, never outside. `activatableButtonGuideline` (`test/helpers/a11y.dart`) enforces both in the a11y tests.
- **Locale / zone in tests:** `pumpApp(locale: 'en_US', zone: FixedOffsetZone(-240))`; en_US times use a narrow no-break space (`'6:30 PM'`).
- **Widget tests:** `pumpApp(tester, location:, db:, sound:)` uses a 390×844 viewport and a fake alert sound; `useTallView(tester)` for long screens (semantics finders only see on-screen widgets). Wrap direct repository calls in `db(tester, () => ...)` (that is `runAsync`; drift futures don't complete in fake async), and use `settle(tester)` after taps that load data. `test/flutter_test_config.dart` loads intl date data for every test.

## Swipe convention (NAV-10 to NAV-18, sprint 3)

One gesture layer implements this for the whole app (built in phase T4). **Every page declares its type** (main, detail, tabbed, period); never add per-page gesture code. A registry test fails when a route does not declare its type. **Hard right** = an edge swipe starting within about 24 dp of the left edge; **soft left/right** = a normal horizontal swipe in the content. Direction everywhere: right = earlier, left = later.

| Page type | Hard right | Soft left / right |
|---|---|---|
| Main page | opens the menu | neighbouring main page (drawer order, no wrap) |
| Detail page | back (same as the back arrow or X) | nothing, unless tabbed or with a period |
| Tabbed (exercise, cardio activity, Weight) | back | previous / next tab |
| History (all) | back to Tools | earlier / later week |
| Calendar | back to Tools | previous / next month |
| Statistics | back to Tools | earlier / later window |

- Main pages (built in U5, NAV-19 to NAV-26): the swipe loop is Home, Exercises, Cardio, Routines, Tools. Settings is a detail route the drawer **pushes** (back arrow; Q35). `MainPager` owns the one scaffold of the five pages: static header (menu, cross-fading title, the streak pill in `actions`, U6), the page bar and one shared + (fades towards Home, Tools and empty pages). Only the bodies are `PageView` pages. A main screen returns its **body**, not an `AppScaffold`; a page with a + wraps it in `MainPageBody(onAdd: ...)` (null = no +, e.g. its empty state). The + label lives in `mainPages` (`router.dart`) and is the FAB's tooltip: tests tap it with `find.byTooltip(Strings.newExercise)` etc. The + is always in the tree (opacity 0 and inert on Home/Tools): assert with `find.byType(AppFab).hitTestable()`, not `findsNothing`. Swipes start in the body (the header doesn't drag): test swipes at y ≈ 400 to 500, not on the title row.
- **Where it lives (T4):** `lib/app/gestures/`. Every route is an `AppRoute(type: PageType.x)` (`test/app/swipe_convention_test.dart` fails on a plain `GoRoute` and on a tabbed/period route it has no location for). Main routes are top-level `AppRoute.main` siblings that all show one `MainPager` (shared page key, list `mainPages` in `router.dart`: Home, Exercises, Cardio, Routines, Tools). `AppScaffold` does the rest: drawer edge on menu pages, `EdgeBackStrip` (= the leading button's action) on all others, `periodSwipe:` for period pages. Tabbed pages use `SwipeTabView`. In debug, `AppScaffold` asserts it matches the declared type.
- **Gesture-layer test gotchas:** with the pager, `scrollUntilVisible`/`drag` on `find.byType(Scrollable)` or `PageView` may hit the pager first; pass the list's own finder. Main pages are not built offstage (no implicit scrolling: offstage pages broke routine/home tests). Never `await router.push(...)` in a test: it waits for the pop.
- Scrollable areas win (chart, month pills, range chips); no page swipes while a drawer, dialog, modal or sheet is open (NAV-15).
- Respect the system gesture insets: with gesture navigation the system's edge swipe is Back; never trigger both (NAV-16). Edit screens with unsaved changes ask first (NAV-12).
- Every swipe has a visible alternative (NAV-18). Anything touching edge swipes or system gestures needs a check on the owner's phone (3-button navigation).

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
- Names: the **domain terms** in `PRODUCT_SPEC.md` section 1 are canonical (Exercise, Entry, Set, Workout, Draft, **Routine**, **Run** (the active workout started from a routine), and since sprint 3 **Cardio activity** (an exercise of type `cardio`, in its own Cardio area), **Field** (a preset or custom value a cardio activity logs besides duration), **Completion** (the stored record of a finished routine run) and **Streak** (consecutive weeks with at least one workout)), since sprint 4 **Preset pack**, **Hint** and **First-run flow**, and since sprint 5 **Mock ad**, **Ads gateway** and **Banner slot**. **Interval** is gone (sprint 3: a cardio session is one set of values). The UI says "session" for an Entry on exercise screens and "workout" for the derived Workout on Home.
- Database: UUID text primary keys, UTC epoch milliseconds plus a UTC offset for instants, kg for weights (metres and km/h for cardio). Never edit a shipped migration. **Schema version 3** (sprint 3) is the app's second migration (schema version 2, sprint 2, was the first): **never edit the shipped v1 or v2 schema definitions**; add the v2 to v3 step with migration tests (`DATA_MODEL.md`, Migrations).
- Backups: **export format version 3** (sprint 3, from phase T5; unchanged in sprint 4); the app exports version 3 and must keep importing version 1 and 2 files (`EXPORT_FORMAT.md`; keep the v1 and v2 fixtures forever).
- Money-path logic (units, grouping, drafts, import) must have unit tests before UI is built on it.
- Strings: user-facing text lives in one place (a `strings.dart` or ARB), not scattered through widgets.
- Accessibility: 44x44 minimum touch targets, semantic labels on icon-only buttons, text must survive a 1.3x font scale without clipping, contrast per `DESIGN_TOKENS.md`.
- Commits: small and conventional (`feat:`, `fix:`, `test:`, `docs:`, `refactor:`). One phase may span several commits; a phase ends with a commit "phase V<N>: <summary>" in sprint 5 ("phase U<N>" in sprint 4, "phase T<N>" in sprint 3, "phase S<N>" in sprint 2).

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

- Follow the current plan one phase at a time (sprint 5: `docs/sprint5/SPRINT5_PLAN.md`; sprint 4 used `docs/sprint4/SPRINT4_PLAN.md`, sprint 3 `docs/sprint3/SPRINT3_PLAN.md`, sprint 2 `docs/sprint2/SPRINT2_PLAN.md`, sprint 1 `docs/MVP_PLAN.md`). At the end of each phase: run the checks, write a short summary (what is done, what deviates, what is next), update `docs/DECISIONS.md`, then stop for review.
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
