# Sprint 8 screens

Continues the numbering of `docs/wireframes/README.md` (screens 1 to 113). The wireframe files are in `docs/wireframes/` (copy the contents of `wireframes-sprint8.zip` there). Each board is a `.dc.html` file. Read the file for exact values (sizes, radii, copy). Colours come from the sprint 7 `PALETTES.md`, which wins over any board, except the warning coral, which is defined in WARN-3. All boards of this sprint are drawn in the **Cobalt dark** palette (the sample boards 120 to 127 show the coral in every palette), so read **roles** from them, not hex values.

**Both looks.** Every screen works with and without ads, in all eight palettes. The sheets, dialogs and pop-ups of this sprint sit above the banner. The full-screen stopwatch (screens 139, 140, 141 to 144) has **no banner** (TIME-6).

**Numbers.** Screens 128 to 132 are not used. Boards that were drawn and then replaced were renamed "Archive · ..." on the canvas and are **not** part of this package and must not be built.

**Real ads and the purchase** (board 82 and the purchase rows of the Settings SUPPORT card) belong to a later sprint. Do not build them.

## 1. New screens (114 to 169)

| # | File | Screen | Rules |
|---|---|---|---|
| 114 | `WarnLogWeightHigh` | Exercise Log, weight far above: coral card, warning line, outlined "Add anyway" | WARN-1, WARN-2, WARN-4, WARN-5 |
| 115 | `WarnLogRepsBodyweight` | Exercise Log of a Reps only exercise, reps far above | WARN-1, WARN-2, WARN-5 |
| 116 | `WarnLogWeightLow` | Exercise Log, weight far below | WARN-2, WARN-5 |
| 117 | `WarnCardioDuration` | Cardio Log, total duration far above, "Finish anyway" (the case with no totals sheet) | WARN-7 |
| 118 | `WarnBodyWeight` | Weight entry, body weight far above, "Save anyway" | WARN-6 |
| 119 | `WarnEditSession` | Edit session, one set far above, "Save anyway" | WARN-8 |
| 120 | `WarnSampleCobaltDark` | Warning colour sample, Cobalt dark | WARN-3 |
| 121 | `WarnSampleCobaltLight` | Warning colour sample, Cobalt light | WARN-3 |
| 122 | `WarnSampleBlushDark` | Warning colour sample, Blush dark | WARN-3 |
| 123 | `WarnSampleBlushLight` | Warning colour sample, Blush light | WARN-3 |
| 124 | `WarnSampleForestDark` | Warning colour sample, Forest dark | WARN-3 |
| 125 | `WarnSampleForestLight` | Warning colour sample, Forest light | WARN-3 |
| 126 | `WarnSampleNeonDark` | Warning colour sample, Neon dark | WARN-3 |
| 127 | `WarnSampleNeonLight` | Warning colour sample, Neon light | WARN-3 |
| 133 | `TimedCornerA` | Log of a timed exercise (Plank): the Time card with the small outlined play button | TIME-4, TIME-5 |
| 134 | `TimedWeightedA` | Log of a timed and weighted exercise: the Time and Weight cards side by side | TIME-4 |
| 135 | `TimedWeightedRunning` | The same while a hold runs (the card shows 0:32 of 1:00) | TIME-5 |
| 136 | `TimedOpen` | Log of a timed exercise with no target ("No target") | TIME-4 |
| 137 | `TimedDialog` | Typing the time goal in the shared pop-up | POP-1, POP-3 |
| 138 | `TimedNotifications` | Reference, not an app screen: the two notifications of a hold | TIME-12 |
| 139 | `FullRunning` | The full-screen stopwatch, running before the goal | TIME-6, TIME-7 |
| 140 | `FullOvertime` | The stopwatch past the goal: the white arc, "+0:02", "Goal reached" | TIME-6, TIME-7 |
| 141 | `FullResultNear` | The result view, just past the goal: "Add 1:00 (your goal)" filled | TIME-8 |
| 142 | `FullResultLong` | The result view, well past the goal: "Add 1:07 (what you held)" filled | TIME-8 |
| 143 | `FullResultEarly` | The result view, stopped early: only "Add 0:28" | TIME-8 |
| 144 | `FullNoTarget` | The stopwatch with no goal ("No target", the ring is one minute) | TIME-9 |
| 145 | `NewExerciseCount` | New exercise: Count (Reps or Time) and Use weight, Reps selected | TIME-1 |
| 146 | `NewExerciseTime` | New exercise with Count = Time | TIME-1 |
| 147 | `EditExerciseWeighted` | Edit exercise, Reps with weight: Count locked, Use weight on | TIME-1, TIME-3 |
| 148 | `EditExerciseBodyweight` | Edit exercise, Reps only: Use weight off | TIME-3 |
| 149 | `EditExerciseBodyweightOn` | The same with weight just turned on (the hint about earlier sets) | TIME-3 |
| 150 | `EditExerciseTimeWeighted` | Edit exercise, Time with weight | TIME-1 |
| 151 | `RestDialogLog` | The rest timer number tapped on the Log: the pop-up | POP-4 |
| 152 | `RestDialogRunning` | The same while the timer runs (it also sets the time left) | POP-4 |
| 153 | `CardioDurationDialog` | The cardio Duration card tapped: the pop-up titled "Duration" | POP-5 |
| 154 | `EditRestDialog` | The Rest time row of Edit exercise tapped: the pop-up | POP-4 |
| 155 | `CardioIntervalsEmpty` | Cardio Log, no intervals yet | INT-2, INT-3 |
| 156 | `CardioIntervalsOne` | Cardio Log, one interval added | INT-3 |
| 157 | `CardioIntervalsThree` | Cardio Log, three intervals (the Stairmaster example) | INT-3, INT-4 |
| 158 | `CardioTotalsSheet` | The "Whole session" sheet after Finish | INT-5 |
| 159 | `CardioTotalsWarning` | The same with an unusual total: the warning and "Save anyway" | INT-5, WARN-7 |
| 160 | `CardioHistoryIntervals` | Cardio History: one card per session, totals and "avg", the Intervals row | INT-7 |
| 161 | `CardioHistoryIntervalsOpen` | The same with the Intervals row open | INT-7 |
| 162 | `CardioEditSession` | Edit cardio session with interval rows and the whole-session fields | INT-9, WARN-8 |
| 163 | `CustomFieldScope` | The custom cardio field editor with “Per interval” or “Whole session” | INT-6 |
| 164 | `SupersetEditRoutine` | Edit routine with one superset (linked icon, the SUPERSET label) | SSET-2 |
| 165 | `SupersetRoutineRun` | The routine in progress with the group as one block, SUPERSET · NEXT UP | SSET-3 |
| 166 | `SupersetLogPullUp` | The combined Log after the bench set, with Pull-Up selected | SSET-4, SSET-5 |
| 167 | `SupersetLogRest` | The combined Log in round 2 with the rest timer running | SSET-5, SSET-6 |
| 168 | `SupersetHistory` | Exercise History with the "Superset with Pull-Up" tag | SSET-8 |
| 169 | `SupersetEditRoutineNone` | Edit routine with nothing linked: the quiet link icons | SSET-2 |

