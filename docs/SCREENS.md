# Screens

The wireframes are the visual reference: a canvas of 28 phone-sized artboards (390 x 844), numbered in their titles. This document makes the package self-contained: each screen's purpose, layout, states, data and navigation. If the wireframe and this file disagree on **layout**, the wireframe wins; on **behaviour**, `PRODUCT_SPEC.md` wins.

Wireframe sample data (names, numbers, dates) is placeholder. Do not hard-code it.

## Navigation map

```
Drawer (hamburger on top-level screens)
 ├─ Home ───────────────► Exercises (FAB) · Unfinished sheet (banner) · Import modal (first run)
 ├─ Exercises ──────────► New exercise (sheet) · Exercise detail
 │                         └─ tabs: Log · History · Graph ──► Edit exercise · Edit session
 ├─ Categories ─────────► Edit category (sheet) · New category (dialog)
 ├─ Tools (hub)
 │    ├─ History (all) ─► Edit session
 │    ├─ Calendar ──────► History (all) for a day
 │    ├─ Weight (tabs: Log · History · Graph)
 │    └─ Import / Export (modal)
 ├─ Routines (disabled, "Soon")
 └─ Settings ───────────► Import / Export (modal) · Hidden items
```

- Top-level screens (Home, Exercises, Categories, Tools, Settings) show a **hamburger** that opens the drawer. The drawer is a left panel (about 304 px) over a dimmed scrim; tapping the scrim closes it. The active item is highlighted.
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

## Screen details

### 1. Home
- App bar: hamburger, title "Home", share button.
- Optional **draft banner** (dashed accent outline card): pencil icon, "Unfinished: {exercise}", "{n} sets · expires in {x}", chevron.
- Eyebrow "YOU LAST WORKED OUT", large relative day ("Today"), small full date.
- Four stat tiles in a row: exercises, sets, reps, lb/kg lifted (mono numbers in accent colour).
- "DETAILS": one card per entry (name, time at right, sets stacked with numbered badges and `N reps x W unit`).
- FAB (rounded square, accent): opens Exercises.
- Content scrolls; the wireframe shows it clipped at the bottom, which implies scrolling.

### 3. Exercises
- Search field, category chips (All selected by default, pill-shaped, horizontally scrollable), list of cards: name, `Category · relative time`, right-aligned top set with caption "top set". FAB "+" opens the New exercise sheet.

### 4. New exercise (sheet)
- Name input, **Type** segmented control (Reps & weight | Reps only) with a hint that more types may come later, **Category** chips (single select, includes a dashed "+ New"), Cancel and Save buttons.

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

### 14. Unfinished exercise (sheet)
- Over a dimmed Home. "UNFINISHED EXERCISE", exercise name, "Started {date} · {time}", sets stacked, an explanatory note about expiry, then **Resume** (primary), **Save as finished** and **Discard** (red-tinted outline).

### 24. Import / Export (modal)
- Centred dialog with a close X. Idle: EXPORT section (description, "Export backup" primary), divider, IMPORT section (description, "Choose file..."). Preview step: heading "Import backup", counts table (Exercises, Categories, Logged exercises, Sets, Body measurements), a note that existing items are skipped, buttons Back and Import.

### 25. Edit session
- Close X, "Edit session", exercise name, date and time chips, column labels REPS and WEIGHT (unit), rows with a badge, two input fields and an X, dashed "+ Add set", bottom bar with "Save changes" and a red-tinted "Delete session". Delete opens a confirmation dialog (Cancel / Delete).

### 26. Edit exercise
- Close X, name input (with note "Renaming also updates it everywhere in your history."), **Type** shown read-only with a lock icon and note, category chips, "Save changes" and "Hide exercise". Hide opens a confirmation dialog (Cancel / Hide).

### 27. Edit category (sheet)
- Name input, "N exercises use this category.", Cancel and Save, divider, "Hide category" with a note.

### 28. Hidden items
- Back arrow, intro text, **EXERCISES** and **CATEGORIES** lists. Each card: name, meta line, **Restore** pill button (becomes a muted "Restored" state after tapping).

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

See `DECISIONS.md` "Not wireframed": date and time pickers, the file picker UI, notification/permission prompts, snackbars/toasts, error states for invalid input, the unsaved-changes prompt on Edit session, Discard confirmation for a draft, editing/deleting a body measurement, and the Routines item (disabled).
