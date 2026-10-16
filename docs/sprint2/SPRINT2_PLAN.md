# Sprint 2 plan

**Goal (D32):** the app has every function the owner personally uses. Scope: all 13 findings in `docs/TEST_NOTES.md`, routines. ~~Cardio logging~~: **moved to the next sprint (D45, 2026-10-16)**; the owner will re-specify it. Out of scope: release readiness, preset exercises, tutorials, Analysis and records.

Same working method as sprint 1: one phase at a time, each ending with `dart format .`, `flutter analyze` clean, `flutter test` green, a commit, a six-part report and a stop for review. Spec references are rule IDs from `docs/sprint2/SPEC_CHANGES.md` (SC) and `docs/PRODUCT_SPEC.md`. Wireframe numbers are in `docs/sprint2/SCREENS_SPRINT2.md` and `docs/wireframes/README.md`.

## 0. Coverage of the test notes

Every item in `TEST_NOTES.md` is handled. Statuses in that file are updated by the agent as each is fixed (`fixed`, never deleted).

| N# | Item | Rules | Phase |
|---|---|---|---|
| 1 | Remove Home "+" | HOME-6 removed | S1 |
| 2 | Timer resets after finishing | TIMER-9 | S2 |
| 3 | Rest time per exercise | EX-14, TIMER-1', 3', 4', 10 | S2 (timer logic), S4 (schema), S5 (UI and storage) |
| 4 | Weight unit per exercise | UNIT-2', 10, 11, 12, 6' | S4 (schema), S5 (UI and everywhere) |
| 5 | "+" under the navigation buttons | LAYOUT-1, 2 | S1 |
| 6 | End of lists unreachable | LAYOUT-1, 2 | S1 |
| 7 | Ongoing countdown notification | TIMER-12 | S6 |
| 8 | Swipe between exercise tabs | NAV-1, NAV-3 | S3 |
| 9 | Prefill set by set | LOG-3', 3a, 3b | S3 |
| 10 | Auto-start as a setting | TIMER-1', SET-9 | S2 |
| 11 | Timer shows 00:00 on opening an exercise | TIMER-9, 10 | S2 |
| 12 | Log tab loses state | NAV-2 | S3 |
| 13 | Finish exercise resets the timer | TIMER-11 | S2 |

New features: routines in S8. Cardio (S7) is **deferred to the next sprint** (D45).

## 1. Environment prerequisites (from the sprint 1 report)

- Free space on `C:` first (about 1.6 GB free blocked the Flutter test compiler). Workaround that worked: set `TMP` and `TEMP` to `D:\AndroidAVD\tmp\flutter` for Flutter commands.
- The existing emulator (2 GB guest RAM, gesture navigation) cannot show the 3-button navigation bar. For S1 (insets) and S6 (notifications) use **the owner's phone** (3-button navigation) or a second, lighter AVD. Stop the Gradle daemon (`android/gradlew --stop`) after builds.
- Budget real-device checks for anything touching the system: insets, notifications, sound, files, background work. The expensive sprint 1 bugs were the ones tests could not see.

## 2. Phases

### Phase S0: Merge the docs and prepare

1. Read everything (kickoff prompt order).
2. **Merge into the main docs** (the owner authorises this for sprint 2, documents only, no code):
   - `SPEC_CHANGES.md` into `docs/PRODUCT_SPEC.md` (replace the superseded rules, add the new ones, keep IDs);
   - `DATA_MODEL_V2.md` into `docs/DATA_MODEL.md`;
   - `EXPORT_FORMAT_V2.md` replaces `docs/EXPORT_FORMAT.md` (copy it over);
   - `SCREENS_SPRINT2.md` into `docs/SCREENS.md`;
   - `DECISIONS_SPRINT2.md` entries into `docs/DECISIONS.md` (sections 1, 2, 4, 6).
   Report a short list of what changed in each file. Stop for the owner to read it before any code.
