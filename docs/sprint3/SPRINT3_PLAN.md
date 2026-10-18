# Sprint 3 plan

**Goal (D46):** the owner's phone-testing items (TEST_NOTES 14 to 24) and **cardio, redesigned** (its own area of the app, preset plus custom fields, one set of values per session). The sprint 2 phone checks all passed. Out of scope: backup safety, Analysis and personal records, presets, tutorials, release work.

Same method as before: one phase at a time, each ending with `dart format .`, `flutter analyze` clean, `flutter test` green, a commit, a six-part report and a stop for review. Rule references are to `docs/sprint3/SPEC_CHANGES.md` (SC) and `PRODUCT_SPEC.md`. Wireframe numbers are in `docs/sprint3/SCREENS_SPRINT3.md` and `docs/wireframes/README.md`.

## 0. Coverage of the test notes

Items 1 to 13 are **verified on the owner's phone** (mark them `verified`). New items are in `TEST_NOTES_ADDITIONS.md`.

| N# | Item | Rules | Phase |
|---|---|---|---|
| 14 | Share button | HOME-5 removed | T1 |
| 18 | Finish dialog emphasis | ROUT-9' | T1 |
| 15 | Date/time modal on Log | LOG-1', 11, 12 | T2 |
| 19 | `kg \| lb` switch on weight input | UNIT-13 | T2 |
| 23 | Categories: filter, rename, hide | CAT-1 to 6 | T3 |
| 16 | Swipes | NAV-10 to 18 | T4 |
| 17 | Routine done shown | ROUT-16, HOME-2', HOME-13, CAL-4' | T6 (storage in T5) |
| 22 | Discard a started routine | ROUT-17 | T6 |
| 20 | Streaks | STREAK-1 to 5 | T7 |
| 21 | Statistics tool | STATS-1 to 7 | T7 |
| 24 | Cardio as its own area | CARDIO-1 to 15 | T8 |

## 1. Environment prerequisites (unchanged)

- Free space on `C:`; run Flutter commands with `TMP` and `TEMP` on `D:\AndroidAVD\tmp\flutter`.
- The emulator cannot show 3-button navigation, has no audio, and is slow in its first minutes. Stop the Gradle daemon after builds.
- Anything that touches the system (insets, edge swipes, notifications, sound, files) needs the owner's phone (3-button navigation). List exactly what to test at the end of each report.

## 2. Phases

### Phase T0: Merge the docs and prepare
1. Read everything (kickoff prompt order).
2. **Merge** (documents only; the owner authorises this): `docs/sprint3/SPEC_CHANGES.md` into `docs/PRODUCT_SPEC.md` (replace superseded rules; delete the sprint 2 cardio draft, section 18 and CARD-1 to 15; remove EX-13); `DATA_MODEL_V3.md` into `docs/DATA_MODEL.md`; `EXPORT_FORMAT_V3.md` replaces `docs/EXPORT_FORMAT.md`; `SCREENS_SPRINT3.md` into `docs/SCREENS.md` (remove the superseded screens 5, 17, 27); `DECISIONS_SPRINT3.md` entries into `docs/DECISIONS.md`; `TEST_NOTES_ADDITIONS.md` into `docs/TEST_NOTES.md` (also mark items 1 to 13 `verified`). Report what changed per file and stop for the owner to read it before any code.
3. Update `CLAUDE.md`: the swipe table (NAV-17), new terms (**Field**, **Completion**, **Streak**, **Cardio activity**), schema 3 and export 3, "never edit shipped v1/v2 schemas".
4. Extend the debug seeder profiles per the sprint 3 appendix of `docs/WIREFRAME_SAMPLE_DATA.md` as each screen is built.
5. Confirm the environment and a green baseline.

Acceptance: docs merged, `CLAUDE.md` updated, nothing else changed.

### Phase T1: Share button and dialog emphasis (N14, N18)
1. Remove Home's share button and the share-text code (wireframe 1).
2. Swap the emphasis in the Finish workout dialog (wireframe 34).
3. Update fidelity tests and screenshots for Home and the dialog.

Acceptance: Home has no share button; the dialog's primary button is "Finish, keep routine as it was".
Tests: widget tests for both changes.

### Phase T2: Log screen: date/time modal and unit switch (N15, N19)
1. Remove the date/time chips from the Log screen; add the **date/time button** beside a narrower Add set, the **modal** (wireframe 41), the accent dot and the changed header (wireframe 42). Same button in the cardio bottom bar when cardio is built (T8).
2. Drafts keep the chosen time; "changed" marker per LOG-12; no future dates; Edit session unchanged.
3. **`kg | lb` switch** in the Weight card header: sets the exercise's unit and converts the number shown (UNIT-13). Pure conversion function with tests.
4. Verify the Log screen fits a longer set list at 360 dp and at 1.3x text.

