# Wireframe sources

These are the exact files of the wireframe canvas (390 x 844 artboards). They are **HTML with inline styles**, so you can read every colour, size, radius, spacing, font size and string directly from them. Use them to build the "exact values" list required by the visual fidelity protocol.

They are reference material, not code to port. They use a small templating runtime (`<sc-for>`, `{{ ... }}`, a `<script type="text/x-dc">` block) that is not available here, so they will not render by themselves. Read them as source. If screenshots exist in `docs/wireframes/screenshots/` (one PNG per artboard, named like `01-home.png`), use those for the visual comparison.

Conventions inside the files:

- Colours are literal hex values; they match `DESIGN_TOKENS.md`. The accent is the `{{accent}}` hole (default `#C8F25C`).
- Sizes are CSS pixels at a 390-wide artboard. Treat 1 px as 1 dp.
- Sample text and numbers are placeholders (see `../WIREFRAME_SAMPLE_DATA.md`).
- Interactive behaviour (drawer toggle, tab switching, dialogs) is implemented in the small script block at the bottom of a file; use it to see states, but the rules come from `PRODUCT_SPEC.md`.

## File to screen map

| File | Artboard # and title |
|---|---|
| `Main.dc.html` | 1 Home |
| `Drawer.dc.html` | 2 Menu (open) |
| `Exercises.dc.html` | 3 Exercises |
| `NewExercise.dc.html` | 4 New exercise |
| `Categories.dc.html` | 5 Categories |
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
| `ExerciseEdit.dc.html` | 26 Edit exercise (with hide confirmation) |
| `CategoryEdit.dc.html` | 27 Edit category |
| `HiddenItems.dc.html` | 28 Hidden items |
| `HomeEmpty.dc.html` | 15 Home (first run) |
| `ExercisesEmpty.dc.html` | 16 Exercises (empty) |
| `CategoriesEmpty.dc.html` | 17 Categories (empty) |
| `ExerciseLogEmpty.dc.html` | 18 New exercise, no sets |
| `ExerciseHistoryEmpty.dc.html` | 19 Exercise history (empty) |
| `ExerciseGraphEmpty.dc.html` | 20 Exercise graph (no data) |
| `HistoryAllEmpty.dc.html` | 21 History (empty) |
| `CalendarEmpty.dc.html` | 22 Calendar (empty) |
| `WeightEmpty.dc.html` | 23 Weight (empty; History and Graph tabs) |
| `CardioLog.dc.html` | 29 Cardio exercise (Log / History / Graph tabs, switched by state) *(sprint 2)* |
| `ExerciseEditCardio.dc.html` | 30 Edit exercise (cardio); a thin wrapper that imports `ExerciseEdit.dc.html` with `kind="cardio"` *(sprint 2)* |
| `Routines.dc.html` | 31 Routines *(sprint 2)* |
| `RoutinesEmpty.dc.html` | 32 Routines (empty) *(sprint 2)* |
| `RoutineEdit.dc.html` | 33 Edit routine (with delete confirmation) *(sprint 2)* |
| `RoutineRun.dc.html` | 34 Routine in progress (skip, swap, add, Finish dialog) *(sprint 2)* |
| `RoutineSwap.dc.html` | 35 Swap exercise *(sprint 2)* |
| `HomeRoutine.dc.html` | 36 Home with a routine in progress; a thin wrapper that imports `Main.dc.html` with `routine=true` *(sprint 2)* |
| `RoutineDetail.dc.html` | 37 Routine (not started) *(sprint 2)* |
| `ExerciseLogRoutine.dc.html` | 38 Log sets from a routine; a thin wrapper that imports `ExerciseLog.dc.html` with `routine=true` *(sprint 2)* |
| `canvas.json` | layout of the canvas (positions and titles) |

**Changed in sprint 2:** `Main.dc.html` (no "+" button; optional routine card), `Drawer.dc.html` (Routines item), `Exercises.dc.html` (cardio row and per-row caption), `NewExercise.dc.html` (Cardio type, weight unit, fields to log), `ExerciseEdit.dc.html` (weight unit, rest time, cardio variant), `Settings.dc.html` (distance and speed, auto-start switch), `ExerciseLog.dc.html` (optional previous/next strip when opened from a routine), `Routines.dc.html` (cards open the Routine screen). See `../sprint2/SCREENS_SPRINT2.md`.

Thin wrappers (`ExerciseEditCardio`, `HomeRoutine`) only pass a flag to another file; read the imported file for the markup.
