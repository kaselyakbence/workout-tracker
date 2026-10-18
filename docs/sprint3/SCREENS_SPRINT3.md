# Sprint 3 screens

New and changed screens with their wireframe files in `docs/wireframes/` (the README there maps every file). The visual fidelity protocol applies as before: read the markup, take exact values from it, compare on a 390 x 844 dp window with the debug seeder (profiles in `docs/WIREFRAME_SAMPLE_DATA.md`, sprint 3 appendix at its end). In phase T0 the agent merges these descriptions into `docs/SCREENS.md`.

## Removed (superseded, do not build)

| # | Screen | Why |
|---|---|---|
| 5 | Categories (list) | replaced by the filter sheet (49), rename in New/Edit exercise, hide in Settings (52) |
| 17 | Categories (empty) | same |
| 27 | Edit category (sheet) | replaced by the Rename category dialog (51) |

Their wireframe files are not part of the handoff folder. On the canvas they are labelled "SUPERSEDED, do not build".

## Changed screens

| # | Screen | File | What changed |
|---|---|---|---|
| 1 | Home | `Main.dc.html` | **Share button removed** (N14). With a routine, a **text line** (accent play glyph, "Routine" muted, routine name bold) above the cards **replaces** the "DETAILS" label (N17). Optional floating **streak banner** (see 40). |
| 2 | Menu | `Drawer.dc.html` | Items: Home, Exercises, **Cardio**, Routines, Tools; Settings at the bottom. **Categories is gone.** |
| 3 | Exercises | `Exercises.dc.html` | The chip row is replaced by one **filter pill** under the search field: "Category: All ▾" (accent-filled "{name} ▾" when filtered). Cardio is not listed here. |
| 4 | New exercise | `NewExercise.dc.html` | Two types only (Reps & weight, Reps only). The category chips have a **Rename** button (rename mode with pencils) and "+ New" opens the New category dialog. |
| 6 | Tools | `Tools.dc.html` | Fifth tile **Statistics** ("Totals and trends"), after Weight and before Import / Export. |
| 7 | Log sets | `ExerciseLog.dc.html` | **No date/time chips.** "Add set" is narrower and shares its row with a 54 x 54 **date/time button** (accent dot when changed). The Weight card header has a **`kg \| lb` switch**. |
| 10 | Calendar | `Calendar.dc.html` | The selected-day card shows the **routine text line** under the date for each routine finished that day. |
| 13 | Settings | `Settings.dc.html` | New **Categories** row at the top of the DATA card (above Hidden items). Units card has **Distance and speed**; Training has the **Start timer after each set** switch (sprint 2 design, now with the distance row visible again). |
| 26 | Edit exercise | `ExerciseEdit.dc.html` | Same category chips with **Rename** and "+ New" as New exercise. For cardio activities the file shows the cardio variant (see 30). |
| 28 | Hidden items | `HiddenItems.dc.html` | **Exercises only** (categories are hidden and shown in Settings > Categories); the intro text says so. |
| 29 | Cardio activity | `CardioLog.dc.html` | **Redesigned**: one set of values per session; Duration card, one stepper card per field (the sample: Level, Calories and the custom field Floors); bottom bar with Finish exercise and the date/time button. History: stacked label/value rows. Graph: chips Duration plus each field. Back arrow returns to the Cardio list. |
| 30 | Edit cardio activity | `ExerciseEditCardio.dc.html` (imports `ExerciseEdit.dc.html` with `kind="cardio"`) | Title "Edit cardio activity"; **Fields to log** group with the custom field chip (Floors, pencil) and the dashed "+ Custom field"; no category, unit or rest rows; the button reads "Hide activity". |
| 34 | Routine in progress | `RoutineRun.dc.html` | In the Finish workout dialog **"Finish, keep routine as it was" is primary**; bottom button can be **Discard workout** (see 43). |

## New screens

| # | Screen | File | Purpose |
|---|---|---|---|
| 39 | Statistics | `Statistics.dc.html` | Tools > Statistics |
| 40 | Home (streak banner) | `HomeStreak.dc.html` (imports `Main.dc.html` with `streak`) | Home with the floating streak banner |
| 41 | Date and time (modal) | `DateTimeModal.dc.html` | Behind the date/time button |
| 42 | Log sets (date changed) | `ExerciseLogDateChanged.dc.html` (imports `ExerciseLog.dc.html` with `custom-time`) | Log screen after the time was changed |
| 43 | Routine in progress (nothing done) | `RoutineRunFresh.dc.html` (imports `RoutineRun.dc.html` with `fresh`) | Run screen with Discard workout |
| 44 | Custom field (cardio) | `CustomFieldSheet.dc.html` | Add or edit a custom cardio field |
| 45 | Cardio (list) | `Cardio.dc.html` | The Cardio main page |
| 46 | Cardio (empty) | `CardioEmpty.dc.html` | First-run state |
| 47 | New cardio activity | `NewCardio.dc.html` | Sheet to create a cardio activity |
| 48 | Exercises (category filter on) | `ExercisesChest.dc.html` (imports `Exercises.dc.html` with `category="Chest"`) | Exercises filtered to a category |
| 49 | Category filter sheet | `CategoryFilterSheet.dc.html` | The filter's bottom sheet |
| 50 | New category (dialog) | `NewCategoryDialog.dc.html` | Create a category |
| 51 | Rename category (dialog) | `RenameCategoryDialog.dc.html` | Rename a category |
| 52 | Settings: Categories | `SettingsCategories.dc.html` | Show or hide each category |
| 53 | Home (no routine) | `HomeNoRoutine.dc.html` (imports `Main.dc.html` with `plain`) | Home when the last workout was not a routine ("DETAILS" label on the left) |

