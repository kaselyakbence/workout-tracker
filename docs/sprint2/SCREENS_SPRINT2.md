# Sprint 2 screens

New and changed screens, with their wireframe files in `docs/wireframes/` (the README there maps every file). The same visual fidelity protocol applies: read the markup, take exact values from it, compare on a 390 x 844 dp window with the debug seeder (profiles in `docs/WIREFRAME_SAMPLE_DATA.md`, sprint 2 additions at its end).

In phase S0 the agent merges the screen descriptions into `docs/SCREENS.md`.

## Changed screens

| # | Screen | File | What changed |
|---|---|---|---|
| 1 | Home | `Main.dc.html` | The floating "+" button is removed (N1). Optional **"Routine in progress"** card above the draft banner (see 36). |
| 2 | Menu | `Drawer.dc.html` | Item order: Home, Exercises, **Routines**, Categories, Tools; Settings at the bottom. Routines is active; the "LATER" section and "Soon" tag are gone. |
| 3 | Exercises | `Exercises.dc.html` | A cardio row (Stairmaster): right column shows the last session's total duration with the caption **"last session"**; strength rows keep "top set". |
| 4 | New exercise | `NewExercise.dc.html` | Type has three options (Reps & weight, Reps only, **Cardio**). For strength types a **Weight unit** control with three options: "Settings (lb)" (the label shows the current Settings unit; lb in the sample profile), "kg", "lb". For Cardio a **Fields to log** chip group: Duration (locked, always on) plus Distance, Speed, Incline, Level, Heart rate, Calories as toggle chips. |
| 13 | Settings | `Settings.dc.html` | **Units** card now has Weight and **Distance and speed** (km and km/h / mi and mph). **Training** gains the switch **"Start timer after each set"**. The theme control still previews light mode on this screen. |
| 26 | Edit exercise | `ExerciseEdit.dc.html` | Strength: a **Weight unit** control (the sample shows "Settings (lb)" selected) and a **Rest time** block (the sample shows a custom 02:00) (minus/plus, "Use default rest time" button visible when a custom value is set). Type stays locked. |

Not changed visually but changed in behaviour: the Log, History and Graph tabs (swipe and keep-alive, NAV-1 to NAV-3), the stepper pre-fill (LOG-3'), the rest timer bar (TIMER-1' to TIMER-12), and every screen near the bottom edge (LAYOUT-1, LAYOUT-2).

## New screens

| # | Screen | File | Purpose |
|---|---|---|---|
| 29 | Cardio exercise | `CardioLog.dc.html` | The exercise screen for a cardio exercise: tabs Log, History, Graph (state-switched in the wireframe; real tabs with swipe in the app). |
| 30 | Edit exercise (cardio) | `ExerciseEditCardio.dc.html` | Name, locked type "Cardio", **Fields to log** chips, category, Save, Hide. No unit or rest rows. |
| 31 | Routines | `Routines.dc.html` | List of routines, with the active one outlined. |
| 32 | Routines (empty) | `RoutinesEmpty.dc.html` | First-run state. |
| 33 | Edit routine | `RoutineEdit.dc.html` | Name, ordered exercises, add, save, delete (with confirmation dialog). |
| 34 | Routine in progress | `RoutineRun.dc.html` | The run screen: progress, item cards, skip, swap, add, Finish workout dialog. |
| 35 | Swap exercise | `RoutineSwap.dc.html` | Bottom sheet to choose a substitute. |
| 36 | Home (routine in progress) | `HomeRoutine.dc.html` | Home with the "Routine in progress" card (same file as Home with a flag). |
| 37 | Routine (not started) | `RoutineDetail.dc.html` | The routine's exercise list with last completed, edit pencil and a play button; modelled on the old app's routine screen. |
| 38 | Log sets (from a routine) | `ExerciseLogRoutine.dc.html` | The Log screen with the previous/next strip in the bottom bar (same file as Log with a flag). |

## Details of the new screens

### 29. Cardio exercise
- Header: back arrow, name, pencil (to Edit exercise). Pill tabs Log | History | Graph (swipeable in the app).
- **Log:** date and time chips; a compact **Duration** card (label, large mono `20:00`, minus and plus of one minute at the right); stepper cards in two columns for each tracked metric (the wireframe shows Level and Calories); **Add interval** (primary); "THIS SESSION" with `{n} intervals · 25:00` at the right and rows `badge  20:00 · Level 6 · 210 kcal` with an X; notes; bottom bar with only **Finish exercise** (outlined accent). No rest timer.
- **History:** cards like the strength History: date (bold), time and pencil at the right, summary `2 intervals · 25:00`, intervals stacked with numbered badges.
- **Graph:** metric chips (Duration, then each tracked metric), From/To date fields, the same lollipop chart card, tiles Best and Sessions. Duration is plotted in minutes (total per session), Level as the session maximum, Calories as the session total.

