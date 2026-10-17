# Sprint 2 report: test notes and routines (for sprint 3 planning)

Written 2026-10-16 and updated 2026-10-18 (after Review 2) by the implementing agent, for the agent planning sprint 3 and for the owner. It is the technical half; **`SPRINT2_PRODUCT_SUMMARY.md`** is the product half (what changed for the user, decisions, ideas). Read it with:

- `docs/TEST_NOTES.md`: the owner's findings, all 13 now `fixed`;
- `docs/DECISIONS.md`: every deviation and decision, D32 to D45 and the S0–S9 log;
- `CLAUDE.md`: the repo rules and gotchas.

The sprint 1 report (`SPRINT1_REPORT.md`) describes the MVP; this one covers only what sprint 2 changed.

## 1. Where things stand

- **Status:** phases S0 to S6, S8 and S9 of `docs/sprint2/SPRINT2_PLAN.md` are done and committed. **S7 (Cardio) was not built**: the owner moved cardio as a whole to the next sprint because its specification is to be redone (D45, 2026-10-16).
- **Last commits:** "phase S9: hardening and regression", then "test: sprint 2 review 2" (`5357907`). App version `0.1.0+1`, database schema **v2**, backup format **v2** (reads v1 and v2).
- **Owner testing:** the owner tests release APKs (arm64, debug-signed, placeholder package id) on their own phone with their real history. Each phase report lists its phone checks. **None has been reported back yet**, so every TEST_NOTES item reads "fixed … owner's phone check pending".
- **Checks:**
  - `dart format`, `flutter analyze` and `flutter test` are clean and green (990 passed, 46 skipped; the skipped ones are the capture harness, which runs only with `CAPTURE_DIR`);
  - both on-device integration paths pass on the emulator (MVP path and routine path);
  - the profile-mode performance run passes.
- **Size:** about 21,800 lines of Dart in `lib/` (141 files, excluding generated code) and 13,000 lines of tests (64 test files plus 2 on-device tests). Sprint 2 changed 115 files, adding about 15,600 lines and removing 2,100.

## 2. What was built

Rule ids refer to `PRODUCT_SPEC.md`; sprint 2 changes are merged into it (S0).