## Details

### 1 and 53. Home
- App bar: hamburger and title only (no share button).
- **Routine line** (when the last workout belongs to a finished routine): left-aligned, 14 px; a 12 px accent play glyph, "Routine" in `muted`, the name in bold; 18 dp above and 10 dp below. **No "DETAILS" label in this case.**
- **No routine** (screen 53): the "DETAILS" label (12 / 700, uppercase, letter-spacing 0.08em, `muted`) on the left, as before.
- **Streak banner** (screen 40) is not part of the scrolling content.

### 40. Streak banner
- A floating card: `raised` fill, 1 px `lineStrong` border, radius 18, a soft shadow (about `0 10px 28px` at 55% black), 20 dp from the left and right and **28 dp above the bottom edge**; a 40 x 40 accent rounded square with a flame glyph; title "4-week streak" (15 / 700); text "You've trained at least once a week for 4 weeks." (12, muted). **No close button.** The whole card is the dismiss target. It disappears after **5 seconds** (the artboard stays visible; the timing is in the spec).

### 3, 48, 49. Exercises filter
- Under the search field, a pill: 44 high, radius 22, `lineStrong` border, "Category: All" and a chevron; when a category is chosen, accent fill with dark text, bold "{name}" and a chevron.
- **Sheet (49):** handle, title "Category" (22 / 700), a list of rows (54 high, hairline dividers): a 24 px radio (selected = accent ring and dot), the name, the exercise count in mono at the right. First row "All exercises (29)". Then the categories alphabetically. Tapping a row applies and closes. No edit icons, no create row.

### 4, 26, 50, 51. Category chips in New/Edit exercise
- "Category (optional)" label with a **Rename** text button (accent, 13 / 700, 44 dp high) at the right. Chips: None, the categories, dashed "+ New".
- **Rename mode:** the button reads "Done"; each category chip becomes dashed with an accent pencil; "None" stays plain; "+ New" is hidden; hint "Tap a category to rename it." Tapping a chip opens the dialog (51).
- **New category dialog (50):** "New category", a Name field, Cancel and Save. **Rename category dialog (51):** "Rename category", the line "5 exercises use this category. They keep it under the new name.", a Name field, Cancel and Save.

### 52. Settings > Categories
- Back arrow, "Categories". Intro text (hidden categories disappear from the filter and the pickers; exercises keep working and keep their history; create and rename when adding or editing an exercise). A card with one row per category: name, "{n} exercises" (plus " · hidden" when off), and a switch (52 x 30 track; on = accent).

### 45 to 47. Cardio list and new activity
- **List:** menu button and "Cardio"; cards (72 high): name, meta ("Yesterday", "9 days ago", "No sessions yet") and at the right the last session's duration in mono with the caption "last session". FAB "+" bottom right.
- **Empty state (46):** "No cardio yet" with the text "Add the machines or activities you do, such as a treadmill or a rowing machine, and choose what to log for each." and the button "Add cardio activity".
- **New cardio activity sheet (47):** title, Name field (placeholder "e.g. Treadmill"), **Fields to log**: Duration (locked chip with a check), the six preset toggle chips, a dashed "+ Custom field" chip, the hint "Duration is always logged. Pick what this machine or activity shows, or add your own field.", Cancel and Save. No category.

### 29 and 30. Cardio activity page and edit
- As in `SPEC_CHANGES.md` section B and the earlier description: Duration card, field cards, bottom bar with Finish exercise and the date/time button; History rows; Graph chips. Edit cardio activity has the Fields to log group and no category, unit or rest rows.

### 7, 41, 42. Log screen
- Content starts with the Reps and Weight cards. **Weight card header:** "Weight" at the left, a `kg | lb` switch at the right (selected unit = accent-filled 12 px pill; each half a 44 dp target). **Add row:** "Add set" (accent, flexible width, 54 high) and the 54 x 54 outlined date/time button with an accent dot when changed. Header `THIS SESSION · dd/MM HH:mm` when changed.
- **Modal (41):** centred dialog "Date and time", the note, a date field and a time field (56 high, mono), "Reset to now" (accent text, only when changed), Cancel and Done.

### 39. Statistics
- Back arrow and "Statistics". Range chips, period row (earlier button, label, later button), streak card (flame square, `4 weeks`, "Current streak · at least 1 workout a week", "Best 9 weeks"), 2 x 2 totals tiles, the workouts chart card, the Most trained card with an Exercises | Categories switch and five ranked rows. The page scrolls.

### 43. Routine in progress, nothing done
- Same layout as 34 with every exercise To do and the first marked NEXT UP. Bottom bar: danger-outlined **Discard workout** with the note; confirmation dialog "Discard this workout?" with Cancel / Discard.

### 44. Custom field sheet
- Name, Unit (optional; note that custom units are not converted), a four-way step switch (0.1, 1, 5, 10), Save and Cancel, a divider, **Hide field** with its explanation.

## Not wireframed (build minimally, consistent with neighbours, and log in DECISIONS)

- **Statistics empty state** (no finished entries at all) and the line "Nothing logged in this period."
- **Edit session for a cardio entry**; the **Unfinished sheet and Home cards for cardio**.
- **Validation errors**: duplicate or too long custom field names, duplicate category names, cardio duration under 1 second.
- **Routine picker** and **start-conflict dialog** (from sprint 2) now also list cardio activities (two groups).
- **Visual feedback for swipes** (page transitions, edge swipe progress): platform defaults.
- The platform **date and time pickers**, themed to match.
