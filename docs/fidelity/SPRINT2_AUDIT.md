# Sprint 2 fidelity audit (phase S9)

Every screen that sprint 2 added or changed, compared with its wireframe markup (`docs/wireframes/*.dc.html`) in dark, and checked against the tokens in light. The fixed clock is Mon 12 Oct 2026, 17:00, with the `WIREFRAME_SAMPLE_DATA.md` profiles (sprint 2 appendix: `base`, `routineRun`, `routineLog`, `empty`).

**Method.**

- Captures of all 50 screen states in both themes come from `CAPTURE_DIR=… flutter test test/fidelity/capture_test.dart` (390 × 844 dp, real fonts).
- The layout tests (`test/fidelity/layout_test.dart`) pin each screen's drawn gaps and sizes to the markup values.
- The D: emulator was used for the run, swap, Log strip and Routines list (S8), and for the shade notification (S6).
- Robustness was checked separately (360/412 dp, 1.3× text, 48 dp inset, light).

**Result.** No new differences were found in the audit. Every screen matches its markup. The table lists the accepted differences, each with its reason.

| # | Screen | Result | Accepted differences |
|---|---|---|---|
| 1 | Home | Matches (no "+", S1) | none |
| 2 | Drawer | Matches the sprint 2 order (Routines second) | App name "Workout Tracker" instead of the drawn "Workout Log" (D19, Q1) |
| 4 | New exercise | Matches: Weight unit control and note, spacing as drawn | **No Cardio type**: cardio is deferred to the next sprint (D45) |
| 7 | Log | Matches | Bench Press's idle bar shows 02:00, the drawn 01:45 is from sprint 1. The sample's own rest time and TIMER-10 decide (S5 log). |
| 13 | Settings | Matches the switch row | The **"Distance and speed"** row is hidden until cardio (owner, D45) |
| 26 | Edit exercise | Matches: unit picker, rest time card, Use default | none |
| 29, 30 | Cardio exercise, Edit (cardio) | Not built | Deferred (D45) |
| 31 | Routines | Matches: cards 72 down and 12 apart, 52 dp play, 1.5 accent outline | none |
| 32 | Routines (empty) | Matches the shared empty state | none |
| 33 | Edit routine and delete dialog | Matches: 64 dp cards 8 apart, 6 under EXERCISES | The dialog is centred, like every dialog in the app; the markup places it at a fixed top |
| 34 | Routine in progress and Finish dialog | Matches: bars 8 and cards 12 below the progress, 68 dp cards 10 apart, dots, Undo pill | **To-do meta**: reads "never logged" where the sample exercises have no history; the wireframe invents "last 12 × 30 lb". **Finish dialog**: also lists "not done" items (A30), and is centred. |
| 35 | Swap exercise | Matches: 700 dp sheet, sunken search, section labels, radio rows | Opens with nothing selected (the wireframe pre-selects one to show the state) |
| 36 | Home with routine | Matches: 70 dp down, 12 above the draft banner | Home's workout details come from the profile's 17:00 entries |
| 37 | Routine (not started) | Matches: hint, 68 dp cards 10 apart, 60 dp play | none |
| 38 | Log from a routine | Matches: 52 × 44 arrows, 8 + 1 + 8 above the timer | none |

**Light mode.** All routine screens follow the token set. Accent outlines (31, 34, 36) use `accentText`, so they stay visible on white, as the draft banner already does. The accessibility tests check contrast on every routine screen in both themes.

**The 12-px line-height finding (S5), closed.** Flutter's text engine rounds every line box to a whole logical pixel at all sizes. Measured with Manrope at height 1.366:

| Font size (px) | Flutter (dp) | CSS (dp) |
|---|---|---|
| 11 | 15 | 15.03 |
| 12 | 16 | 16.39 |
| 13 | 18 | 17.76 |
| 14 | 19 | 19.12 |
| 16 | 22 | 21.86 |

Our styles are correct, and `dart:ui` exposes no switch to turn the rounding off. Changing heights per size would trade one rounding error for another, so the difference is accepted. It is at most 0.4 dp per line, and the layout tests measure stacked blocks relative to their neighbours.
