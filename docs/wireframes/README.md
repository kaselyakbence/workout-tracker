# Wireframe sources

These are the exact files of the wireframe canvas (390 x 844 artboards). They are **HTML with inline styles**, so you can read every colour, size, radius, spacing, font size and string directly from them. Use them to build the "exact values" list required by the visual fidelity protocol.

They are reference material, not code to port. They use a small templating runtime (`<sc-for>`, `{{ ... }}`, a `<script type="text/x-dc">` block) that is not available here, so they will not render by themselves. Read them as source. If screenshots exist in `docs/wireframes/screenshots/` (one PNG per artboard, named like `01-home.png`), use those for the visual comparison.

Conventions inside the files:

- Colours are literal hex values; they match `DESIGN_TOKENS.md`. The accent is the `{{accent}}` hole (default `#C8F25C`).
- Sizes are CSS pixels at a 390-wide artboard. Treat 1 px as 1 dp.
- Sample text and numbers are placeholders (see `../WIREFRAME_SAMPLE_DATA.md`).
- Interactive behaviour (drawer toggle, tab switching, dialogs, chips, switches) is implemented in the small script block at the bottom of a file; use it to see states, but the rules come from `PRODUCT_SPEC.md`.
- **Thin wrappers** only pass a flag to another file; read the imported file for the markup. They are marked "wrapper" below.

**Superseded (not in this folder, do not build):** the Categories list (5), its empty state (17) and the Edit category sheet (27).

## File to screen map

| File | Artboard # and title |
|---|---|
| `Main.dc.html` | 1 Home |
| `Drawer.dc.html` | 2 Menu (open) |
| `Exercises.dc.html` | 3 Exercises (with the category filter pill) |
| `NewExercise.dc.html` | 4 New exercise (category chips with Rename) |
| `Tools.dc.html` | 6 Tools |
| `Settings.dc.html` | 13 Settings |
| `ExerciseLog.dc.html` | 7 Log sets |
| `ExerciseHistory.dc.html` | 8 Exercise history |
| `ExerciseGraph.dc.html` | 9 Exercise graph |
| `Calendar.dc.html` | 10 Calendar |
| `HistoryAll.dc.html` | 11 History (all) |
| `Weight.dc.html` | 12 Weight (Log / History / Graph tabs, switched by state) |
| `Draft.dc.html` | 14 Unfinished exercise |
| `ImportExport.dc.html` | 24 Import / Export (modal; idle and preview steps) |
| `SessionEdit.dc.html` | 25 Edit session (with delete confirmation) |
| `ExerciseEdit.dc.html` | 26 Edit exercise (with hide confirmation; `kind="cardio"` gives the cardio variant) |
| `HiddenItems.dc.html` | 28 Hidden items (exercises only) |
| `HomeEmpty.dc.html` | 15 Home (first run) |
| `ExercisesEmpty.dc.html` | 16 Exercises (empty) |
| `ExerciseLogEmpty.dc.html` | 18 New exercise, no sets |
| `ExerciseHistoryEmpty.dc.html` | 19 Exercise history (empty) |
| `ExerciseGraphEmpty.dc.html` | 20 Exercise graph (no data) |
| `HistoryAllEmpty.dc.html` | 21 History (empty) |
| `CalendarEmpty.dc.html` | 22 Calendar (empty) |
| `WeightEmpty.dc.html` | 23 Weight (empty; History and Graph tabs) |
| `CardioLog.dc.html` | 29 Cardio activity (Log / History / Graph tabs, switched by state) |
| `ExerciseEditCardio.dc.html` | 30 Edit cardio activity (wrapper: imports `ExerciseEdit.dc.html` with `kind="cardio"`) |
| `Routines.dc.html` | 31 Routines |
| `RoutinesEmpty.dc.html` | 32 Routines (empty) |
| `RoutineEdit.dc.html` | 33 Edit routine (with delete confirmation) |
| `RoutineRun.dc.html` | 34 Routine in progress (skip, swap, add, Finish dialog) |
| `RoutineSwap.dc.html` | 35 Swap exercise |
| `HomeRoutine.dc.html` | 36 Home with a routine in progress (wrapper: imports `Main.dc.html` with `routine=true`) |
| `RoutineDetail.dc.html` | 37 Routine (not started) |
| `ExerciseLogRoutine.dc.html` | 38 Log sets from a routine (wrapper: imports `ExerciseLog.dc.html` with `routine=true`) |
| `Statistics.dc.html` | 39 Statistics |
| `HomeStreak.dc.html` | 40 Home with the floating streak banner (wrapper: imports `Main.dc.html` with `streak=true`) |
| `DateTimeModal.dc.html` | 41 Date and time modal |
| `ExerciseLogDateChanged.dc.html` | 42 Log sets after the date was changed (wrapper: imports `ExerciseLog.dc.html` with `custom-time`) |
| `RoutineRunFresh.dc.html` | 43 Routine in progress, nothing done (wrapper: imports `RoutineRun.dc.html` with `fresh`) |
| `CustomFieldSheet.dc.html` | 44 Custom cardio field sheet |
| `Cardio.dc.html` | 45 Cardio (list) |
| `CardioEmpty.dc.html` | 46 Cardio (empty) |
| `NewCardio.dc.html` | 47 New cardio activity |
| `ExercisesChest.dc.html` | 48 Exercises with a category filter on (wrapper: imports `Exercises.dc.html` with `category="Chest"`) |
| `CategoryFilterSheet.dc.html` | 49 Category filter sheet |
| `NewCategoryDialog.dc.html` | 50 New category dialog |
| `RenameCategoryDialog.dc.html` | 51 Rename category dialog |
| `SettingsCategories.dc.html` | 52 Settings: Categories (show or hide each) |
| `HomeNoRoutine.dc.html` | 53 Home with no routine (wrapper: imports `Main.dc.html` with `plain=true`) |
| `canvas.json` | layout of the canvas (positions and titles) |

## Where each sprint changed things

- **Sprint 2:** routines, cardio draft (superseded), per-exercise unit and rest time, Settings rows. See `../sprint2/SCREENS_SPRINT2.md`.
- **Sprint 3:** see `../sprint3/SCREENS_SPRINT3.md` (Home, Menu, Exercises and the category filter, New/Edit exercise, Tools and Statistics, Log screen, Calendar, Settings, Hidden items, the Finish dialog, the redesigned cardio area, the removed Categories page).