| Phase | What | Test notes |
|---|---|---|
| S0 | The sprint 2 change records merged into the main docs | — |
| S1 | Bottom insets: lists, bottom bars and the "+" button respect the 3-button navigation bar (LAYOUT-1/2, one fix in `AppScaffold`); Home's "+" removed | 1, 5, 6 |
| S2 | Rest timer: back to idle at zero (never stuck on 00:00), Finish exercise resets it, "Start timer after each set" setting, the idle bar shows the open exercise's rest time | 2, 10, 11, 13 |
| S3 | Log, History and Graph as swipeable pages kept alive; set-by-set pre-fill from the last session (`Prefill`, `LogRules`) | 8, 9, 12 |
| Review 1 | Fidelity and behaviour review of S1 to S3 (`docs/fidelity/SPRINT2_REVIEW_1.md`) | — |
| S4 | **Schema v2** (the app's first migration, additive, one transaction, tested against the exact v1 schema) and **backup v2** (reads v1 forever) | storage for 3, 4 |
| S5 | Rest time and weight unit per exercise, everywhere an exercise's weights appear; totals and body weight stay in the Settings unit | 3, 4 |
| S6 | Ongoing countdown notification "Rest · {exercise}", ticked by the system, removed at zero even if the app is gone; no new permission, no foreground service | 7 |
| — | Cardio deferred (D45); "Distance and speed" hidden | — |
| S8 | **Routines:** list, routine screen, editor with drag reorder and a picker, the run (skip, swap, add for today, Finish workout with "update routine"), Home card, previous/next strip on Log, Finish exercise → next exercise to do (D44), 12-hour expiry | new feature |
| S9 | Fidelity audit (`docs/fidelity/SPRINT2_AUDIT.md`), routine path in the integration test, perf with routines, KNOWN_ISSUES, this report | — |
| Review 2 | Fidelity and behaviour review of S4 to S9 on the emulator in both themes (`docs/fidelity/SPRINT2_REVIEW_2.md`). No product problems. Fixed: literal sizes became tokens, the exercise picker list became lazy, the debug resolver opens routines by name. Added tests: sprint 2 features on a migrated v1 database, run metas in each exercise's unit, Finish inside a run resetting the timer, the picker above a 48 dp inset | — |

**Architecture added in sprint 2** (all following the sprint 1 layering):

- **Pure domain:**
  - `RestTimerState` without a duration or done state;
  - `TimerAlerts.decide` and `TimerAlerts.ongoing`;
  - `Prefill` and `LogRules.prefill`;
  - `ExerciseSettings.effectiveWeightUnit` and `effectiveRestSeconds`;
  - `ExerciseRules`;
  - `RunRules` (Done is derived from entries finished since the run started, never stored).
- **Data:**
  - the v1 → v2 migration;
  - `DriftRoutineRepository` and `DriftRunRepository`;
  - the `activeRunProvider` live snapshot (`ActiveRun`);
  - backup codec v2 and planner.
- **Shared widgets:** `InlineStepper`, `WeightUnitPicker`, `StackedDialog`, outlined `AppCard`, `AppFab` with any icon, the sunken `SearchField`, `SegmentedTrack.field`.

## 3. How development went

**Process.** Each phase followed the sprint 1 method: format, analyze and tests, a commit, a six-part report, and a stop for owner review. The owner answered between phases (most answers were "none"). They also made two mid-sprint scope decisions: S5 was done before S6 at the agent's suggestion, and cardio was deferred (D45).

**Tests first worked well for the risky parts.** The rules behind each feature were unit-tested before any UI was built on them:
- the migration (against `test/fixtures/schema_v1.sql`);
- the backup v1/v2 compatibility;
- pre-fill, timer states and alert decisions;
- the run rules.

When the screens arrived, the remaining bugs were about layout, accessibility and gestures, not behaviour.

**Visual fidelity was cheaper than in sprint 1.** The sprint 1 gotchas (line heights, border-box, content-box) are in `CLAUDE.md`, so new screens matched their markup on the first capture. The S9 audit found no new differences. One open finding was closed: Flutter rounds every text line box to a whole dp. That is an engine behaviour, accepted, and at most 0.4 dp per line.

**Bugs worth knowing about, and what they taught:**
- **Accessibility guideline tests keep paying off.** S8 found three problems this way:
  - buttons inside a reorderable card were swallowed by the card's merged semantics;
  - cards whose text sat in a separate merged node had an unlabelled tap target;
  - a list-builder context kept dark colours in light mode.
- **Emulator versus phone, again.** The emulator still can't show 3-button navigation, has no audio, and its GPU misses raster frames. Everything that touches the system (insets, notifications, sound, background) has passed tests and the emulator but **still needs the owner's phone**.
- **Environment:** C: is still nearly full. Every Flutter command runs with `TMP`/`TEMP` on D:. Shell heredocs mangle escapes, so edit scripts are written as files.

**Performance** (profile mode, emulator, 3,000 entries and 10 routines):

| Action | App's build time per frame |
|---|---|
| Exercises scroll | avg 0.8 ms, p90 1.0 ms |
| History (all) scroll | avg 0.5 ms |
| Routines list | avg 2.1 ms |
| Run of 10 exercises (Done derived from 3,000 entries) | avg 1.7 ms |

Raster misses (up to 6 of 66 frames on the routines list) come from the emulator's GPU, as in sprint 1. On the host, the run snapshot query takes about 23 ms.

## 4. Deviations and accepted differences (summary)

All are in `DECISIONS.md` (sprint 2 log entries S0 to S9) and `docs/fidelity/SPRINT2_AUDIT.md`. The ones a planner may trip over:

- **Cardio is not in the app** (D45). Already shipped and unused:
  - the `cardio_metrics` column and the `cardio_intervals` table (schema v2);
  - the backup v2 cardio fields;
  - the hidden `distanceUnit` setting.

  A re-specification may need schema v3 and backup v3; never edit v2.
- **Rest timer −/+:** idle −/+ saves the exercise's own rest time; running −/+ is one-off (TIMER-3').
- **Weight units:** an exercise's weights always use its effective unit; totals across exercises and body weight use the Settings unit (UNIT-11/12).
- **Routine runs:**
  - Done wins over Skipped;
  - "update routine" keeps only done items and is not offered if nothing was done;
  - hidden exercises stay in the routine;
  - "Finish it and start" ends the old run without the update question;
  - **Done is decided by `finishedAt`** (DATA_MODEL): an entry finished during the run counts even if back-dated, e.g. "Save as finished" on an old draft. Unchanged; listed for the owner in Review 2.