Screen 138 is a reference. Do not build it as an app screen. The warning copy on 114 to 119 and 159 is also in WARN-2.

## 2. Changed screens

The older boards below are **not redrawn**. Their change is described by the new boards and the rules.

| # | File | What changed |
|---|---|---|
| 1, 36, 53 | `Main`, `HomeRoutine`, `HomeNoRoutine` | Home's "last workout" shows the whole routine workout (HOME-2). The layout does not change. |
| 4 | `NewExercise` | Count (Reps or Time) and Use weight replace the old weight choice (boards 145, 146). |
| 26 | `ExerciseEdit` | The same, with Count locked and the Rest time row opening the pop-up (boards 147 to 150, 154). |
| 7, 38, 57 | `ExerciseLog`, `ExerciseLogRoutine`, `ExerciseLogEditSet` | The inline warning (114 to 116). A timed exercise has the Time card (133 to 136). The rest timer number is tappable (151, 152). |
| 25 | `SessionEdit` | The inline warning (119). Time sets show as m:ss. |
| 12 | `Weight` | The body weight warning (118). |
| 29 | `CardioLog` | The Log, History and Graph become the interval screens (155 to 161). |
| 30, 47 | `ExerciseEditCardio`, `NewCardio` | Fields have a scope (163). Whole-session fields leave the Log. |
| 44 | `CustomFieldSheet` | The "How it counts" choice (163). |
| 33 | `RoutineEdit` | The link icons between neighbours (164, 169). |
| 34, 43, 102 | `RoutineRun`, `RoutineRunFresh`, `RoutineRunBanner` | A group shows as one block (165). |
| 8 | `ExerciseHistory` | The "Superset with Pull-Up" tag (168). Time sets read as "0:45 × 10 kg". |
| 9 | `ExerciseGraph` | A timed exercise plots the longest hold (TIME-14). |
| 62, 63, 64, 73 | `PresetPacksFirstRun`, `PresetPacksSettings`, `PresetPreviewDialog`, `PresetContentsExercises` | The Bodyweight pack has 9 exercises: Plank and Dead Hang are added (PRE-18). |

