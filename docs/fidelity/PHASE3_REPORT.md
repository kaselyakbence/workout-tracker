# Phase 3 fidelity: exact values and comparison

**Sources.** `docs/wireframes/ExerciseLog.dc.html` (7) and `ExerciseLogEmpty.dc.html` (18). Setup is the same as `PHASE2_REPORT.md`: AVD `WorkoutTracker_390x844`, debug entry point with a fixed clock, en_GB, lb. Profile `log` for screen 7; `logEmpty` (that is, `empty` plus "Incline Dumbbell Press") for screen 18.

## Exact values used

| Element | Values |
|---|---|
| Header | back 44 (`surface`, radius 12, "Back to exercises"), title 22/w700, pencil 44 transparent (icon 20, stroke 2, "Edit exercise") |
| Tabs | margin 0 20; track `surface`, 1 px `line`, radius 16, padding 4, gap 4; tab height 44, radius 12, 14 (selected w700 `onAccent` on `accent`, else w500) |
| Content | padding 14 20 0 20; scrolls |
| Date / time chips | gap 8; min-height 44, 1 px `line`, radius 12, `surface`, mono 14; date fills the row, time 96 wide |
| Stepper cards | 12 below the chips, gap 12; padding 14, `surface`, 1 px `line`, radius 18; label 12/w600 `muted`; value mono 44 centred, padding 8 0 12 0 (`lineDashed` when 0 in the empty variant); buttons gap 8, height 48, 1 px `lineStrong`, radius 12, icons 20 stroke 2.2 |
| Add set | 12 below, height 54, primary |
| THIS SESSION | margin 18 0 6 0, no left indent; count right, 12 `muted` ("3 sets") |
| Set row | min-height 44, bottom hairline `#1F2328` (new token `hairline`); badge 26 round `raised`, 12/w700; gap 14; mono 15; X 44 with icon 16 stroke 2.2 `muted` |
| Notes | 12 below, height 48, padding 0 14, 1 px `line`, radius 14, `surface`, 15, placeholder "Add a note (optional)" |
| No sets yet | padding 22 16, 1.5 px dashed `lineStrong`, radius 16, centred; "No sets yet" 15/w600; text 13, line-height 1.45, `muted`, 4 above |
| Bottom bar | `surfaceDeep`, 1 px `line` top, radius 22 top, padding 12 20 20 20 |
| Timer row | space-between: reset 44 (icon 22, stroke 1.9), minus 44 (22, 2.2), `MM:SS` mono 30, plus 44, play 44 round `raised` with filled play 20 |
| Finish exercise | 10 below; height 54, radius 16, 1 px `accent`, accent text 16/w700; disabled: 1 px `line`, `mutedDim` text |

## Comparison

| # | Screen / state | Result | Differences remaining (reason) |
|---|---|---|---|
| 7 | Log (profile `log`) | Match (after fix) | Tabs at y 64, 54 high; chips at y 132, 43 high, time chip 95 wide; set rows 45 high; set text width 125 vs 126; timer 87 vs 89 wide; pencil at x 355 vs 354. **Fixed:** stepper cards were 177 high vs 170. JetBrains Mono's Windows line metrics (1.565 em) are taller than CSS `normal` (1.32 em), so every mono style now pins `height: 1.32`; cards now 172. *Data:* the Reps stepper shows **6**, not the drawn 8: the draft's last set is 6×88 and LOG-3 keeps the last values (the sample-data doc's "8 and 88 (from the last set)" contradicts its own data). |
| 7 | Timer running (after Add set) | OK | Set 4 appended, count "4 sets", countdown from 01:45, pause icon (not drawn; two bars sized like the play triangle). |
| 7 | Left and reopened | OK | Timer still counting (TIMER-5); draft and sets intact (LOG-7/8). |
| 7 | Finish | OK | Entry finished; navigates to Home (placeholder until Phase 5). |
| 18 | Log, no sets | Match | Dimmed zeros, dashed "No sets yet" box with exact copy, disabled Finish. **Difference kept:** wireframe 18 has no pencil in the header, while 7 and SCREENS.md do. The pencil stays for consistency (logged). |
| – | Typed value dialog | No wireframe | Wireframe dialog frame; field on `bg`; Cancel / Save; inline UNIT-5 errors. |
| – | Date and time pickers | No wireframe | Themed to the tokens (dark `surface`, accent selection, `accentText` OK). Future dates disabled (TIME-5). Labels and layout come from Material's default English (US) localization: Sunday-first week, 12-hour dial on an en-US device (see DECISIONS). |

## Robustness

| Check | Result |
|---|---|
| Light mode | Legible. **Fixed:** the play button was invisible because light `raised` equals `surfaceDeep` (#ECEEE9); the new token `barControl` gives `surface` (white) in light and `raised` in dark. The Finish outline is faint in light (lime on light grey) but its text uses `accentText`, so the label stays readable. |
| 360 dp, 1.3× text | No clipping or overflow; the list scrolls under the bar; the timer row fits. |
| 412 dp | Lays out cleanly. |