- **The ongoing countdown can be swiped away** on Android 14+ (accepted in TIMER-12).
- **Not wireframed and built minimally:**
  - the routine exercise picker;
  - the start-conflict dialog;
  - "Last exercise" in the strip;
  - the "Workout" title for a run of a deleted routine.

## 5. Open items carried into sprint 3

**Re-specify and build cardio** (D45). The draft is still in `PRODUCT_SPEC.md` section 18 and screens 29 and 30, marked as not current. The sprint 2 plan's S7 lists what it touched:
- domain;
- New/Edit exercise;
- Log, History, Graph;
- Home, History (all), Calendar and share;
- the Settings unit;
- backup.

Q14 (importing the owner's 3 old Stairmaster sessions) waits for it.

**Owner's phone checks** (all phases; summarised in `KNOWN_ISSUES.md`):
- **S1:** insets with 3-button navigation.
- **S2:** timer idle after zero, auto-start switch, reset on Finish.
- **S3:** swipe on a graph.
- **S4:** migration of the real database. **Export a backup first.**
- **S5:** per-exercise unit and rest time.
- **S6:** the notification matrix (screen off, background, swiped from recents, notification swiped away, permission denied, silent mode, battery saver).
- **S8:** the routine walkthrough.

**Definition of done for sprint 2** (`SPRINT2_PLAN.md` section 3): the items that tests can prove are met. The phone-only items (insets on a phone, timer and notification end to end) are open until the owner reports.

**Owner decisions still open** (DECISIONS section 4):
- Q1: name, package id and icon;
- Q3: privacy policy URL;
- Q4: Play testing requirements;
- Q6: backup reminders;
- Q12: Android cloud backup;
- Q14: Stairmaster import.

**Parked ideas** (D32, DECISIONS section 6):
- Analysis and personal records;
- routine targets and run history;
- preset exercises;
- tutorials;
- release readiness;
- swiping between the main drawer pages.

## 6. Environment constraints (the build machine)

Unchanged from sprint 1 (`SPRINT1_REPORT.md` section 7):

- **C: is nearly full.** Run Flutter commands with `TMP`/`TEMP` on `D:\AndroidAVD\tmp\flutter`.
- **The emulator:**
  - lives on D: and has 2 GB of guest RAM;
  - uses gesture navigation and has no audio;
  - is quiet enough to use about 3–5 minutes after boot.
- **Gradle:** stop the daemon after builds.
- **Emulator installs:** it holds builds up to versionCode 5500, so emulator builds need a higher `--build-number` or a `pm uninstall`. Phone builds stay at 2001 (arm64).
- **The low-RAM AVD** sometimes shows "System UI isn't responding" during long screenshot runs; tap Wait and retake.

## 7. Installing on the owner's phone

The current phone build is `build/WorkoutTracker-S8-arm64.apk` (S9 and Review 2 changed only tests, debug tools and docs). It installs over the sprint 1 app without data loss: the same package id and signing key (debug key, no `key.properties`) and the same versionCode 2001. The first launch migrates the database to v2. The sprint 1 app can't open a v2 database or import a v2 backup, so **export a backup in the sprint 1 app first**. To go back: uninstall, reinstall `WorkoutTracker-0.1.0-arm64.apk`, and import that backup.
