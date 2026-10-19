# Sprint 3 fidelity audit (phase T9)

Every screen that sprint 3 added or changed, compared with its wireframe markup (`docs/wireframes/*.dc.html`) in dark, and checked against the tokens in light. 2026-10-19. Sprint 3 review 1 (`SPRINT3_REVIEW_1.md`) already measured the T1 to T7 screens element by element; this audit re-checks them and adds the T8 cardio screens, which had no independent review.

**Method.**

- **Captures:** `CAPTURE_DIR=… flutter test test/fidelity/capture_test.dart`, every state at 390 × 844 dp with the real fonts and the sample profiles (fixed clock Mon 12 Oct 2026 17:00), both themes. 176 PNGs in `D:\AndroidAVD\tmp\t9cap`.
- **Layout tests:** `test/fidelity/layout_test.dart` pins drawn gaps and sizes to values computed from the markup (CSS border-box). New in T9: 44 Custom field sheet, 46 Cardio empty, 47 New cardio activity (sheet frame), the cardio Graph.
- **Emulator:** `WorkoutTracker_390x844` from `D:\AndroidAVD`, the debug screenshot build, Europe/Berlin: Cardio list (45, dark), Cardio activity Log and Graph (29, light). Screenshots in `D:\AndroidAVD\tmp\t9emu`.
- **Robustness (not fidelity):** 360 and 412 dp at 1.0 and 1.3x text, a 48 dp bottom inset, light mode: `full_app_robustness_test`, `routines_robustness_test`, `navigation_bar_insets_test`, the a11y tests.

## Findings fixed in T9

| Screen | Element | Wireframe | Before | Now |
|---|---|---|---|---|
| 29 Cardio Graph | Chart card | 14 below the dates; area 230, plot 206; y labels right-aligned in a 32 dp column spread from 6 above the plot; tiles 12 below (at 518) | the exercise graph's 16 / 250 / 226, left-aligned in 28 dp; tiles at 540 | as drawn (`LolliGeometry.cardio`; layout test) |
| 4, 26, 30, 47 (light) | Selected picker chips, custom field chip | accent outline (D26: `accentText` in light) | lime outline, about 1.2:1 on white | `accentText` |
| 7, 29, 38 (light) | "Finish exercise" accent-outline button | same | lime outline | `accentText` |
| 33 picker (light) | Radio ring and dot | same | lime | `accentText` |
| All inputs (light) | Focused border; date picker's today ring | same | lime | `accentText` |

Dark mode is unchanged by the light fixes (`accentText` equals `accent` there).

## Per screen

"Test" = a layout test asserts it; "capture" = checked on the image in both themes; "emulator" = also on the device.

| # | Screen | Result | Accepted differences |
|---|---|---|---|
| 1 | Home | Match (test, capture): no share button; the routine line 18 below the tiles and 10 above the cards | none |
| 53 | Home, no routine | Match (test): DETAILS 22 above, 10 below | none |
| 40 | Streak banner | Match (test, capture): 20/20/28 inset, floats above a 48 dp inset | Shadow 18 % in light (T7) |
| 2 | Menu | Match (test): Home, Exercises, Cardio, Routines, Tools; Settings at the bottom | App name "Workout Tracker" (Q1) |
| 3, 48 | Exercises, filtered | Match (test, capture): pill 12 under search, 44 high, accent fill when filtered | none |
| 49 | Category filter sheet | Match (test): rows 54 + hairline, radio 24, gap 14 | Sheet as tall as its rows (the markup fixes 612) (T3) |
| 4, 26 | New / Edit exercise | Match (test, capture): Rename 13/700, "+ New" chip 46, dashed rename chips | none |
| 50, 51 | New / Rename category | Match (test): inset 20, field 52, buttons 52 | Dialogs are centred (all dialogs) |
| 52 | Settings > Categories | Match (test): rows 64, switch 52 × 30 | none |
| 13 | Settings | Match (test): Categories row, Distance and speed | none |
| 28 | Hidden items | Match (test): intro 20 above EXERCISES; cardio activities listed with exercises | none |
| 6 | Tools | Match (test): Statistics tile | none |
| 39 | Statistics | Match (test, capture): title 22, chips 44, streak card, totals, chart, ranking; all four ranges and both rankings | "0" label per the markup (Q26); the chip row scrolls at 390 dp (T7) |
| 7 | Log | Match (test): Add set and the 54 × 54 date/time button 10 apart; `kg \| lb` switch | Switch targets 44 × 44 (drawn 40 × 44, the 44 dp minimum wins) |
| 41, 42 | Date and time modal; Log after a change | Match (test, capture): dot 9 × 9 at 9/9, header `THIS SESSION · dd/MM HH:mm` | Modal centred |
| 10 | Calendar | Match (test): routine line 4 under the date | Chevron keeps a 12 dp minimum gap (pre-sprint 3) |
| 34, 43 | Run, Finish dialog, Discard and its dialog | Match (test, capture) | none |
| 45 | Cardio list | Match (test, capture, emulator): cards 72, 10 apart; duration mono right; FAB 60 at 28 | none |
| 46 | Cardio empty | Match (test, capture): shared empty state, tile 96, title 24 below, button 56, block centred above 80 | none |
| 47 | New cardio activity | Match (test, capture): title 35 into the sheet, field 52, "Fields to log" 18 below, chips 44, buttons 24 below the hint, 28 bottom padding | none |
| 44 | Custom field sheet | Match (test, capture): every gap of the markup (16/6/16/6/6/16/6, segment 54, 22, divider 20 + 1 + 14, Hide field 52, note 8, 28) | Hide field shows only for a stored field; "Show field" for a hidden one (T8, not wireframed) |
| 29 | Cardio activity: Log | Match (test, capture, emulator): Duration card, two-column field cards 169 wide, notes 48, bottom bar | none |
| 29 | Cardio activity: History | Match (test, capture): label column 96, rows 36 + hairline | none |
| 29 | Cardio activity: Graph | Match after the fix above (test, capture, emulator) | Chips wrap to a second row with many fields; nice y scale instead of the drawn 15 to 35 (T8) |
| 30 | Edit cardio activity | Match (test, capture): chips 44 high 8 apart, Duration chip on `raised` with the check | Locked Type row shown, as the wireframe draws it (conflict logged in T8) |

**Light mode.** No light wireframe exists; judged against the tokens. After the fixes above, every accent outline, mark and accent-coloured text uses `accentText`, every accent fill stays lime with `onAccent` text, and the contrast guideline tests pass on every screen and state in both themes.

**Not matched, with reasons:** only the accepted differences listed above, each recorded in `DECISIONS.md` in its phase; and Flutter's whole-dp line boxes (at most 0.4 dp per line, S9).
