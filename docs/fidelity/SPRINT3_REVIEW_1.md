# Sprint 3 review 1 (after phase T7)

A visual fidelity and behaviour review of sprint 3, phases T1 to T7. No new features. 2026-10-19.

**Setup:**

- **Emulator:** `WorkoutTracker_390x844` from `D:\AndroidAVD`, the debug screenshot build (fixed clock Mon 12 Oct 2026 17:00, en_GB, Europe/Berlin). Profiles `base`, `log`, `logChanged`, `plainHome`, `streak`, `stats`, `routineRun`, `routineFresh`, dark and light. Screenshots in `D:\AndroidAVD\tmp\t7rev\emu`. The first pass was covered by the AVD's "System UI isn't responding" dialog (low guest RAM while three test runs compiled on the host); it was retaken with system dialogs closed before each shot.
- **Widget captures** of every state in both themes (`test/fidelity/capture_test.dart`), now including 41 (Date and time modal), 41b (modal with a changed time), 42 (Log, time changed) and 07b (Log after switching to lb). PNGs in `D:\AndroidAVD\tmp\t7rev\cap`.
- **Markup-measured layout tests** (`test/fidelity/layout_test.dart`); new: Statistics (39), the Tools grid with Statistics, the "+ New" chip height, the drawer's border space.
- **Not built yet (T8), not reviewed:** 29 Cardio activity, 30 Edit cardio activity, 44 Custom field sheet, 45 Cardio list, 46 Cardio empty, 47 New cardio activity; the Cardio drawer item and the Settings "Distance and speed" row.

## 1. Fidelity: new and changed screens

Values are dp at 390 dp wide, from the `.dc.html` markup. "Test" = a layout test asserts it; "capture" / "emulator" = checked on the image in both themes.

| Screen | Element | Wireframe value | App value | Status |
|---|---|---|---|---|
| 1 Home | App bar | menu + "Home", no share | same | Match (test) |
| 1 Home | Routine line | margin 18/10, left 2; play 12; "Routine" 14 muted, name 14/700, gaps 8 | same; glyph `accentText` | Match (test); glyph colour accepted (T6) |
| 53 Home, no routine | DETAILS | 12/700, 0.08 em, muted, 22 above, 10 below | same | Match (test) |
| 40 Streak banner | Position | left/right 20, bottom 28 | same, above the inset | Match (test, new; 48 dp inset) |
| 40 Streak banner | Card | `raised`, 1 px `lineStrong`, r 18, padding 12/16/12/14; flame 40 r 13 | same | Match |
| 40 Streak banner | Shadow | 0 10 28 px, 55 % black | blur 28 (σ 16.7) | **Fixed**: blur 23.4 (σ 14); light 18 % accepted (T7) |
| 2 Drawer | Items | Home, Exercises, Routines, Tools; Settings at the bottom (Cardio in T8) | same | Match (test) |
| 2 Drawer | Panel | 304, padding 28/16/24/16 inside a 1 px right border (border-box) | content 1 dp too wide | **Fixed** (test: Home item right edge 287) |
| 3 Exercises | Filter pill | 12 under search, min 44, padding 0 12 0 16, r 22, `lineStrong`; "Category: All" 14/500 | same | Match (test) |
| 48 Exercises: Chest | Pill | accent fill and border, onAccent 700 | same | Match (test, new: fill colour) |
| 49 Filter sheet | Frame, handle, title | r 24, padding 14/20/24, 40 × 4 handle, "Category" 22/700 | same | Match (test) |
| 49 Filter sheet | Rows | 54 + hairline, radio 24 (ring 2, dot 12), flex gap 14 between radio, name and count | gap before the count 12 | **Fixed** (14) |
| 49 Filter sheet | Height | fixed 612 | as tall as its rows | Accepted (T3) |
| 4 New exercise | Label row, Rename | 12/600 muted, 44 high, 4 under the hint; Rename 13/700 accent | same | Match (test) |
| 4 / 26 | "+ New" chip | `<a>` without box-sizing: 44 + 2 × 1 border = 46 | 44 | **Fixed** (46; test) |
| 4 / 26 | Rename mode | dashed accent chips, pencil 14, hint, "+ New" hidden | same | Match (test) |
| 50 New category | Dialog | inset 20, padding 20 + 1, r 24; field 52; buttons 52, 18 above | same; centred | Match (test); position accepted |
| 51 Rename category | Usage line | 4 under the title, 13 muted | same | Match (test) |
| 13 Settings | DATA card | Import / Export, Categories, Hidden items; rows 60 | same | Match (test) |
| 13 Settings | Distance and speed | present | hidden until T8 | Accepted (D45; CARDIO-14 in T8) |
| 52 Settings > Categories | Intro, card, rows, switch | 14/1.5, 14 below; r 18; rows 64; switch 52 × 30 | same | Match (test) |
| 28 Hidden items | Intro to EXERCISES | p margin 4 collapses into the label's 20 → **20** | 24 | **Fixed** (20; layout test corrected) |
| 28 Hidden items | Restore pill | padding 16 + 1 px border | border painted over the padding (2 dp narrow) | **Fixed** |
| 6 Tools | Statistics tile | 4th tile, beside Weight; "Totals and trends"; glyph 24 / 2.4 | same | Match (test, new) |
| 7 Log | Add set + date/time button | Add set flexible, 54; button 54 × 54, `lineStrong`, r 16, gap 10 | same | Match (test) |
| 7 Log | kg \| lb switch | pill accent, r 12, 12/700; targets 40 × 44 | 44 × 44 | Accepted (T2, 44 dp minimum) |
| 41 Date and time modal | Box, fields, buttons | inset 20, r 24; fields 56, mono 15; Reset only when changed | same; centred | Match (test + capture); position accepted |
| 42 Log, time changed | Dot, header | 9 × 9 at 9/9; `THIS SESSION · 10/10 09:00` | same | Match (test + capture) |
| 10 Calendar | Day card routine line | 4 above, glyph 11, 13 muted + 13/700 | same | Match (test) |
| 10 Calendar | Chevron | space-between, no gap | 12 dp minimum gap | Accepted (only with long text; pre-sprint 3) |
| 34 Run | Finish dialog | keep primary on top, update outlined, Keep training text | same | Match (test) |
| 43 Run, nothing done | Discard + note + dialog | 54, danger outline; note 12 muted, 8 above | same | Match (test) |
| 39 Statistics | Title | **22**/700 (detail title) | 24 | **Fixed** (test, new) |
| 39 Statistics | Range chips | min 44, r 22, gap 8, at 64 | same; row scrolls | Match (test, new); scrolling accepted (T7) |
| 39 Statistics | Streak card, totals, chart, Most trained | as drawn | same | Match (capture); "0" label Q26 |

