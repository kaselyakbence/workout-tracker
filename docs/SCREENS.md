# Screens

The wireframes are the visual reference: a canvas of phone-sized artboards (390 x 844), numbered in their titles: 1 to 28 from sprint 1, 29 to 38 added in sprint 2 (`docs/sprint2/SCREENS_SPRINT2.md`, merged here in phase S0; the map of files is `docs/wireframes/README.md`). This document makes the package self-contained: each screen's purpose, layout, states, data and navigation. If the wireframe and this file disagree on **layout**, the wireframe wins; on **behaviour**, `PRODUCT_SPEC.md` wins.

Wireframe sample data (names, numbers, dates) is placeholder. Do not hard-code it.

## Navigation map

```
Drawer (hamburger on top-level screens)
 ├─ Home ───────────────► Unfinished sheet (banner) · Routine in progress (card) · Import modal (first run)
 ├─ Exercises ──────────► New exercise (sheet) · Exercise detail (strength or cardio)
 │                         └─ tabs: Log · History · Graph (swipeable) ──► Edit exercise · Edit session
 ├─ Routines ───────────► Edit routine (new) · Routine (not started) ──► Run · Edit routine
 │                         └─ Run ──► Swap sheet · Log (with previous/next strip) · Finish workout dialog
 ├─ Categories ─────────► Edit category (sheet) · New category (dialog)
 ├─ Tools (hub)
 │    ├─ History (all) ─► Edit session
 │    ├─ Calendar ──────► History (all) for a day
 │    ├─ Weight (tabs: Log · History · Graph)
 │    └─ Import / Export (modal)
 └─ Settings ───────────► Import / Export (modal) · Hidden items
```

- Top-level screens (Home, Exercises, Routines, Categories, Tools, Settings) show a **hamburger** that opens the drawer. The drawer is a left panel (about 304 px) over a dimmed scrim; tapping the scrim closes it. The active item is highlighted.
- Detail and sub screens (exercise detail, Calendar, History, Weight, Hidden items, Edit screens) show a **back arrow** (or a close X for edit screens).
- Sheets are bottom sheets with a drag handle and rounded top corners; dialogs are centred cards over a scrim.

## Inventory

| # | Wireframe title | Route / kind | Purpose |
|---|---|---|---|
| 1 | Home | `/` | Last workout summary, draft banner |
| 2 | Menu (open) | drawer | Navigation |
| 3 | Exercises | `/exercises` | List, search, category filter |
| 4 | New exercise | bottom sheet | Create an exercise |
| 5 | Categories | `/categories` | Grid of categories |
| 6 | Tools | `/tools` | Hub for History, Calendar, Weight, Import/Export |
| 7 | Log sets | `/exercises/:id` tab Log | Create an entry |
| 8 | Exercise history | `/exercises/:id` tab History | Entries of one exercise |
| 9 | Exercise graph | `/exercises/:id` tab Graph | Metric over time |
| 10 | Calendar | `/tools/calendar` | Workout days |
| 11 | History (all) | `/tools/history` | Entries across exercises by date range |
| 12 | Weight | `/tools/weight` | Body measurements (Log/History/Graph) |
| 13 | Settings | `/settings` | Theme, units, timer, drafts, week start |
| 14 | Unfinished exercise | bottom sheet | Resume / Save / Discard a draft |
| 24 | Import / Export (modal) | dialog | Backup and restore |
| 25 | Edit session | `/entries/:id/edit` | Edit or delete an entry |
| 26 | Edit exercise | `/exercises/:id/edit` | Rename, category, hide |
| 27 | Edit category | bottom sheet | Rename, hide |
| 28 | Hidden items | `/settings/hidden` | Restore hidden exercises/categories |
| 15 to 23 | Empty variants | states of the above | See "Empty states" |
| 29 | Cardio exercise | `/exercises/:id` (cardio) | Log, History, Graph for a cardio exercise *(deferred to the next sprint, D45)* |
| 30 | Edit exercise (cardio) | `/exercises/:id/edit` | Name, fields to log, category, hide *(deferred to the next sprint, D45)* |
| 31 | Routines | drawer page | List of routines *(sprint 2)* |
| 32 | Routines (empty) | state of 31 | First run *(sprint 2)* |
| 33 | Edit routine | edit screen | Name, ordered exercises, delete *(sprint 2)* |
| 34 | Routine in progress | run screen | Progress, skip, swap, add, finish *(sprint 2)* |
| 35 | Swap exercise | bottom sheet | Choose a substitute *(sprint 2)* |
| 36 | Home (routine in progress) | state of 1 | Home with the run card *(sprint 2)* |
| 37 | Routine (not started) | detail screen | Exercises, last completed, play *(sprint 2)* |
| 38 | Log sets (from a routine) | state of 7 | Log with the previous/next strip *(sprint 2)* |

