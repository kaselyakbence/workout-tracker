# Sprint 2 review 2 (after phase S9)

A visual fidelity and behaviour review of sprint 2: phases S4 to S9 in full, with S1 to S3 re-confirmed (`SPRINT2_REVIEW_1.md`). No new features. 2026-10-16.

**Setup:**

- **Emulator:** the `WorkoutTracker_390x844` emulator from `D:\AndroidAVD`, running the debug screenshot build (fixed clock Mon 12 Oct 2026 17:00, en_GB). Profiles `base`, `routineRun`, `routineLog` and `empty`, in dark and light. Each state was launched by route; the debug resolver now also opens routines by name and keeps `?run=1`. Screenshots are in `D:\AndroidAVD\tmp\s9\emu`. The AVD's "System UI isn't responding" dialog (low guest RAM) covered the first round; it was dismissed and the shots were retaken.
- **Widget captures** of all 50 states in both themes (`test/fidelity/capture_test.dart`).
- **Markup-measured layout tests** (`test/fidelity/layout_test.dart`).
- Everything ran on D:.

## 1. Fidelity: new and changed screens

Values are dp at 390 dp wide; the wireframe values come from the `.dc.html` markup. "Test" means a layout test asserts the value; "emulator" means checked on the emulator screenshot in both themes.

| Screen | Element | Wireframe value | App value | Status |
|---|---|---|---|---|
| 1 Home | "+" button | none | none | Match (test + emulator) |
| 2 Drawer | Item order | Home, Exercises, Routines, Categories, Tools; Settings at the bottom | same; Routines 208, Tools 320 | Match (test) |
| 2 Drawer | Header name | "Workout Log" | "Workout Tracker" | Accepted (D19, Q1) |
| 4 New exercise | Type options | Reps & weight, Reps only, Cardio | without Cardio | Accepted (D45) |
| 4 New exercise | Weight unit | label 12/600, 6 above a sunken 3-option track, note 12 muted | same | Match (S5 capture) |
| 4 New exercise | Gaps | handle 16, title 16, sections 16, buttons +24 | same | Match (S5) |
| 7 Log | Idle timer (Bench Press) | 01:45 | 02:00 (own rest time, TIMER-10) | Accepted (sample data, S5) |
| 13 Settings | Distance and speed row | present | hidden | Accepted (owner, D45) |
| 13 Settings | Units card | 296 with the row | 158 without it | Match for the shown content (test) |
| 26 Edit exercise | Unit picker | 6 under the label, 54 high, `surface` track, 1 px `line`, r 14 | same | Match (test + emulator) |
| 26 Edit exercise | Rest time card | 6 under the label, 124 high with the Use default button, padding 14/12, r 14 | same | Match (test + emulator) |
| 26 Edit exercise | Use default rest time | 44 high, r 12, 14/600 | same | Match (emulator) |
| 31 Routines | First card | top 72 (64 + 8), padding 16, r 18 | 72, 16, 18 | Match (test) |
| 31 Routines | Card gap | 12 | 12 | Match (test) |
| 31 Routines | Name / meta / preview | 17/700; 13 meta 3 below; 13 at line-height 1.4, 6 below | same | Match (test + emulator) |
| 31 Routines | Active card | 1.5 accent outline; meta in accent | same (`accentText` in light) | Match (emulator, both themes) |
| 31 Routines | Play button | 52 × 52, r 16, glyph 22 | same | Match (test) |
| 31 Routines | FAB | 60, r 20, 28 above the bottom | same | Match (test) |
| 32 Routines empty | Box, title, text, button | 96 r 30; 22/700 24 below; 15 at 1.5, 8 below; 56 high, 24 below | shared empty state | Match (emulator) |
| 33 Edit routine | Section header | EXERCISES 20 below the field, "N in order" 12 muted | same | Match (test) |
| 33 Edit routine | Rows | min 64, gap 8, 6 below the header, r 16, grip 44 (18), X 44 (16, stroke 2.2) | same | Match (test) |
| 33 Edit routine | + Add exercises | 52 high, 1.5 dashed `lineDashed`, r 14, 10 above | same | Match (emulator) |
| 33 Edit routine | Bottom bar | Save 54 accent; Delete 52, danger outline, 10 above | same | Match (emulator) |
| 33 Edit routine | Delete dialog | title 20/700, text 14 at 1.5, Cancel and Delete 52 | same; centred | Match; position accepted (centred dialogs) |
| 34 Run | Progress line | 14/600 at 64; "Started 17:00" mono 13 muted | same | Match (test) |
| 34 Run | Bars | 8 below, 6 high, r 3, gap 4; done accent, skipped `lineDashed`, to do `line` | same | Match (test + emulator) |
| 34 Run | Cards | 12 below the bars, min 68, gap 10, padding 8/8/8/14, r 16 | same | Match (test) |
| 34 Run | Status dot | 28; done accent with 14 check; to do 1.5 `lineStrong`; skipped 1.5 `lineDashed` with a dash | same | Match (emulator) |
| 34 Run | NEXT UP | 11/700, 0.08 em, accent, 2 above the name; card 1.5 accent | same | Match (emulator) |
| 34 Run | Swap / skip | 44 × 44, icons 20, gap 2 | same | Match (test) |
| 34 Run | Undo pill | min 44, padding 16, r 22, `lineStrong`, 14/600 | same | Match (test) |
| 34 Run | To-do meta | "Chest · last 12 × 30 lb" | "… · never logged" (no history in the sample) | Accepted (sample data) |
| 34 Run | Finish dialog | stacked: primary, outline, text "Keep training" | same; also lists "not done" (A30); centred | Match; text and position accepted |
| 35 Swap | Sheet | 700 high, padding 14/20/24, handle 40 × 4, 16 below | same | Match (S8 capture + emulator) |
| 35 Swap | Search, labels, rows | 48 on `bg`; 12/700 labels 14 and 18 above; rows min 60 with `hairline`, ring 24, dot 12 | same | Match |
| 35 Swap | Initial selection | Skull Crusher selected (demo state) | nothing selected | Accepted (the markup shows the state) |
| 36 Home | Routine card | top 70, padding 12/14, 1.5 accent, icon box 36 r 12, 14/700 and 12 muted, 12 above the banner | same | Match (test + emulator) |
| 37 Routine | Hint, cards | 14 muted at 64, 12 below; cards min 68, gap 10 | same | Match (test) |
| 37 Routine | Play FAB | 60, r 20, glyph 26 | same | Match (test + emulator) |
| 38 Log from a routine | Strip | arrows 52 × 44, 14/700 and 12 muted centre, 8 + 1 + 8 above the timer, ‹ in `lineDashed` when first | same | Match (test + emulator) |

