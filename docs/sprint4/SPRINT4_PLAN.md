# Sprint 4 plan

Phases are named U0 to U9 (the letter after sprint 3's T). Do them **in order**, one per session (two small ones at most). Every phase ends with `dart format .`, `flutter analyze` and `flutter test` clean, a commit "phase U<N>: <summary>", updated statuses in `docs/TEST_NOTES.md`, and the six-part report.

**Goal.** An app a stranger can pick up: the owner's phone-note fixes (TEST_NOTES 25 to 34), a static header with a page bar and a streak pill, a first-run flow with loadable presets, six one-time hints, and a backup reminder. **Out of scope:** ads, billing, consent, release readiness (name, package id, icon, privacy policy, Play listing), translated presets, personal records and Analysis, tappable streak dots. Log requests in the parked list in `docs/DECISIONS.md`.

| Phase | Title | Rules | TEST_NOTES |
|---|---|---|---|
| U0 | Documents and code checks (no code) | all | all (added) |
| U1 | Quick fixes and clean-ups | FIX-25, FIX-32, CLN-1 to CLN-3, DT-1, DT-2, STAT-10 | 25, 32 |
| U2 | Rounding and prefill | FIX-28, FIX-29 | 28, 29 |
| U3 | Editing a set and Discard changes | FIX-33, DISC-1, DISC-2 | 33 |
| U4 | Cardio in the routine picker, expiry completion | FIX-30, RC-1, RC-2 | 30 |
| U5 | Static header, page bar, fixed + | NAV-19 to NAV-26, FIX-26, FIX-27, FIX-34 | 26, 27, 34 |
| U6 | Streak pill and sheet | STREAK-10 to STREAK-16, FIX-31 | 31 |
| U7 | Preset loader and entry points | PRE-1 to PRE-13, CLN-4 | |
| U8 | First-run flow | RUN-1 to RUN-8 | |
| U9 | Hints, backup reminder, final polish | HINT-1 to HINT-4, BKP-1 to BKP-7, LIGHT-1 | 27 (hint) |

U1 to U4 are independent of each other. U6 needs U5 (the header). U8 needs U7 (the Start step opens the packs). U9 needs U5, U6 and U8.

## U0. Documents and code checks (no code changes)

**Work**
1. Merge `docs/sprint4/*` into `docs/PRODUCT_SPEC.md`, `docs/DATA_MODEL.md`, `docs/SCREENS.md`, `docs/DECISIONS.md` (sprint 4 decisions get the next free `D` numbers), `docs/TEST_NOTES.md` (items 25 to 34 from `TEST_NOTES_ADDITIONS.md`), `docs/WIREFRAME_SAMPLE_DATA.md` (sprint 4 appendix from `SAMPLE_DATA_SPRINT4.md`) and `docs/wireframes/README.md` (screens 54 to 74). Update `CLAUDE.md`. Keep the meaning identical; do not edit rules while merging. `EXPORT_FORMAT.md` stays at v3.
2. Answer the eight code checks (read only) and write the findings, each with a recommendation:
   1. Are the original number and unit of a weight recoverable from what is stored? (FIX-29b)
   2. How is the pager built, and can the header and + sit outside the page view? (NAV-22)
   3. Does Settings have a week-start setting, and with which values? (STREAK-15)
   4. Can import add to a non-empty database, or only replace? (PRE-13)
   5. Can bodyweight exercises be logged without weight, or with 0? (PRE-7)
   6. Does a category named "Cardio" exist anywhere? (FIX-30d)
   7. Do all listed cardio fields exist in the preset field list? (PRE-6)
   8. Is the settings store key and value or typed columns, and where would per-install state live? (`DATA_MODEL_V4.md` section 1)
3. List anything in the sprint 4 documents that is ambiguous or contradicts the current code.

**Acceptance:** a list of changes per file, the check findings, and no code diff. Stop so the owner can read it. If a check needs a migration or changes the scope, ask before going on.

## U1. Quick fixes and clean-ups

**Work:** FIX-25 (default category on New exercise), FIX-32 (Tools order), CLN-1 (no Type row on Edit cardio activity), CLN-2 (all chips 44 dp), CLN-3 ("Finish session", "Used by cardio activities."), DT-2 (reset label), STAT-10 (Statistics labels on grid lines).

**Acceptance**
- New exercise opened from a category-filtered list preselects it, falls back to None for a hidden or deleted category, and stays None from All (screens 58, 4).
- Tools tiles are in the new order (screen 6).
- Edit cardio activity has no Type row, Edit exercise still has one (screens 30, 26).
- The "+ New", custom field, Duration and "+ Custom field" chips are 44 dp, like the preset chips.
- The cardio Log button and the Settings hint use the new copy.
- The date dialog reads "Reset to start" when the exercise has sets, "Reset to now" otherwise, and still goes back to the first set's time (screen 72).
- Statistics y labels sit on their grid lines.

**Device check (owner):** none required.

## U2. Rounding and prefill

**Work:** FIX-28 and FIX-29, domain first with tests.

**Acceptance**
- 8 kg shows 17.6 lb, 88 lb shows 39.9 kg (screen 7), including a number being typed while the unit is switched.
- Switching back returns exactly the original value. A property test over many values shows no drift.
- The stepper suggestion comes from the last record's original number and unit, converted and rounded.
- If check 1 failed: stop and ask before adding columns. Any migration follows `DATA_MODEL_V4.md` section 6, with a reminder to export a backup first.

**Device check (owner):** Log screen with the unit switch on a real exercise.

## U3. Editing a set and Discard changes

**Work:** FIX-33, DISC-1, DISC-2.

**Acceptance**
- Every set of the unfinished exercise has a pencil (44 dp target) beside the X (screen 57).
- Tapping it loads the set into the steppers and highlights the row. Add set reads "Save set N", a Cancel button replaces the date button, and the date and time stay unchanged.
- Leaving the screen mid-edit drops the edit without a dialog.
- Edit exercise, Edit routine, Edit weight entry and Edit cardio activity ask "Discard changes?" only after a change, for the X, back and the edge swipe.

**Device check (owner):** edge swipe out of each of the four screens with and without a change (3-button navigation).

## U4. Cardio in the routine picker, expiry completion

**Work:** FIX-30, RC-1, RC-2.

**Acceptance**
- The picker has a built-in Cardio chip after All (screens 55, 56). It cannot be renamed, hidden or deleted. A category chip hides cardio. All shows EXERCISES and CARDIO groups only when both exist.
- A user category cannot be named "Cardio" (case-insensitive), with an inline error.
- A routine run that expires with at least one finished exercise records a completion dated the day of the last finished exercise. Home and Calendar show the routine line. A run with no finished exercise records nothing.

**Device check (owner):** add a cardio activity to a routine from the picker; leave a run overnight and look at Home.

## U5. Static header, page bar and fixed + (review after this phase)

**Work:** NAV-19 to NAV-26, FIX-26, FIX-27, FIX-34. Build the header container (menu, title, a slot for the pill that stays empty until U6), the page bar and the fixed + through the gesture layer. Settings leaves the loop.

**Acceptance**
- The five pages (Home, Exercises, Cardio, Routines, Tools) swipe in that order. The header and the + do not move. Only the title cross-fades and the body slides (screen 54).
- The page bar shows five segments, lights the current one, and half-lights two during a swipe.
- The + fades out on Home and Tools and keeps its place on Exercises, Cardio and Routines, with an accessibility label per page.
- Settings and every sub-screen are outside the loop and show no bar.
- Nothing fights the edge swipe, the drawer or the graphs (sprint 3 swipe table still passes).

**Device check (owner):** every swipe on a phone with 3-button navigation: the five pages in both directions, the edge swipe back from sub-screens, the drawer, Statistics and Weight graphs.

## U6. Streak pill and sheet

**Work:** STREAK-10 to STREAK-16, FIX-31, `weekStartsOn`. Window and streak maths in `domain/` with tests first.

**Acceptance**
- The pill reads "N week streak" with the flame icon, at the right end of the header on the five pages, hidden at 0, opening the sheet (screens 1, 40).
- The sheet shows the current and best streak and 12 dots (accent for trained, gray for missed, outline for the open this week, filled once trained), with the counter "N of 12" and the captions.
- Week start Monday, Sunday and Saturday change the boundaries (tests).
- The streak card is gone from Statistics and the Home banner is gone.

**Device check (owner):** a streak across a week boundary; the open-week dot turning into a filled dot after a workout.

## U7. Preset loader and entry points (review after this phase)

**Work:** PRE-1 to PRE-13. Bundled data from `presets.json` (map it to what the app can import), the add-only loader, the pack picker (screens 62, 63), the preview dialog (64), the Settings > Data row (order: Import / Export, Categories, Hidden items, Load presets, as in CLN-4, and flag it), and the Load presets button on the empty Exercises, Cardio and Routines pages.

**Acceptance**
- Routines ticks and locks Gym basics. Counts, "new" and "already exist" are right for the seeder profile in `SAMPLE_DATA_SPRINT4.md` section 3 (22 new, 2 exist, 6 cardio, 4 routines, 2 new categories).
- Items that exist are skipped (case-insensitive), routines point at existing exercises, loading twice adds nothing, and a failure rolls everything back.
- Loaded items are ordinary and can be hidden, renamed and deleted.

**Device check (owner):** load presets on a database with some data, then hide a preset exercise.

## U8. First-run flow

**Work:** RUN-1 to RUN-8, `firstRunDone`, `firstLaunchAt`, the Settings Help card with "Replay tutorial".

**Acceptance**
- A fresh install shows Welcome, Units, Start (screens 59 to 61), preselected units, a three-segment progress bar, and back and skip as specified. Start empty and skip both end on Home (screen 15). Load presets goes through screen 62 and ends on Home with data.
- An upgraded install never sees the flow.
- Units and week start written in the flow are the settings Settings shows.
- "Replay tutorial" reopens the flow, resets the hints and deletes nothing.

**Device check (owner):** uninstall and reinstall for a clean first run; install over an existing database for the upgrade case (export a backup first).

## U9. Hints, backup reminder and final polish (review after this phase)

**Work:** HINT-1 to HINT-4 (H1 to H5), BKP-1 to BKP-7 (H6, `lastExportAt`, snooze, Tools and Import / Export lines), LIGHT-1, and a full fidelity pass over every new and changed screen.

**Acceptance**
- Each hint shows once with "Got it", never in the first-run flow, one per screen visit, in the proposed order. Replay resets them.
- The backup card appears after 10 finished exercises or 14 days with no export, repeats when the last export is older than 84 days with the real age, and "Got it" snoozes it for 28 days. An export clears it and an import does not.
- Tools reads "Last exported N weeks ago" or "Never exported". Import / Export has the "Last exported" row.
- All sprint 4 screens match their wireframes in dark mode, are checked in light mode against the tokens, at 360 and 412 dp, at font scale 1.3, above a 48 dp bottom inset, and with TalkBack on the new controls.

**Device check (owner):** the hint sequence from a clean install; export, then wait out the thresholds with the debug clock.

## Coverage

Every TEST_NOTES item 25 to 34 and every rule ID in `SPEC_CHANGES.md` appears in a phase above. If you find a rule that no phase covers, add it to the closest phase and tell the owner.