Acceptance: five or more sets fit on a 390 dp screen; a changed time is marked and survives leaving and resuming; switching to lb converts 39.92 kg to 88 lb and the exercise then shows lb in History and Graph; stored kg unchanged.
Tests: conversion round trips; draft time persistence; widget tests for the modal and the switch; accessibility labels and 44 dp targets.

### Phase T3: Categories rework (N23)
1. Remove the **Categories page**, its drawer item, empty state and the Edit category sheet (CAT-1). Update the drawer (wireframe 2) and the main-page list.
2. **Filter on Exercises:** the pill under the search field and the **filter sheet** (CAT-2; wireframes 3, 48, 49); the filter resets to All when the screen is opened; combines with search.
3. **New and Edit exercise:** the **"+ New"** chip opens the New category dialog (CAT-3; wireframe 50); the **Rename** mode and the Rename category dialog (CAT-4; wireframes 4, 26, 51).
4. **Settings > Categories** with a switch per category (CAT-5; wireframe 52); the Hidden items screen now lists exercises only (wireframe 28).
5. Repository: rename and hide/show categories; hidden categories keep their exercises' link (EX-11).

Acceptance: with 8 categories any one is selectable in two taps without horizontal scrolling; rename and hide work and persist; hidden categories vanish from the filter and chips and come back when switched on; no dead links to the removed page.
Tests: filter plus search combinations; rename uniqueness (EX-10); hide/show; widget tests for the sheet, rename mode and the Settings switches; migration of nothing (no schema change).

### Phase T4: Swipe convention (N16)
1. A single gesture layer implementing NAV-10 to NAV-18: main pages as a pager in drawer order (Home, Exercises, Cardio\*, Routines, Tools, Settings; \*added when built), edge swipe as back on detail pages and as the menu on main pages, tabbed pages including **Weight**, period pages History (all) and Calendar. Statistics and Cardio plug in later using the same layer.
2. Scrollable areas win (NAV-15); no swipes under dialogs, sheets or the drawer; respect the system gesture insets (NAV-16).
3. Edit screens with unsaved changes ask before an edge swipe discards.
4. A registry test that fails when a route does not declare its page type.

Acceptance (on the owner's phone with 3-button navigation): each row of the table in SC A3 behaves as written; no conflicts with the graph, month pills or the drawer.
Tests: widget tests per page type with simulated drags; the registry test; gesture-conflict tests (chart inside a tabbed page).

### Phase T5: Schema v3 and backup v3
1. Migration per `DATA_MODEL_V3.md` (new column and three tables, drop the unused `cardio_intervals` after checking it is empty).
2. Repositories: cardio fields and values, entry duration, routine completions, the `streakBannerWeek` setting.
3. Backup v3 per `EXPORT_FORMAT_V3.md`: export, import of versions 1, 2 and 3, preview counts, merge rules for cardio fields, fixtures for all three versions.

Acceptance: a real sprint 2 database migrates with all data intact; sprint 1, 2 and 3 exports import; v3 round-trips.
Tests: everything in `DATA_MODEL_V3.md` section 9 and the properties in `EXPORT_FORMAT_V3.md`.
**Safety:** the owner exports a backup before installing this build.

### Phase T6: Routine records and discard (N17, N22)
1. Record a **routine completion** on Finish workout with at least one exercise done (ROUT-16).
2. Home's **routine text line** replacing the "DETAILS" label and the plain state (HOME-2', HOME-13; wireframes 1, 53); Calendar's day-card line (CAL-4'; wireframe 10).
3. **Discard workout** (ROUT-17; wireframe 43): the bottom button switches between Discard and Finish; confirmation dialog; deletes the run only.
4. Completion matching and edge cases tested (several completions, run past midnight, deleted or renamed routine).

Acceptance: finish a routine with a skipped exercise and Home and Calendar show its name; renaming or deleting the routine keeps the old name; a fresh run offers Discard and logging one exercise turns it into Finish workout.
Tests: completion window matching tables; discard rule tests (nothing done, draft in progress, done); widget tests for Home (both states), the Calendar card and the run screen.

### Phase T7: Streaks and Statistics (N20, N21)
1. Domain: weekly counts, qualifying weeks, current and best streak (STREAK-1 to 3) with the week-start setting; table tests including the current-week grace rule.
2. Statistics queries: totals, buckets, ranking, windows (STATS-3 to 6) without loading every set into memory.
3. **Statistics page** (wireframe 39) with range chips, period buttons, streak card, totals, chart, ranking, swipes per NAV-14; the Tools tile (wireframe 6).
4. **Streak banner** (wireframe 40, STREAK-4): floating at the bottom, auto-dismiss after 5 seconds, tap to dismiss, once per week.

Acceptance: streak numbers match a hand count on seeded data; totals match History for the same window; soft swipes move the window by its length; the banner appears once for a qualifying first exercise of a week, floats at the bottom and disappears after 5 seconds.
Tests: streak tables (gaps, week start Mon/Sun, grace rule, cardio counted once built); statistics window and bucket tests; performance with 3,000 seeded entries; widget tests for the page and the banner (timer with fake async).