**Light mode** (there's no light wireframe, so it was judged against the tokens): every screen above was checked on the emulator. The accent outlines use `accentText`, and the dots, bars and pills use their light tokens. The contrast guideline tests pass in both themes.

## 2. TEST_NOTES items marked fixed

| N# | Rule (SPEC_CHANGES) | Proof | Fully fixed? |
|---|---|---|---|
| 1 | HOME-6 removed | `home_test` "no + button"; layout test Home (1); emulator | Yes |
| 2 | TIMER-9 | `rest_timer_s2_test` (never stays at 00:00, a run ended while asleep reads idle); domain tests | Yes (phone check pending) |
| 3 | EX-14, TIMER-1', 3', 4', 10 | `per_exercise_settings_test` (idle −/+ stored, still there after leaving the screen; Edit exercise rest time and Use default); `exercise_rest_time` repository tests; **new**: Finish inside a run opens the next exercise idle at its own rest time | Yes (phone check pending) |
| 4 | UNIT-2', 10, 11, 12, 6' | `per_exercise_settings_test` covers every UNIT-11 place (Exercises list, Home cards and total, share text, Unfinished sheet, Log, History, Graph, Edit session, History (all)) and the "stored kg unchanged" case. **New**: the run screen's done and to-do metas in each exercise's unit | Yes (phone check pending) |
| 5 | LAYOUT-1, 2 | `navigation_bar_insets_test` at 48 and 0 dp (now 38 tests, including Routines, Routine, Run, Edit routine, Log from a run and the picker sheet) | Yes in tests; **3-button navigation can't be shown on the emulator**, phone check pending |
| 6 | LAYOUT-1 | same file, "lists end above the bar" | Yes in tests; phone check pending |
| 7 | TIMER-12 | `ongoing_notification_test` (11), domain tests (6), emulator: shown, ticking, pause and reset remove it, removed at zero even with the process killed, denied shows nothing | Yes (phone matrix pending) |
| 8 | NAV-1, NAV-3 | `exercise_tabs_test` swipe and chart tests; emulator | Yes (phone check pending) |
| 9 | LOG-3', 3a, 3b | `prefill_test`, `exercise_tabs_test` Shrug example; Review 1 tests | Yes |
| 10 | TIMER-1', SET-9 | `rest_timer_s2_test` auto-start off; Settings switch | Yes |
| 11 | TIMER-9, 10 | "another exercise opens at its rest time, not 00:00" | Yes |
| 12 | NAV-2 | `exercise_tabs_test` state kept across tabs | Yes |
| 13 | TIMER-11 | "Finish exercise stops the timer"; **new**: the same inside a run | Yes |

**Only partly fixed:** none. Every item is proven by tests. Items 2, 3, 4, 5, 6, 7 and 8 still need the owner's phone, because they touch insets, sound, notifications or gestures on real hardware.

## 3. Behaviour re-check

| Area | Status |
|---|---|
| Timer state machine | Covered (Review 1, S2, S5, S6). **Added:** Finish exercise inside a run resets the timer, and the next exercise opens idle at its own rest time (02:30). |
| Pre-fill set by set | Covered (Review 1: a changed value doesn't carry; beyond the last session it follows the previous set). Unchanged since. |
| Effective weight unit; totals in the Settings unit | Covered for every UNIT-11 place (`per_exercise_settings_test`, 13 tests) and UNIT-12 (Home lifted tile and share total in lb with a kg exercise). The Calendar day card shows no weights, so UNIT-12 doesn't apply there. **Added:** the routine run's metas. |
| Cardio totals vs maxima | **Not applicable:** cardio is deferred (D45). The S4 codec tests for cardio intervals stay. |
| Routine run states and the update-routine result | Covered: `routine_run_test` (18: states, Done over Skipped, NEXT UP, D44 next, neighbours, differences, update list with swaps, added and hidden, expiry); `run_repository_test` (13); `routines_test` (22 widget flows, including update, keep and Keep training, and "nothing done: no update"); the integration routine path on the emulator. |
| Version 1 backup import | Covered: `backup_v1.json` imports into a v2 database (`backup_v2_repository_test`); the v1 codec tests are unchanged and green; the v1 preview has no Intervals or Routines rows. |
| Migration from a v1 database | Covered: rows intact, trigger and indexes kept, the same structure as a fresh v2, reopening doesn't migrate again. **Added:** on a migrated v1 database, per-exercise unit and rest time save, a routine with a hidden exercise starts a run without it, a migrated draft shows as "in progress", and the export is version 2 with the routine. |

**Note for the owner (no change):** Done is defined by `finishedAt` (DATA_MODEL). An entry finished *during* a run counts as done even if its date was set earlier, for example "Save as finished" on an old draft. That follows the rule as written.

## 4. Code audit

| # | Finding | Action |
|---|---|---|
| F1 | Literal sizes in the routine and Home widgets (68, 64, 52, 36, 28, 6, 3, 700, 1.5) | **Fixed:** `AppSize.routineRowMinHeight`, `editRowMinHeight`, `playButton`, `stripArrowWidth`, `statusDot`, `progressBarHeight`, `pickerSheetHeight`, `iconBox`, `accentOutline`, and `AppRadius.progressBar`; the draft banner uses the same outline and box tokens |
| F2 | The exercise picker built every row up front (`ListView(children:)`); the list can hold all of a user's exercises | **Fixed:** `ListView.builder` over row builders |
| F3 | The run screen's list is `ListView(children:)` | No change: bounded by the routine's size, like the Log tab's set list |
| F4 | The debug route resolver dropped query parameters (so screen 38's `run=1` was lost) and couldn't open routines by name | **Fixed** (debug only): `/routines/@Name` and kept queries |
| F5 | Home's details for two entries at the same minute swap order between seeded runs | No change: ties break on the random entry id, so the order is stable for a given database |
| — | `DateTime.now()` outside Clock | None (the S6 notifier takes `nowMillis` from the Clock) |
| — | Hard-coded colours | None |
| — | Material defaults leaking | None new. `StackedDialog`'s text button is styled with tokens; the reorderable rows are `Material` cards with no drag shadow; switches, chips and pickers are the themed shared widgets |
| — | Semantics on new controls | Switch: label, toggled state, tap (S2). Picker chips: `PillChip`. Picker rows: checked or selected with a tap action. Drag handle: "Reorder {name}", and the card has Move up and Move down actions. Swap, skip, Undo and arrows: labelled buttons with tap actions; arrows report disabled. The done dot reads "Done". Guideline tests cover all of them in both themes. |
| — | Touch targets | Nothing under 44 (guideline tests: run 44, Undo 44, arrows 52 × 44, play 52 and 60, picker rows 60) |
| — | Lists and the bottom inset | Routines, Routine, Run, Edit routine, Log from a run and the picker sheet end above a 48 dp inset (new tests) |
| — | Logic in widgets | Run states, next, neighbours, differences and the updated list are in `RunRules` (domain); widgets only format. The Finish flow (`run_flow.dart`) calls the rules and the repository. |