Routes for 31 to 38 are chosen when they are built (phase S8) and recorded here then.

## Screen details

### 1. Home
- App bar: hamburger, title "Home", share button.
- Optional **draft banner** (dashed accent outline card): pencil icon, "Unfinished: {exercise}", "{n} sets · expires in {x}", chevron.
- Eyebrow "YOU LAST WORKED OUT", large relative day ("Today"), small full date.
- Four stat tiles in a row: exercises, sets, reps, lb/kg lifted (mono numbers in accent colour).
- "DETAILS": one card per entry (name, time at right, sets stacked with numbered badges and `N reps x W unit`).
- *(Sprint 2: no FAB; the floating "+" button is removed, N1, HOME-6. Optional **"Routine in progress"** card above the draft banner, see 36.)*
- Content scrolls; the wireframe shows it clipped at the bottom, which implies scrolling.

### 3. Exercises
- Search field, category chips (All selected by default, pill-shaped, horizontally scrollable), list of cards: name, `Category · relative time`, right-aligned top set with caption "top set". FAB "+" opens the New exercise sheet.
- *Sprint 2:* a cardio row (Stairmaster): right column shows the last session's total duration with the caption **"last session"**; strength rows keep "top set".

### 4. New exercise (sheet)
- Name input, **Type** segmented control (Reps & weight | Reps only) with a hint that more types may come later, **Category** chips (single select, includes a dashed "+ New"), Cancel and Save buttons.
- *Sprint 2:* Type has three options (Reps & weight, Reps only, **Cardio**). For strength types a **Weight unit** control with three options: "Settings (lb)" (the label shows the current Settings unit; lb in the sample profile), "kg", "lb". For Cardio a **Fields to log** chip group: Duration (locked, always on) plus Distance, Speed, Incline, Level, Heart rate, Calories as toggle chips.

### 5. Categories
- 2-column grid of tiles: name, "N exercises", edit (three-dots) button top right. Last tile is dashed "New category", which opens a small dialog with a Name field and Cancel/Save. Footnote: "Hiding a category keeps its exercises; they show as "No category". Restore it in Settings under Hidden items."

### 6. Tools
- 2 x 2 tiles with an accent icon square, title and subtitle: History (All exercises), Calendar (Workout days), Weight (Body stats), Import / Export (Back up your data).

### 7. Log sets (exercise detail, Log tab)
- Header: back arrow, exercise name, pencil button (Edit exercise). Pill tab bar: Log | History | Graph.
- Date chip and time chip. Two stepper cards side by side: **Reps** and **Weight (unit)**; each shows a large mono number with minus and plus buttons (the number is tappable for typed input). `repsOnly`: only the Reps card, full width.
- "Add set" (primary). "THIS SESSION" with the set count, set rows with X, notes field.
- Bottom bar (rounded top): rest timer row (reset, minus, `01:45`, plus, play) and "Finish exercise" (outlined accent; disabled until a set exists).
- Empty variant (18): steppers show `0`, a dashed "No sets yet" box, Finish disabled.