### Phase T8: Cardio v2, its own area (N24)
1. **Domain:** field catalog, custom field validation, duration parsing and formatting, prefill from the last session, history rows, graph series (CARDIO-3 to 9). Tests first.
2. **Menu and list:** the **Cardio** drawer item and main page (wireframes 2, 45), empty state (46), **New cardio activity** sheet (47); cardio activities never appear in Exercises and New exercise has no cardio type; no categories.
3. **Fields:** presets and custom fields, the Custom field sheet, hide and show fields (CARDIO-10; wireframes 30, 44).
4. **Activity page** (wireframe 29): Duration card, field cards, notes, Finish and the date/time button; draft behaviour and banner/sheet text (CARDIO-7); History rows; Edit session (cardio); Graph.
5. **Integration (CARDIO-11, 12, 13):** Home cards and tiles, History (all), Calendar, Statistics (workouts, sessions, ranking by name), streaks, routines (picker with two groups, previous/next strip, Finish advancing), Hidden items (cardio activities), name uniqueness across exercises and cardio, Settings "Distance and speed" visible again.
6. Plug the Cardio page into the main-page pager and the swipe layer (NAV-11, NAV-13).
7. **Backup:** cardio round trip and fixtures (supported since T5).

Acceptance: the owner creates "Stairmaster" with Level, Calories and a custom field "Floors" in the Cardio area, logs a session, finishes it, sees it on Home, History, Calendar, the Graph and Statistics, edits and deletes it, adds it to a routine, exports and re-imports it; a draft survives killing the app; Exercises never shows it.
Tests: domain tests; repository tests; widget tests for the Log flow and the lists; round trip; screenshots against wireframes 29, 30, 44 to 47 in both themes.

### Phase T9: Hardening and regression
1. **Fidelity audit** of every changed and new screen in dark and light; fix differences.
2. **Regression:** the whole earlier suite, both on-device integration paths, plus a cardio path, a statistics path and a category-filter path.
3. **Accessibility:** the switches, chips, the date/time button, the `kg | lb` switch, the filter pill and sheet, custom field controls, Statistics buttons; 44 dp targets; 1.3x text at 360 and 412 dp.
4. **Performance:** Statistics and streak queries, Home and History with the 3,000-entry seed plus cardio sessions.
5. **Real-device pass** on the owner's phone: every swipe in SC A3, the Log screen with many sets, the unit switch, the category filter, Finish and Discard, the streak banner (5 seconds), a cardio walkthrough, export and import across a reinstall.
6. Update `docs/KNOWN_ISSUES.md`, set every `TEST_NOTES` item to `fixed` (or `won't do` with the owner's agreement), and write the sprint 3 report for the planner of sprint 4.

## 3. Definition of done for sprint 3

- [ ] Every `TEST_NOTES` item (1 to 24 and any new) is `fixed`, `verified` or an agreed `won't do`.
- [ ] Phone verification of the sprint 3 swipes, insets and the Log screen on a phone with 3-button navigation.
- [ ] The Log screen fits a longer session; the unit switch converts and persists per exercise.
- [ ] A real sprint 2 database migrates to v3 with nothing lost; v1, v2 and v3 backups import; v3 round-trips.
- [ ] The Categories page is gone; the filter, rename and hide work as in CAT-2 to CAT-5.
- [ ] Routine completions show on Home and Calendar; Discard works only on an untouched run.
- [ ] Streaks and Statistics match hand-counted data; the banner floats, lasts 5 seconds and appears once per week.
- [ ] Cardio works end to end as in the acceptance line of T8 and never appears in Exercises.
- [ ] Every new or changed screen was compared with its wireframe (dark) and checked in light.
- [ ] `flutter analyze` clean; `flutter test` green; no network permission, analytics, ads or billing added.

## 4. Risks

| Risk | Mitigation |
|---|---|
| The migration damages real data | Fixture-based tests; owner exports first; additive migration; the dropped table is checked empty |
| Swipe conflicts (charts, month pills, drawer, system back gesture) | One gesture layer with the priority rule; per-page tests; checked on the owner's phone |
| The main-page pager breaks state or the drawer jump | Stateful shell route; tests for returning to a page and for the drawer jump; the pager list changes twice (Categories out in T3, Cardio in at T8) |
| Statistics queries slow with five years of data | Aggregate in SQL, windowed; performance test on the seed |
| Streak or completion edge cases (week boundaries, midnight, renamed routines) | Table tests listed in T6 and T7 |
| Removing the Categories page leaves dead links or missing management | T3 acceptance names every function (create, rename, hide, filter); link check in tests |
| Cardio redesign misses a place that assumed sets or exercises | T8 step 5 lists every integration point; mixed-workout integration test; "never in Exercises" test |
| Scope creep (records, backup reminders, presets) | Parked (D46); log requests in `DECISIONS.md` |