3. Update `CLAUDE.md`: new domain terms (**Interval** for cardio, **Routine**, **Run**), the `docs/sprint2/` reading order, schema version 2 and export version 2, and the rule "never edit the shipped v1 schema".
4. Extend `docs/WIREFRAME_SAMPLE_DATA.md` use: extend the debug seeder with the sprint 2 profiles (see the appendix of that file).
5. Confirm the environment (section 1) and the baseline: all sprint 1 checks green.

Acceptance: docs merged, `CLAUDE.md` updated, nothing else changed, owner reviewed.

### Phase S1: Insets and Home (N1, N5, N6)

1. Fix `AppScaffold` so the reserved banner slot never swallows the bottom inset (LAYOUT-2), and position FABs 28 dp above the bottom safe-area edge (LAYOUT-1). Check `WireframeFabLocation`.
2. Un-skip `test/app/navigation_bar_insets_test.dart`; extend it to every screen that has a FAB or a long list (Exercises, Categories, Routines later, History (all), Hidden items, Calendar's last card, edit screens, Log bottom bar) with a 48 dp inset and a 0 dp inset.
3. Remove Home's "+" button (wireframe 1 updated); first-run Home unchanged.
4. Update the fidelity tests and screenshots for Home.

Acceptance: with 3-button navigation the "+" buttons and the end of every list are fully visible; **checked on the owner's phone**; Home has no "+"; the skipped tests pass.
Tests: insets tests as above; Home widget test.

### Phase S2: Rest timer behaviour (N2, N10, N11, N13, and the logic of N3)

1. Domain: `RestTimerState` has no "done" state. At zero it plays the sound or alert and returns to idle (TIMER-9). Idle display is derived from the open exercise (TIMER-10). Tests with a fake clock.
2. Setting `autoStartRestTimer` (default on) and the Settings switch row (wireframe 13; build the whole updated Settings layout now including the "Distance and speed" row, which does nothing until S7 or is hidden until then, agent's choice, logged).
3. Finish exercise resets the timer; the Unfinished sheet's "Save as finished" does not (TIMER-11).
4. Make the timer controller take the **rest time of the current exercise** from a provider that, until S5, returns the Settings default (so the S5 change is small).

Acceptance: after a countdown ends the bar shows the rest time immediately, on any exercise; with auto-start off, Add set does not start the timer; Finish exercise stops it.
Tests: state machine unit tests (running, pause, adjust, zero, reset, finish), widget tests for the bar and the Settings switch, background alert still scheduled and cancelled correctly.

### Phase S3: Exercise tabs and prefill (N8, N9, N12)

1. Replace the tab content rebuild with a page view that keeps all three tabs alive (NAV-2) and supports swipe (NAV-1). Graph chart gesture rule (NAV-3).
2. Prefill per LOG-3', 3a, 3b for strength exercises. Pure domain function `prefillForSet(lastSession, currentSets)` with tests.
3. Make the code ready for cardio intervals to reuse the same function (S7).

Acceptance: stepper values survive a round trip through History and Graph; swiping changes tab except on a scrollable chart; for the owner's Shrug example (last session 12, 12, 10, 10 at 24 kg) the sets start at 12, 12, 10, 10 and continue from the last added set beyond that.
Tests: prefill table tests (no history, fewer sets than last time, more sets, draft resume, changed value does not carry); widget tests for state preservation and swipe; chart-gesture test.

### Phase S4: Schema v2 and backup v2

1. drift schema version 2 and migration per `DATA_MODEL_V2.md` (all new columns and tables now, even though cardio and routines UI come later). Check the v1 `type` column for a `CHECK` first.
2. Repositories for the new fields (rest time, unit, cardio metrics, intervals, routines, runs), settings keys, effective-unit and effective-rest helpers.
3. Backup v2 per `EXPORT_FORMAT_V2.md`: export, import of versions 1 and 2, preview counts, merge rules, fixtures.
4. Migration and backup tests.

Acceptance: a database created by sprint 1 migrates with all data intact; a sprint 1 export imports; a v2 export round-trips.
Tests: all in `DATA_MODEL_V2.md` section 8 and `EXPORT_FORMAT_V2.md` properties. Keep the v1 fixture forever.
**Safety:** before the owner installs this build over their real data they should make an export (Settings > Import / Export). The agent says so in its report.

### Phase S5: Per-exercise rest time and weight unit (N3, N4)

1. **Rest time (EX-14):** Edit exercise row with minus/plus and "Use default rest time"; timer controller uses the exercise value; idle minus/plus saves it; running adjustments are one-off (TIMER-3').
2. **Weight unit (UNIT-10 to 12):** control in New exercise and Edit exercise (wireframes 4 and 26). Apply the effective unit everywhere an exercise's weight is shown or typed: Log steppers and input, set rows, History, Edit session, Graph, Home cards, Exercises list top set, Unfinished sheet, share text lines. Totals and body weight use the Settings unit.
3. Unit change is display only; add a test that changing a unit never alters stored kg.

Acceptance: an exercise set to lb shows lb in every place while Home's total stays in the Settings unit; a custom rest time is used by the next Add set and survives restart; "Use default rest time" returns it to the Settings value.
Tests: formatter and parser tests per effective unit; one test per screen/provider that shows weights (a table-driven test over kg and lb exercises); rest-time persistence; export/import carries both fields.

### Phase S6: Ongoing countdown notification (N7)

1. Ongoing notification with a live countdown chronometer while the timer runs; updated on adjust, removed on pause, reset, finish and zero (TIMER-12). Keep the existing "rest is over" alert.
2. No new permission, no foreground service. Graceful when notifications are denied.
3. **Real-device matrix** on the owner's phone: screen off, app backgrounded, app swiped away, notification swiped away (Android 14+), permission denied, silent mode, battery saver. Record results in `DECISIONS.md`.

Acceptance: the countdown is visible and accurate in the shade while the timer runs and disappears otherwise.
Tests: scheduler unit tests with a fake notification service for each state transition; manual matrix recorded.

### Phase S7: Cardio (deferred to the next sprint, D45)

> **Deferred to the next sprint (D45, owner 2026-10-16).** The owner found the cardio specification wrong. S7 is **not built in sprint 2**: after S6 the sprint continues with S8. The "Distance and speed" Settings row from S2 is hidden until then. The steps below are kept only as input for the next sprint's planning and will be rewritten with the new specification.


1. **Domain:** metric catalog, interval model, totals and maxima, interval text formatting (CARD-9), duration parsing and formatting (CARD-5), prefill for intervals (CARD-6). Unit tests first.
2. **Create and edit:** New exercise with Cardio type and field chips (wireframe 4); Edit exercise for cardio (30); metrics changeable later with values kept.
3. **Log screen (29):** Duration card, metric stepper cards, Add interval, interval list, notes, Finish; drafts, resume, expiry and banner/sheet text for intervals.
4. **History tab and Edit session** for cardio (29, plus the not-wireframed edit variant); delete with confirmation.
5. **Graph tab:** metric chips, totals vs maxima (CARD-10), empty state.
6. **Integration:** Exercises list right column (3), Home cards and tiles, History (all), Calendar, share text, workout grouping (CARD-11, 12).
7. **Settings:** "Distance and speed" unit setting active (CARD-4).
8. **Backup:** cardio round trip (already supported by S4; add fixtures).

Acceptance: the owner can create "Stairmaster" with Level and Calories, log two intervals, finish, see it on Home, History, Calendar and the Graph, and export and re-import it; a draft survives killing the app.
Tests: domain tests; repository tests; widget tests for the Log flow; round-trip test; screenshots against wireframes 29 and 30 in both themes.

### Phase S8: Routines

> Without cardio (D45): routines hold strength exercises only. The picker lists no cardio exercises, since none can be created.


1. **Data and domain:** routines CRUD, run lifecycle, derived item states, swap, skip, add, update-routine computation, expiry (ROUT-1 to ROUT-13). Unit tests first (state derivation, update-routine table tests, 12 h expiry with the fake clock).
2. **Routines list (31, 32), Routine screen (37) and editor (33)** including the multi-select picker and reorder; Drawer item enabled (2). Tapping a row on the Routine screen starts the run at that exercise (ROUT-14).
3. **Run screen (34)**, swap sheet (35), add-for-today, Finish workout dialog, start-conflict dialog; opening Log from a run and returning to the run after Finish (ROUT-5).
4. **Home card (36)** for the active run, together with the draft banner.
5. **Backup:** routines in export and import (S4 supports the storage; add UI-level checks).
6. **Previous/next strip (38)** on the Log screen when opened from a routine or run (ROUT-15). Finish exercise inside a run goes straight to the next exercise to do (D44, ROUT-5); when none is left it returns to the run screen.

Acceptance: the owner builds "Push day", starts it, logs two exercises, skips one, swaps one, adds one, finishes with "update routine", and sees the routine changed; killing the app mid-run loses nothing; the run disappears after 12 idle hours.
Tests: as above plus widget tests for skip/undo/swap and the dialog branches.

### Phase S9: Hardening and regression

1. **Fidelity audit** of every changed and new screen in dark and light, with the fidelity prompt; fix differences.
2. **Regression**: run the whole sprint 1 suite and the on-device happy-path test; add a routine path to the integration test (cardio: next sprint, D45).
3. **Accessibility** on the new controls (switches, chips, drag handles, swap/skip buttons need semantic labels and actions; 44 dp; 1.3x text at 360 and 412 dp).
4. **Performance** with the seeded 3,000-entry database plus routines.
5. **Real-device pass** (the owner's phone): insets on all screens, rest timer end to end with the notification and sound, swipe on a graph, routines walkthrough, backup export and import across a reinstall.
6. Update `docs/KNOWN_ISSUES.md`, mark every `TEST_NOTES` item `fixed` (or `won't do` with the owner's agreement), and write the sprint 2 report for the planner of sprint 3.

Acceptance: see the checklist below.

## 3. Definition of done for sprint 2

- [x] All 13 items in `TEST_NOTES.md` are `fixed`, or explicitly `won't do` with the owner's agreement. *(All fixed; the owner's phone checks are pending.)*
- [ ] Insets verified on a phone with 3-button navigation. *(Tests at a 48 dp inset pass; phone check open.)*
- [ ] Rest timer: idle after zero, per-exercise time, auto-start switch, reset on Finish, ongoing notification, all verified on the phone. *(Tests and emulator pass; phone check open.)*
- [x] Weight unit per exercise works in every place listed in UNIT-11 and totals stay in the Settings unit.
- [x] A database and an export from sprint 1 open and import correctly in the new version (tested with fixtures).
- [x] Routines work end to end as in the acceptance line of S8. (Cardio and S7: next sprint, D45.) *(Widget and on-device integration tests; the owner's walkthrough is pending.)*
- [x] Every new or changed screen was compared with its wireframe (dark) and checked in light. *(`docs/fidelity/SPRINT2_AUDIT.md`)*
- [x] `flutter analyze` clean; `flutter test` green; migration, backup round-trip and prefill tests present.
- [x] No network permission, analytics, ads or billing added.

## 4. Risks

| Risk | Mitigation |
|---|---|
| The v1 to v2 migration damages the owner's real data | Fixture-based migration tests; owner exports before installing; migration is additive only |
| Per-exercise unit missed in one screen (shows kg where lb expected) | Table-driven test over every weight-showing provider; manual pass in S9 |
| ~~Cardio entries break an assumption in Home, History or Calendar~~ | Moved to the next sprint with cardio (D45) |
| Swipe between tabs fights the chart scroll | NAV-3 rule and a gesture test; test on a phone |
| Ongoing notification unreliable on some phones | Accepted limitation (swipe-away); real-device matrix in S6 |
| Routine "done" detection confused by drafts or multiple entries | Derived from finished entries since the run start; unit tests for the edge cases |
| Scope creep into Analysis, presets, release work | They are parked (D32); log requests in `DECISIONS.md` |