### 31. Routines
- App bar with hamburger and "Routines". Tapping a card opens the Routine screen (37), or the run screen (34) for the active routine. A card per routine: name (17 bold), meta line (`4 exercises`, or accent-coloured `In progress · 2 of 5 done` for the active run), a muted preview of exercise names, and a 52 x 52 rounded accent **play** button (Start, or Resume for the active run). The active routine's card has an accent outline. FAB "+" bottom right (28 above the safe area).

### 37. Routine (not started)
- Header: back arrow, routine name, pencil (to the editor). Under it a muted hint line. One card per exercise (radius 16, 68 min height): name (16 / 600), meta `{category} · last completed 3 years ago` or `never logged`, chevron. Tapping a card starts the run at that exercise. A 60 x 60 accent rounded-square **play** button at the bottom right starts the run at the first exercise.

### 38. Log sets (from a routine)
- Same as screen 7, plus a strip at the top of the bottom bar (above the timer row), separated by a hairline: a 52 x 44 **‹** button (disabled style when first), the centre text `Push day · 1 of 5` (14 / 700) with `Next: Incline Press` (12, muted) below, and a 52 x 44 **›** button. The strip appears only when the screen was opened from a routine or run.

### 33. Edit routine
- Close X, "Edit routine", Name field, section label EXERCISES with "N in order", cards with a drag handle (six dots), name, category meta and an X; dashed "+ Add exercises"; bottom bar **Save routine** and a danger-outlined **Delete routine** which opens the confirmation dialog ("Delete Push day? The routine is removed. Your logged exercises and history are not affected.").

### 34. Routine in progress
- Header: back arrow, routine name. Under it: progress text (`2 of 5 done · 1 skipped`), "Started 17:00" at the right (mono), and a segmented bar with one segment per item (accent = done, grey = skipped, dark = to do).
- Item cards (radius 16): a 28 px status dot at the left (accent with check = done; dashed ring = to do; ring with dash = skipped), name and meta (`5 sets · top 8 × 88 lb` when done, `Chest · last 12 × 30 lb` when to do, `Skipped`), and "Instead of {original}" when swapped. The **next up** card has an accent outline and a small `NEXT UP` label. To-do cards have two 44 px icon buttons at the right: **swap** and **skip**. Skipped cards have an **Undo** pill. Done cards end with a chevron. Tapping the card body opens that exercise's Log.
- Dashed "+ Add exercise for today". Bottom bar **Finish workout** (primary).
- **Finish workout** dialog when the run differs from the routine: "Finish workout?" with text such as "This workout differs from Push day: 1 skipped, 1 swapped. Update Push day to match, or keep it as it was?", buttons **Finish and update routine** (primary), **Finish, keep routine as it was** (outlined), **Keep training** (text).

### 35. Swap exercise
- Over a dimmed run screen, a 700 dp tall sheet: handle, "Swap {exercise}", note "For this workout only. The routine stays as it is until you finish.", a search field, section **SAME CATEGORY · {CATEGORY}** and **OTHER EXERCISES** with radio rows (name, meta such as `Triceps · last 3 weeks ago`), buttons Cancel and **Swap**.

### 36. Home with routine in progress
- A card above the draft banner: 1.5 px accent border, 36 px accent square with a play glyph, "Routine in progress", "Push day · 2 of 5 done", chevron. Opens screen 34.

## Not wireframed (build minimally, consistent with neighbours, and log in DECISIONS)

- The **ongoing rest notification** (system UI): title "Rest · {exercise}", live countdown.
- **Edit session for a cardio entry**: wireframe 25's structure with a duration field and one field per tracked metric per interval.
- **Routine exercise picker** ("+ Add exercises" in the editor, and "+ Add exercise for today" in a run): list of visible exercises with search and category chips, multi-select in the editor, single-select for a run; excludes exercises already in the routine or run.
- **Start conflict dialog**: starting a routine while another run is active.
- The **Unfinished sheet and Home cards for cardio** (intervals instead of sets).
- Cardio rows in **Home details, History (all) and the share text** (intervals stacked, CARD-9 format).
- Inline errors for cardio inputs (duration at least 1 second, ranges).
- **Hidden exercises inside a routine** (a "Hidden" tag in the editor).
- The **Reorder** gesture feedback in the routine editor.

## Check list for the visual comparison (new and changed)

Per screen: header and app bar, card radii and borders, spacing, status dots and progress bar (34), chip states (4, 26, 30), the switch (13), icon style (swap, skip, play, drag handle), copy text, and the light-mode rendering of every new component (no light wireframe exists; judge against `DESIGN_TOKENS.md`).