### 8. Exercise history (History tab)
- One card per entry: date (bold), time (mono, right), `N sets · M reps`, sets stacked, pencil edit button. Newest first. Scrolls.
- Empty variant (19): "No history yet" with "Log a set".

### 9. Exercise graph (Graph tab)
- Metric chips (Max weight | Volume | Max reps), From and To date fields, a chart card, two stat tiles (Best, Sessions).
- Chart: y-axis tick labels on the left, dashed horizontal grid, x labels as dates, and points drawn as **vertical stems with a round dot on top** ("lollipop") in the accent colour.
- Empty variant (20): same frame, "No data" centred in the chart, stats `–` and `0`.

### 10. Calendar
- App bar: back arrow, "Calendar". Month pills, weekday header, 5 to 6 week grid of rounded day cells (number top, dumbbell marker below when there was a workout, today outlined). Legend "Days with logged exercises". Selected-day card with chevron.
- Empty variant (22): no markers; dashed "No workouts yet" card.

### 11. History (all)
- Back arrow, "History", Start and End date fields, then entry cards: **exercise name** (bold) with edit pencil, date and time on the next line, sets stacked.
- Empty variant (21): "No history yet", "Log an exercise". If entries exist but none in range, show "Nothing in this date range" instead.

### 12. Weight
- Back arrow, "Weight", pill tabs Log | History | Graph.
- **Log:** date and time chips; Weight and Body fat stepper cards; "ADD MEASUREMENT" dashed chips (Muscle mass, Water, Waist, Chest, Custom); notes; "Save entry" at the bottom.
- **History:** cards per entry with rows (label, mono value, small delta).
- **Graph:** metric chips (Weight, Body fat), chart card (same lollipop style), stat tiles Latest and "Since {first date}".
- Empty variant (23): History and Graph show "No entries yet" / "No data" with "Add your first entry".

### 13. Settings
- Cards with a small uppercase section label: **APPEARANCE** (Theme segmented Dark | Light | System), **UNITS** (Weight segmented), **TRAINING** (Rest timer stepper `01:45`, Unfinished sets stepper `3 days`, Week starts on Mon | Sun), **DATA** (Import / Export row, Hidden items row).
- In the wireframe, choosing Light re-colours the Settings screen as a preview. In the app the theme applies globally.
- *Sprint 2:* the **Units** card now has Weight and **Distance and speed** (km and km/h / mi and mph). **Training** gains the switch **"Start timer after each set"**. The theme control still previews light mode on this screen.

### 14. Unfinished exercise (sheet)
- Over a dimmed Home. "UNFINISHED EXERCISE", exercise name, "Started {date} · {time}", sets stacked, an explanatory note about expiry, then **Resume** (primary), **Save as finished** and **Discard** (red-tinted outline).

### 24. Import / Export (modal)
- Centred dialog with a close X. Idle: EXPORT section (description, "Export backup" primary), divider, IMPORT section (description, "Choose file..."). Preview step: heading "Import backup", counts table (Exercises, Categories, Logged exercises, Sets, Body measurements), a note that existing items are skipped, buttons Back and Import.

### 25. Edit session
- Close X, "Edit session", exercise name, date and time chips, column labels REPS and WEIGHT (unit), rows with a badge, two input fields and an X, dashed "+ Add set", bottom bar with "Save changes" and a red-tinted "Delete session". Delete opens a confirmation dialog (Cancel / Delete).

### 26. Edit exercise
- Close X, name input (with note "Renaming also updates it everywhere in your history."), **Type** shown read-only with a lock icon and note, category chips, "Save changes" and "Hide exercise". Hide opens a confirmation dialog (Cancel / Hide).
- *Sprint 2:* strength exercises get a **Weight unit** control (the sample shows "Settings (lb)" selected) and a **Rest time** block (the sample shows a custom 02:00) (minus/plus, "Use default rest time" button visible when a custom value is set). Type stays locked. Cardio exercises use screen 30.