**Light mode:** no light wireframe; judged against the tokens on the captures and the emulator. Accent text, dots, glyphs and bars use `accentText`; the banner shadow uses the new `floatShadow` token (18 % in light). The contrast guideline tests pass in both themes.

## 2. TEST_NOTES items marked fixed

Every clause of SPEC_CHANGES A1 to A10 was traced to a test or a manual check. Fully proven by tests: **N14, N18, N22**. The others were proven except for the gaps below, which this review closed with tests unless marked "phone" or "T8".

| Item | Gap found | Now |
|---|---|---|
| N15 | Time field never tapped; no future-*time* widget test; button on reps-only screens untested; Reset with a <1 min draft | Tests added (`log_date_time_test`, `log_test`). Phone: 360 dp and 1.3x text. T8: cardio bottom bar |
| N16 | Hard right on Weight, History, Statistics, Edit exercise, from a run; no swipes under a sheet or dialog; the 24 dp edge; NAV-16 on main pages | Tests added (`swipe_convention_test`); NAV-16 main-page bug fixed (section 4). Phone: the whole table with 3-button navigation. Q23 open. T8: Cardio page and cardio tabs |
| N17 | Routine line after a later exercise; two completions in a day; deleted routine | Tests added (`routines_test`, `run_repository_test`, `home_test`). Q24, Q25 open |
| N19 | Reverting through Edit exercise; persistence per exercise; exact kg after a switch | Tests added (`per_exercise_settings_test`, `log_date_time_test`). T8: no switch on cardio |
| N20 | Banner bottom 28 and floating; current ≠ best; week-start change showed the banner twice (**bug**) | Bug fixed; tests added (`streak_banner_test`, `statistics_test`, `streaks_test`). Phone: the 5 s timing |
| N21 | Tile order; lifted in lb; top 5 with ties; bar proportions | Tests added (`statistics_test`, `layout_test`). T8: cardio in workouts and ranking |
| N23 | "+ New" from New exercise; accent pill; 0-count from a hidden exercise; search inside a category; reset after a pager swipe; rename onto a hidden name | Tests added (`categories_test`, `category_exercise_repository_test`) |

