# Sprint 4 screens

Continues the numbering of `docs/wireframes/README.md` (screens 1 to 53). The wireframe files are in `docs/wireframes/` (copy the contents of `wireframes-sprint4.zip` there). Each board is a `.dc.html` file. Read the file for exact values (colours, sizes, radii, copy). Several boards are thin wrappers that import another file with a flag: the table says which.

The six `AdBanner*` boards in the canvas are **sprint 5** explorations with the old header. Do **not** build them.

## 1. New screens (54 to 74)

| # | File | Screen | Rules |
|---|---|---|---|
| 54 | `PagerSwipe` | Swiping: static header, page bar and + (mid-swipe from Exercises to Cardio) | NAV-21 to NAV-24 |
| 55 | `RoutinePickerCardio` | Add exercises to a routine, Cardio chip selected | FIX-30 |
| 56 | `RoutinePickerAll` | Add exercises to a routine, All, with EXERCISES and CARDIO groups | FIX-30 |
| 57 | `ExerciseLogEditSet` | Log sets while editing set 3. Wrapper: imports `ExerciseLog` with `edit-set="3"` | FIX-33 |
| 58 | `NewExerciseFromFilter` | New exercise opened from the Abs filter. Wrapper: imports `NewExercise` with `category="Abs"` | FIX-25 |
| 59 | `FirstRunWelcome` | First run, step 1: Welcome | RUN-2 |
| 60 | `FirstRunUnits` | First run, step 2: Units | RUN-3, RUN-4 |
| 61 | `FirstRunStart` | First run, step 3: Start | RUN-5 |
| 62 | `PresetPacksFirstRun` | Preset packs in the first-run flow | PRE-1, PRE-2, PRE-10 |
| 63 | `PresetPacksSettings` | Load presets, from Settings or an empty page | PRE-11 |
| 64 | `PresetPreviewDialog` | Load presets preview dialog, drawn over 63 | PRE-11 |
| 65 | `ExerciseLogHint` | Hint H1 on Log. Wrapper: imports `ExerciseLog` with `hint` and `set-count="1"` | HINT, H1 |
| 66 | `HomeHintSwipe` | Hint H4 on Home. Wrapper: imports `Main` with `hint="swipe"` | H4 |
| 67 | `HomeHintStreak` | Hint H5 on Home. Wrapper: imports `Main` with `hint="streak"` | H5 |
| 68 | `ExerciseLogDateHint` | Hint H2 on Log. Wrapper: imports `ExerciseLog` with `hint="date"` and `set-count="1"` | H2 |
| 69 | `HomeHintUnfinished` | Hint H3 on Home. Wrapper: imports `Main` with `hint="unfinished"` | H3 |
| 70 | `HomeHintBackup` | Hint H6, first version. Wrapper: imports `Main` with `hint="backup"` | BKP-2, BKP-4 |
| 71 | `HomeHintBackupOld` | Hint H6, repeat version. Wrapper: imports `Main` with `hint="backup-old"` | BKP-3 |
| 72 | `DateTimeModalResumed` | Date and time dialog on a resumed exercise ("Reset to start"). Wrapper: imports `DateTimeModal` with `resumed` | DT-2 |
| 73 | `PresetContentsExercises` | Preset contents: exercises (draft, a content reference, not an app screen) | PRE-1 |
| 74 | `PresetContentsCardioRoutines` | Preset contents: cardio and routines (draft, a content reference, not an app screen) | PRE-1 |

Screens 73 and 74 are data references for the preset lists. Do not build them as app screens.

## 2. Changed screens

| # | File | What changed |
|---|---|---|
| 1 | `Main` | New header (title, "N week streak" pill, page bar). The streak banner is removed. Streak sheet and the hint states are behind the `sheet` and `hint` props. |
| 3 | `Exercises` | Header with pill and page bar. |
| 4 | `NewExercise` | Preselected category (prop `category`). The "+ New" chip is 44 dp. |
| 6 | `Tools` | New tile order. Header with pill and page bar. The Import / Export tile reads "Last exported 3 weeks ago". |
| 7 | `ExerciseLog` | Pencil per set, edit-set state, weight rounded to one decimal (39.9 kg), hint cards and callouts. |
| 13 | `Settings` | "Load presets" row under Data. New Help card with "Replay tutorial". The hint reads "Used by cardio activities." |
| 15, 16, 32, 46 | `HomeEmpty`, `ExercisesEmpty`, `RoutinesEmpty`, `CardioEmpty` | Page bar, no pill. The Exercises, Cardio and Routines empty states have a "Load presets" button. |
| 24 | `ImportExport` | A "Last exported" row under the Export text. |
| 26, 30 | `ExerciseEdit`, `ExerciseEditCardio` | The Type row shows only for strength exercises. Chips are 44 dp. |
| 29 | `CardioLog` | The main button reads "Finish session". |
| 31, 45 | `Routines`, `Cardio` | Header with pill and page bar. |
| 39 | `Statistics` | The streak card is removed. (STAT-10, labels on grid lines, is a rule change not yet drawn.) |
| 40 | `HomeStreak` | Now Home with the streak details sheet (12-week dots). Replaces the old streak banner board. |
| 41 | `DateTimeModal` | The reset label is "Reset to start" when the exercise already has sets. |
| 47 | `NewCardio` | Chips are 44 dp. |

Header changes apply to the five swipe pages and their empty states only. Every other screen keeps its header.

## 3. Not wireframed (build minimally, in the style of the neighbouring screens, and log it)

- "Discard changes?" on Edit exercise, Edit routine, Edit weight entry and Edit cardio activity (DISC-1). Reuse the Edit session dialog.
- The confirmation after loading presets (PRE-12, proposed).
- The Tools tile and the Import / Export row when the user has **never exported** ("Never exported", "Never").
- The streak sheet when the streak is long, when there are fewer than 12 weeks of history (use gray dots for weeks before the first workout), or when the pill is tapped while the sheet is open.
- Light mode for every new screen (LIGHT-1).
- The pill at 360 dp with a long title (Exercises, Routines): check that it fits and truncate the title, never the pill.
- Preset packs when everything in a pack already exists: show "0 new" and untick the row.
- The first-run flow's back behaviour from Start, and a system back press on Welcome (exit the app).
- Title cross-fade timing and the half-lit page-bar segments (screen 54 shows one frame).
- Hints at larger font scales (cards wrap; callouts must keep the arrow aligned to the control).

## 4. Wireframe README

In phase U0, add screens 54 to 74 and the changed-screen notes above to `docs/wireframes/README.md`, and keep the file map in the same format.