### 27. Edit category (sheet)
- Name input, "N exercises use this category.", Cancel and Save, divider, "Hide category" with a note.

### 28. Hidden items
- Back arrow, intro text, **EXERCISES** and **CATEGORIES** lists. Each card: name, meta line, **Restore** pill button (becomes a muted "Restored" state after tapping).

### 2. Menu (sprint 2)
- Item order: Home, Exercises, **Routines**, Categories, Tools; Settings at the bottom. Routines is active; the "LATER" section and "Soon" tag are gone.

*Sprint 2:* Not changed visually but changed in behaviour: the Log, History and Graph tabs (swipe and keep-alive, NAV-1 to NAV-3), the stepper pre-fill (LOG-3'), the rest timer bar (TIMER-1' to TIMER-12), and every screen near the bottom edge (LAYOUT-1, LAYOUT-2).

## Sprint 2 screens (29 to 38)

> **Cardio (29, 30, the Cardio type in 4, the cardio row in 3, the "Distance and speed" row in 13 and the cardio not-wireframed items) is deferred to the next sprint (D45).** The Settings row is hidden until then. The descriptions are kept as the draft for re-specification.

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

## Empty states (15 to 23)

All use the same pattern: a large rounded square icon (muted), a title, one or two lines of muted text, and a primary button. Home's first-run variant is richer: accent logo square, "No workouts yet", two buttons (Add your first exercise, Import a backup) and a three-step "How it works" card.

| # | Screen | Title | Primary action |
|---|---|---|---|
| 15 | Home | No workouts yet | Add your first exercise |
| 16 | Exercises | No exercises yet | Add exercise |
| 17 | Categories | No categories yet | New category |
| 18 | Log (new exercise) | No sets yet (inline) | Add set |
| 19 | Exercise history | No history yet | Log a set |
| 20 | Exercise graph | No data (inline in chart) | none |
| 21 | History (all) | No history yet | Log an exercise |
| 22 | Calendar | No workouts yet (card) | none |
| 23 | Weight | No entries yet / No data | Add your first entry |

## Not wireframed (implement minimally and consistently)

See `DECISIONS.md` "Not wireframed": date and time pickers, the file picker UI, notification/permission prompts, snackbars/toasts, error states for invalid input, the unsaved-changes prompt on Edit session, Discard confirmation for a draft, editing/deleting a body measurement, and the Routines item (disabled; enabled in sprint 2).

Sprint 2 (build minimally, consistent with neighbours, and log in DECISIONS):

- The **ongoing rest notification** (system UI): title "Rest · {exercise}", live countdown.
- **Edit session for a cardio entry**: wireframe 25's structure with a duration field and one field per tracked metric per interval.
- **Routine exercise picker** ("+ Add exercises" in the editor, and "+ Add exercise for today" in a run): list of visible exercises with search and category chips, multi-select in the editor, single-select for a run; excludes exercises already in the routine or run.
- **Start conflict dialog**: starting a routine while another run is active.
- The **Unfinished sheet and Home cards for cardio** (intervals instead of sets).
- Cardio rows in **Home details, History (all) and the share text** (intervals stacked, CARD-9 format).
- Inline errors for cardio inputs (duration at least 1 second, ranges).
- **Hidden exercises inside a routine** (a "Hidden" tag in the editor).
- The **Reorder** gesture feedback in the routine editor.

## Visual check list for sprint 2 (new and changed screens)

Per screen: header and app bar, card radii and borders, spacing, status dots and progress bar (34), chip states (4, 26, 30), the switch (13), icon style (swap, skip, play, drag handle), copy text, and the light-mode rendering of every new component (no light wireframe exists; judge against `DESIGN_TOKENS.md`).