## 3. Not wireframed (build minimally, in the style of the neighbouring screens, and log it)

- **Warnings** on the stopwatch result view are **not built** (WARN-9). The warning on a timed exercise's time card follows board 114 and a timed and weighted one shows one line per unusual field.
- **A timed exercise's History, Graph and records** (TIME-14, PR-15): the "0:45 × 10 kg" rows, the longest-hold graph and the Longest hold record rows.
- **The overlay's minimized state** on the Log (the hold keeps running, the card shows the time).
- **Resuming a hold** when the app comes back from the background or is reopened (TIME-13).
- **The Time card with a first set** for a new exercise (goal 1:00 as in PROPOSED, TIME-4).
- **The Unfinished exercise screen** for a cardio draft with intervals (INT-10) and for a superset member (SSET-9).
- **The Home hint, empty states and the Statistics screen** with time sets and intervals: they use the totals and skip time sets from volume (PR-17).
- **The Log of a timed exercise in a routine run** and **a timed exercise inside a superset**: the combined Log shows the Time card with its play button for a timed member (SSET-4, SSET-7).
- **Edit routine** when a linked exercise is deleted, dragged out, or a neighbour is cardio (the link is disabled).
- **Cardio Log when the activity has no per-interval fields besides Duration**, and **when it has no whole-session fields** (the sheet is skipped).
- **A long interval list** on the cardio Log and in History (it scrolls; the list rows keep a 44 dp touch target).
- **The warning colour** on the other screens' states (light mode, every palette, over the banner).
- **Reduced motion** for the ring and the overtime arc.

## 4. Known differences between the boards and the app

- **Boards 117 and 153** were drawn before the interval decision. They show Distance as a card on the cardio Log. With INT-6, **Distance is a whole-session field** and is asked in the totals sheet (board 158), not on the Log. The warning in board 117 applies only to a cardio activity that has no whole-session fields. Build INT-6, not the old card.
- **Boards 62, 63, 64 and 73** still show the Bodyweight pack of 7. The app shows 9 (PRE-18).
- **Boards 164 to 169 and 155 to 163** show example data (Upper day, Stairmaster, Pull-Up). Use the real names and the user's unit.
- **Boards 114 to 119 and 133 to 150** use sample numbers in kg. Weights are shown in the exercise's own unit.
- **The warning sentence** shows the user's reference value (WARN-4), not the sample "60 kg".
- **Boards 120 to 127** show the coral in every palette. They are samples for the tokens, not screens.
- Dates use the phone's format, so "Thu, 3 Dec 2026" can read differently from the board.
- Board 39 (Statistics) still draws the y-axis labels in the old position. The app puts them on the grid lines.

## 5. Wireframe README

In phase Y0, add screens 114 to 169 and the changed-screen notes above to `docs/wireframes/README.md`, and keep the file map in the same format.