No item had to go back to `open`. N24 stays open (T8).

## 3. Behaviour re-check

| Area | Result | Tests added |
|---|---|---|
| Swipe table A3, every page type, incl. Statistics (added after the convention) | Correct; one bug: on main pages the drawer edge ignored the system gesture inset (NAV-16), fixed | 10 in `swipe_convention_test` |
| Streak maths | Correct (grace rule, Mon/Sun, DST, year boundary, cross-midnight workouts); banner bug after a week-start change, fixed | 6 in `streaks_test` |
| Statistics windows and buckets | Correct; chart rule moved to `StatisticsRules.chart` | `statistics_chart_test` (new), 5 widget, 1 repository |
| Completion matching, Discard | Correct; a cardio draft will not block Discard yet (`draftSets` joins sets): T8 must count it | 2 repository, 3 widget, 2 Home |
| Unit switch | Converts, persists per exercise, stored kg exact | 3 widget |
| Date/time modal | No future date or time; marker at ≥ 1 min; rule moved to `LogRules.changedAt` | 3 widget, 2 unit |
| Category filter, rename, hide | Correct; filter resets after a pager swipe too | 5 widget, 1 repository |
| Home routine line, DETAILS rule | Correct | 4 widget |
| 5-second banner | Correct; floats above a 48 dp inset | 2 widget |
| Cardio as its own area | **Bug before T8**: cardio rows (from a v3 import) showed in Exercises, the filter counts, the routine pickers and Hidden items, and Add set threw. Fixed: summaries leave cardio out | 5 (exercises, repository) |
| Cardio fields storage | Hide keeps values, prefill from the last finished session, order | 1 backup round trip (hidden field) |
| Migration v2 → v3 | Intact; legacy cardio rows migrate but their v3 export is refused on import (Q27) | 2 in `migration_v3_test` |
| Backup import v1, v2, v3 | Correct | 2 repository, 2 preview |

## 4. Code audit

| Finding | Fix |
|---|---|
| `Colors.black` shadow in the streak banner | `AppTokens.floatShadow` |
| Raw font sizes (26, 15, 12) and radii (9, 3, 16, 13) on Statistics and the flame square | `AppText.streakValue`, `monoRank`, `monoSet`; `AppRadius.rankOption`, `progressBar`, `flame`, `flameSmall` |
| LOG-12 rule and its date-time text built in `log_tab.dart` | `LogRules.changedAt`, `DateFormatter.dayMonthTime` |
| Chart total/ticks/fractions in `_ChartCard` | `StatisticsRules.chart` |
| Counts shown with `'$n'` (chart labels, ranking, filter sheet) | `NumberFormatter.integer` |
| Filter row semantics label built in the widget | `Strings.categoryFilterRow` |
| Duplicate "now" helper in `run_flow.dart` | `zonedNow` |
| Rename button: `button: true` without label or tap action | labelled node with `onTap` |
| UnitSwitch and the Most trained switch: no mutually exclusive group | `inMutuallyExclusiveGroup: true` |
| Streak banner started its timer and wrote the setting during `build` | after the frame |
| Drawer edge on main pages ignored the system gesture inset (NAV-16) | edge zone off under gesture navigation; the menu button stays |
| Two tests tapped controls hidden under a bottom bar at 360 dp / 1.3x (Swap, Picker, Weight chips), so they never opened what they checked | scrolled into view and asserted open |
| `DateTime.now()` outside Clock, per-page gesture code, default Material styling, targets under 44 dp | none found |
| Eager rows in Settings > Categories and the filter sheet | accepted (few, hand-made categories) |

## 5. For the owner

- **Open questions:** Q22 to Q26 as before; new **Q27** (legacy cardio rows from sprint 2; your data has none).
- **Phone checks (3-button navigation):** every row of the swipe table; the Log screen at your font size; the streak banner's 5 seconds. With gesture navigation (if you can borrow a phone): an edge swipe on Home must be the system's Back only, never the menu as well.
