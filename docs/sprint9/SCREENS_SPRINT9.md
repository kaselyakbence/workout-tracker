# Sprint 9 screens

Continues the numbering of `docs/wireframes/README.md` (screens 1 to 169). The wireframe files are in `docs/wireframes/` (copy the contents of `wireframes-sprint9.zip` there). Read each `.dc.html` file for exact values (sizes, radii, copy). All boards of this sprint are drawn in **Cobalt dark**: read **roles** from them, not hex values.

**Both looks.** Every screen works with and without ads, in all eight palettes (LOOK-8). The stopwatch (181, 182) has no banner.

**Do not build:** board 82 and the purchase rows of Settings (a later sprint). Boards titled "Archive · ..." on the canvas are not part of this package.

## 1. New screens (170 to 195)

| # | File | Screen | Rules |
|---|---|---|---|
| 170 | `PostRoutineRate` | The rating page, nothing entered: only Skip | RATE-1 to RATE-4 |
| 171 | `PostRoutineRated` | The same with 4 stars and a note: Save and a quiet Skip | RATE-3, RATE-4 |
| 172 | `FinishedRoutine` | The Finished Routine page, rated | RATE-7, RATE-8, RATE-11 |
| 173 | `FinishedRoutineUnrated` | The same, not rated yet | RATE-9 |
| 174 | `FinishedRoutineEdit` | Editing the rating and the note | RATE-10 |
| 175 | `CalendarRated` | Calendar, a day with one routine: the date heading and one card with stars | CAL-6, CAL-7, RATE-13 |
| 176 | `HomeRated` | Home, the routine line with stars and no chevron | HOME-17, RATE-13 |
| 177 | `CalendarRoutineOther` | Calendar, a routine and Other exercises | CAL-7, CAL-8 |
| 178 | `CalendarTwoRoutines` | Calendar, two routines with their start times, and Other exercises | CAL-7, CAL-8 |
| 179 | `CalendarOtherOnly` | Calendar, a day without a routine: the card is called Exercises | CAL-8 |
| 180 | `HomeMixedScrolled` | Home scrolled down, a longer board (1190 high): the end of Push day, Core day, Other exercises | HOME-15, HOME-16 |
| 181 | `FullLeadIn3` | The stopwatch, get ready: 3 | TIME-15 to TIME-17 |
| 182 | `FullLeadIn1` | The stopwatch, get ready: 1 | TIME-16 |
| 183 | `TimedLeadInMinimized` | The Log while the lead-in runs minimized | TIME-19 |
| 184 | `ExercisesRunning` | Exercises, two running ones on top | LIVE-2, LIVE-3 |
| 185 | `CardioRunning` | Cardio, a running activity on top | LIVE-2, LIVE-3 |
| 186 | `RoutinesRunning` | Routines, the running one on top | LIVE-2 |
| 187 | `WeightLogThree` | New weight entry, three cards: Weight takes the full row | BODY-8 to BODY-12 |
| 188 | `WeightLogFour` | The same with four cards, Waist still at "–" | BODY-10, BODY-12 |
| 189 | `WeightCustomDialog` | The custom measurement pop-up | BODY-13 |
| 190 | `WeightGraph3M` | Weight graph, 3 months, one entry tapped | BODY-15 to BODY-17, BODY-20 |
| 191 | `WeightGraph1Y` | Weight graph, 1 year, weekly average | BODY-18, BODY-21 |
| 192 | `WeightLogFirst` | The very first weight entry: only Weight | BODY-11 |
| 193 | `StatisticsSwitch` | Statistics: the filled switch and the centred dots | FIX-59, FIX-60 |
| 194 | `RunOrderFirst` | Routine in progress, the second exercise done first | ROUT-18, ROUT-19 |
| 195 | `RunOrderLater` | The same later: three done, one skipped at the bottom | ROUT-19 |

## 2. Changed screens

The older boards below are **not redrawn**. Their change is described by the new boards and the rules.

| # | File | What changed |
|---|---|---|
| 1, 36 | `Main`, `HomeRoutine` | The routine line has stars and is tappable (176). Several routines and loose exercises (180). |
| 53 | `HomeNoRoutine` | **Nothing changes.** |
| 10 | `Calendar` | The date heading and the cards (175, 177 to 179). |
| 3, 48 | `Exercises`, `ExercisesChest` | Running exercises on top (184). |
| 45 | `Cardio` | Running activities on top (185). |
| 31 | `Routines` | The running routine is on top (186). |
| 34, 102 | `RoutineRun`, `RoutineRunBanner` | The order of the exercises, and what comes next (194, 195). |
| 38 | `ExerciseLogRoutine` | The position in the subtitle follows the new order (ROUT-19). |
| 165 | `SupersetRoutineRun` | The block moves as one (ROUT-22). |
| 139, 144 | `FullRunning`, `FullNoTarget` | The lead-in comes before them (181, 182). |
| 135, 136 | `TimedWeightedRunning`, `TimedOpen` | The minimized lead-in (183). |
| 12, 103 | `Weight`, `WeightBanner` | The cards (187, 188) and the graph (190, 191). |
| 23 | `WeightEmpty` | The Log of the first entry (192). The empty History and Graph do not change. |
| 118 | `WarnBodyWeight` | The same warning on the new layout. It stands under the row that holds the Weight card. |
| 9, 20, 29 | `ExerciseGraph`, `ExerciseGraphEmpty`, `CardioLog` | The dots are centred on their value (FIX-60). |
| 39 | `Statistics` | The switch and the dots (193). |

## 3. Not wireframed (build minimally, in the style of the neighbouring screens, and log it)

- **The rating page with the keyboard open:** the note field and the bottom button stay reachable.
- **The rating page and the Finished Routine page** with cardio, timed exercises, supersets and very long routines.
- **A Finished Routine page with a note but no score**, and with a long note (it wraps, nothing is cut off).
- **A Calendar day with more cards than fit:** the page scrolls.
- **Home** with two routines at the top of the page: the first line stands where the routine line is in board 176.
- **The lead-in with no goal:** "No target" in the place of "of 1:00".
- **A running stopwatch in the Exercises list** before its first set ("In progress").
- **Weight cards with five or more measurements**, and a long custom name (one line, shortened with an ellipsis).
- **Edit weight entry** with the cards.
- **The graph:** 1M, 6M, All with monthly points, one entry, no entries in the range, and a tapped point in 6M and longer.
- **A superset** in the done group of the routine page.

## 4. Known differences between the boards and the app

- **Example data.** Names, numbers and dates are samples. Weights show in the user's unit, and dates and times in the phone's format.
- **Boards 172 to 174** cut the exercise list at the bottom of the phone. The page scrolls.
- **Boards 175 to 179** draw the dumbbell in the calendar grid as today. Nothing changes there.
- **Board 180** is taller than a phone, to show the whole order.
- **Board 183** shows the sample banner and a rest timer of 00:48 at rest. The rest timer is idle during a hold (TIME-11).
- **Boards 187 and 188:** the page scrolls under Save entry.
- **Board 189** draws a simple keyboard. The app uses the phone's.
- **Boards 194 and 195** are drawn without the banner.

## 5. Wireframe README

In phase Z0, add screens 170 to 195 and the changed-screen notes above to `docs/wireframes/README.md`, in the same format as the file map.
