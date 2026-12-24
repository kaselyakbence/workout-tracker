# Screens

The wireframes are the visual reference: a canvas of phone-sized artboards (390 x 844), numbered in their titles: 1 to 28 from sprint 1, 29 to 38 added in sprint 2 (`docs/sprint2/SCREENS_SPRINT2.md`, merged here in phase S0), 39 to 53 added in sprint 3 (`docs/sprint3/SCREENS_SPRINT3.md`, merged here in phase T0; 5, 17 and 27 were removed then), 54 to 74 added in sprint 4 (`docs/sprint4/SCREENS_SPRINT4.md`, merged here in phase U0; 73 and 74 are preset data references, not app screens). 75 to 86 were added in sprint 5 (`docs/sprint5/SCREENS_SPRINT5.md`, phase V0) and 87 to 99 in sprint 6 (`docs/sprint6/SCREENS_SPRINT6.md`, merged here in phase W0; 96 to 99 are references and storyboards, not app screens). The map of files is `docs/wireframes/README.md`. Some artboards are thin wrappers that import another file with a flag; read the imported file for the markup. This document makes the package self-contained: each screen's purpose, layout, states, data and navigation. If the wireframe and this file disagree on **layout**, the wireframe wins; on **behaviour**, `PRODUCT_SPEC.md` wins.

Wireframe sample data (names, numbers, dates) is placeholder. Do not hard-code it.

## Navigation map

```
Drawer (hamburger on top-level screens)
 ├─ Home ───────────────► Unfinished sheet (banner) · Routine in progress (card) · Import modal (first run)
 │                         · Streak banner (floating; removed in sprint 4)
 ├─ Exercises ──────────► Category filter (sheet) · New exercise (sheet) · Exercise detail
 │                         └─ tabs: Log · History · Graph (swipeable) ──► Edit exercise · Edit session
 │                            · Date and time (modal, from Log)
 │                         New / Edit exercise ──► New category (dialog) · Rename category (dialog)
 ├─ Cardio ─────────────► New cardio activity (sheet) · Cardio activity
 │                         └─ tabs: Log · History · Graph (swipeable) ──► Edit cardio activity · Edit session
 │                         New / Edit cardio activity ──► Custom field (sheet)
 ├─ Routines ───────────► Edit routine (new) · Routine (not started) ──► Run · Edit routine
 │                         └─ Run ──► Swap sheet · Log (with previous/next strip) · Finish workout dialog
 │                            · Discard workout dialog
 ├─ Tools (hub)
 │    ├─ History (all) ─► Edit session
 │    ├─ Calendar ──────► History (all) for a day
 │    ├─ Weight (tabs: Log · History · Graph)
 │    ├─ Statistics
 │    └─ Import / Export (modal)
 └─ Settings ───────────► Import / Export (modal) · Categories · Hidden items
                           · Load presets (sprint 4) ──► Preview (dialog) · Replay tutorial ──► First-run flow

Sprint 4:
 First launch of a fresh install ──► Welcome ──► Units ──► Start ──► Home, or Preset packs ──► Home
 Header of the five swipe pages: streak pill ──► Streak sheet (last 12 weeks)
 Empty Exercises, Cardio, Routines ──► Load presets ──► Preview (dialog)

Sprint 5:
 Menu ──► Remove ads row (switch, bottom of the menu)
 Settings ──► SUPPORT: Support the developer ──► dialog ──► full-screen sample ad ──► Thanks dialog
          ──► ABOUT: Privacy policy (browser) · Legal notice (behind a flag, off)
 Log in a routine run: title block (routine subtitle) ──► Routine in progress
 Log: note icon ──► note editor (sheet)
 Every screen but the first-run flow and the full-screen sample ad: the banner slot at the bottom
```

- Top-level screens (Home, Exercises, Cardio, Routines, Tools, Settings; sprint 3, Categories is gone) show a **hamburger** that opens the drawer. The drawer is a left panel (about 304 px) over a dimmed scrim; tapping the scrim closes it. The active item is highlighted.
- Detail and sub screens (exercise detail, cardio activity, Calendar, History, Weight, Statistics, Hidden items, Settings > Categories, Edit screens) show a **back arrow** (or a close X for edit screens).
- *Sprint 3:* every page follows the swipe convention (NAV-10 to NAV-18 in `PRODUCT_SPEC.md`).
- *Sprint 4:* the swipe loop is Home, Exercises, Cardio, Routines, Tools (NAV-19). These five pages share a static header (menu button, title, streak pill), a five-segment page bar under it, and one + button (NAV-21 to NAV-24). Settings and every sub-screen are outside the loop and show no page bar and no pill (NAV-20). Settings is opened from the menu (NAV-26).
- *Sprint 5:* while ads are allowed and a sample ad has loaded, the banner slot (a 24 dp separator row and the ad) sits at the bottom of every screen except the first-run flow and the full-screen sample ad, and is hidden while the keyboard is open. Sheets, dialogs and the menu end above it (ADS-6 to ADS-12). The menu ends with the Remove ads row (RM-1).
- *Sprint 6:* the first-run flow has four steps: Welcome, **Pick your look** (87, 88), Units, Start (RUN-9). Settings gets an Appearance card (Theme, Mode) at the top (THEME-7) and loses the Help card in release builds (FIX-47). The menu order is the navigation items, Remove ads, the line, Settings (RM-6); the banner is hidden while the menu is open (ADS-14). The 24 dp gap above the ad is empty, with a plain line only on the exercise Log and the cardio Log (FIX-41). Every screen follows the selected theme and mode (THEME-9).
- Sheets are bottom sheets with a drag handle and rounded top corners; dialogs are centred cards over a scrim.

## Inventory

| # | Wireframe title | Route / kind | Purpose |
|---|---|---|---|
| 1 | Home | `/` | Last workout summary, draft banner |
| 2 | Menu (open) | drawer | Navigation |
| 3 | Exercises | `/exercises` | List, search, category filter |
| 4 | New exercise | bottom sheet | Create an exercise |
| 6 | Tools | `/tools` | Hub for History, Calendar, Weight, Statistics (sprint 3), Import/Export |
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
| 28 | Hidden items | `/settings/hidden` | Restore hidden exercises (sprint 3: exercises only, cardio activities marked "Cardio") |
| 15 to 23 | Empty variants | states of the above | See "Empty states" (17 removed in sprint 3) |
| 29 | Cardio activity | `/cardio/:id` (also `/exercises/:id` for a cardio id) | Log, History, Graph for a cardio activity *(sprint 3, redesigned)* |
| 30 | Edit cardio activity | `/cardio/:id/edit` | Name, fields to log, hide *(sprint 3)* |
| 31 | Routines | drawer page | List of routines *(sprint 2)* |
| 32 | Routines (empty) | state of 31 | First run *(sprint 2)* |
| 33 | Edit routine | edit screen | Name, ordered exercises, delete *(sprint 2)* |
| 34 | Routine in progress | run screen | Progress, skip, swap, add, finish *(sprint 2)* |
| 35 | Swap exercise | bottom sheet | Choose a substitute *(sprint 2)* |
| 36 | Home (routine in progress) | state of 1 | Home with the run card *(sprint 2)* |
| 37 | Routine (not started) | detail screen | Exercises, last completed, play *(sprint 2)* |
| 38 | Log sets (from a routine) | state of 7 | Log with the previous/next strip *(sprint 2)* |
| 39 | Statistics | Tools > Statistics | Totals and trends *(sprint 3)* |
| 40 | Home (streak banner; sprint 4: streak details sheet) | state of 1 | Sprint 3: the floating streak banner. Sprint 4: Home with the streak details sheet (12-week dots) *(replaces the banner board)* |
| 41 | Date and time (modal) | dialog | Behind the date/time button *(sprint 3)* |
| 42 | Log sets (date changed) | state of 7 | Log screen after the time was changed *(sprint 3)* |
| 43 | Routine in progress (nothing done) | state of 34 | Run screen with Discard workout *(sprint 3)* |
| 44 | Custom field (cardio) | bottom sheet | Add or edit a custom cardio field *(sprint 3)* |
| 45 | Cardio (list) | drawer page | The Cardio main page *(sprint 3)* |
| 46 | Cardio (empty) | state of 45 | First-run state *(sprint 3)* |
| 47 | New cardio activity | bottom sheet | Create a cardio activity *(sprint 3)* |
| 48 | Exercises (category filter on) | state of 3 | Exercises filtered to a category *(sprint 3)* |
| 49 | Category filter sheet | bottom sheet | The filter's bottom sheet *(sprint 3)* |
| 50 | New category (dialog) | dialog | Create a category *(sprint 3)* |
| 51 | Rename category (dialog) | dialog | Rename a category *(sprint 3)* |
| 52 | Settings: Categories | Settings > Categories | Show or hide each category *(sprint 3)* |
| 53 | Home (no routine) | state of 1 | Home when the last workout was not a routine *(sprint 3)* |
| 54 | Swiping (static header, page bar and +) | state of the main pages | Mid-swipe from Exercises to Cardio *(sprint 4)* |
| 55 | Add to routine: Cardio chip | picker sheet | Routine picker with the Cardio chip selected *(sprint 4)* |
| 56 | Add to routine: All, grouped | picker sheet | Routine picker with EXERCISES and CARDIO groups *(sprint 4)* |
| 57 | Log sets (editing a set) | state of 7 | Edit a set before finishing *(sprint 4)* |
| 58 | New exercise (from the Abs filter) | state of 4 | Category preselected from the filter *(sprint 4)* |
| 59 | First run 1: Welcome | first-run flow | Welcome *(sprint 4)* |
| 60 | First run 2: Units | first-run flow | Weight, distance, week start *(sprint 4)* |
| 61 | First run 3: Start | first-run flow | Load presets or start empty *(sprint 4)* |
| 62 | Preset packs (first run) | first-run flow | Pick packs and add them *(sprint 4)* |
| 63 | Load presets | from Settings or an empty page | Pick packs, Review *(sprint 4)* |
| 64 | Load presets: preview | dialog over 63 | Counts before loading *(sprint 4)* |
| 65 | Hint H1 (Log) | state of 7 | After the first set *(sprint 4)* |
| 66 | Hint H4 (Home) | state of 1 | Swipe between pages *(sprint 4)* |
| 67 | Hint H5 (Home) | state of 1 | First streak week *(sprint 4)* |
| 68 | Hint H2 (Log) | state of 7 | Change the date of a workout *(sprint 4)* |
| 69 | Hint H3 (Home) | state of 1 | Unfinished exercises expire *(sprint 4)* |
| 70 | Hint H6, first (Home) | state of 1 | Back up your data *(sprint 4)* |
| 71 | Hint H6, repeat (Home) | state of 1 | Your last backup is N weeks old *(sprint 4)* |
| 72 | Date and time (resumed exercise) | state of 41 | "Reset to start" *(sprint 4)* |
| 73 | Preset contents: exercises | data reference | Not an app screen *(sprint 4)* |
| 74 | Preset contents: cardio and routines | data reference | Not an app screen *(sprint 4)* |
| 75 | Log sets with the banner | state of 7 | Finish panel with no bottom padding, separator row, sample ad, note icon *(sprint 5)* |
| 76 | Log sets in a routine run with the banner | state of 38 | Routine subtitle in the header, note icon *(sprint 5)* |
| 77 | Banner placement | reference | Not an app screen *(sprint 5)* |
| 78 | Ad decisions | reference | Not an app screen *(sprint 5)* |
| 79 | Home with the banner | state of 1 | Banner slot *(sprint 5)* |
| 80 | Exercises with the banner | state of 3 | The + above the separator row *(sprint 5)* |
| 81 | Settings with the SUPPORT card and the banner | state of 13 | Support the developer *(sprint 5; the purchase rows are sprint 6)* |
| 82 | Remove ads sheet | sheet over 13 | **Sprint 6, do not build** |
| 83 | Streak sheet, perfect 12 of 12 | state of 40 | Option B: double ring, sparkles, star *(sprint 5)* |
| 84 | Settings, ABOUT card | state of 13 | Privacy policy and version *(sprint 5)* |
| 85 | Menu with Remove ads, ads on | state of 2 | Switch off, ends above the banner *(sprint 5)* |
| 86 | Menu with ads removed | state of 2 | "Ads are off", switch on, full height *(sprint 5)* |

Routes for 31 to 38 were chosen in phase S8 (`DECISIONS.md`, S8 "Navigation"). Routes for the sprint 3 screens are chosen when they are built and recorded in `DECISIONS.md`; the same applies to sprint 4.

**Removed in sprint 3 (superseded, do not build; numbers are not reused):**

| # | Screen | Why |
|---|---|---|
| 5 | Categories (list) | replaced by the filter sheet (49), rename in New/Edit exercise, hide in Settings (52) |
| 17 | Categories (empty) | same |
| 27 | Edit category (sheet) | replaced by the Rename category dialog (51) |

## Screen details

### 1. Home
- App bar: hamburger, title "Home", share button.
- Optional **draft banner** (dashed accent outline card): pencil icon, "Unfinished: {exercise}", "{n} sets · expires in {x}", chevron.
- Eyebrow "YOU LAST WORKED OUT", large relative day ("Today"), small full date.
- Four stat tiles in a row: exercises, sets, reps, lb/kg lifted (mono numbers in accent colour).
- "DETAILS": one card per entry (name, time at right, sets stacked with numbered badges and `N reps x W unit`).
- *(Sprint 2: no FAB; the floating "+" button is removed, N1, HOME-6. Optional **"Routine in progress"** card above the draft banner, see 36.)*
- Content scrolls; the wireframe shows it clipped at the bottom, which implies scrolling.
- *Sprint 3 (1 and 53):*
  - App bar: hamburger and title only (**no share button**, N14).
  - **Routine line** (when the last workout belongs to a finished routine): left-aligned, 14 px; a 12 px accent play glyph, "Routine" in `muted`, the name in bold; 18 dp above and 10 dp below. **No "DETAILS" label in this case.**
  - **No routine** (screen 53): the "DETAILS" label (12 / 700, uppercase, letter-spacing 0.08em, `muted`) on the left, as before.
  - **Streak banner** (screen 40) is not part of the scrolling content.
- *Sprint 4 (1, 40, 66, 67, 69 to 71):* new header: title, "N week streak" pill at the right (hidden at 0) and the page bar (NAV-21 to NAV-23, STREAK-10). The streak banner is removed (STREAK-16). The streak details sheet (40) and the hint states are behind the `sheet` and `hint` props of `Main.dc.html`.

### 3. Exercises
- Search field, category chips (All selected by default, pill-shaped, horizontally scrollable), list of cards: name, `Category · relative time`, right-aligned top set with caption "top set". FAB "+" opens the New exercise sheet.
- *Sprint 2:* a cardio row (Stairmaster): right column shows the last session's total duration with the caption **"last session"**; strength rows keep "top set". *(Sprint 3: cardio is not listed here; it has its own list, 45.)*
- *Sprint 3 (3, 48, 49):* the chip row is replaced by one **filter pill** under the search field: 44 high, radius 22, `lineStrong` border, "Category: All" and a chevron; when a category is chosen, accent fill with dark text, bold "{name}" and a chevron. It opens the category filter sheet (49).
- *Sprint 4:* header with the pill and the page bar; the + is the shared one (NAV-24).

### 4. New exercise (sheet)
- Name input, **Type** segmented control (Reps & weight | Reps only) with a hint that more types may come later, **Category** chips (single select, includes a dashed "+ New"), Cancel and Save buttons.
- *Sprint 2:* for strength types a **Weight unit** control with three options: "Settings (lb)" (the label shows the current Settings unit; lb in the sample profile), "kg", "lb".
- *Sprint 3 (4, 26, 50, 51):* two types only (Reps & weight, Reps only; the sprint 2 Cardio type and its Fields to log group are gone, cardio has its own sheet, 47). "Category (optional)" label with a **Rename** text button (accent, 13 / 700, 44 dp high) at the right. Chips: None, the categories, dashed "+ New".
  - **Rename mode:** the button reads "Done"; each category chip becomes dashed with an accent pencil; "None" stays plain; "+ New" is hidden; hint "Tap a category to rename it." Tapping a chip opens the dialog (51).
  - **New category dialog (50):** "New category", a Name field, Cancel and Save. **Rename category dialog (51):** "Rename category", the line "5 exercises use this category. They keep it under the new name.", a Name field, Cancel and Save.
- *Sprint 4 (4, 58):* the category from the Exercises filter is preselected (prop `category`, FIX-25). The "+ New" chip is 44 dp (CLN-2).

### 6. Tools
- 2 x 2 tiles with an accent icon square, title and subtitle: History (All exercises), Calendar (Workout days), Weight (Body stats), Import / Export (Back up your data).
- *Sprint 3:* fifth tile **Statistics** ("Totals and trends"), after Weight and before Import / Export.
- *Sprint 4:* tile order Calendar, Weight, Statistics, History, Import / Export (FIX-32). Header with the pill and the page bar. The Import / Export tile reads "Last exported 3 weeks ago", or "Never exported" (BKP-6).

### 7. Log sets (exercise detail, Log tab)
- Header: back arrow, exercise name, pencil button (Edit exercise). Pill tab bar: Log | History | Graph.
- Date chip and time chip. Two stepper cards side by side: **Reps** and **Weight (unit)**; each shows a large mono number with minus and plus buttons (the number is tappable for typed input). `repsOnly`: only the Reps card, full width.
- "Add set" (primary). "THIS SESSION" with the set count, set rows with X, notes field.
- Bottom bar (rounded top): rest timer row (reset, minus, `01:45`, plus, play) and "Finish exercise" (outlined accent; disabled until a set exists).
- Empty variant (18): steppers show `0`, a dashed "No sets yet" box, Finish disabled.
- *Sprint 3 (7, 41, 42):* **no date/time chips**; content starts with the Reps and Weight cards.
  - **Weight card header:** "Weight" at the left, a `kg | lb` switch at the right (selected unit = accent-filled 12 px pill; each half a 44 dp target).
  - **Add row:** "Add set" (accent, flexible width, 54 high) and the 54 x 54 outlined **date/time button** with an accent dot when changed. Header `THIS SESSION · dd/MM HH:mm` when changed (42).
  - **Modal (41):** centred dialog "Date and time", the note, a date field and a time field (56 high, mono), "Reset to now" (accent text, only when changed), Cancel and Done.
- *Sprint 4 (7, 57, 65, 68, 72):* a pencil per set beside the X and the edit-set state (FIX-33), weight rounded to one decimal when converted (39.9 kg, FIX-28), the hint card H1 and callout H2. The Date and time dialog reads "Reset to start" when the exercise already has sets (72, DT-2).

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
- *Sprint 3:* the selected-day card shows the **routine text line** under the date for each routine finished that day (CAL-4'). *Replaced in sprint 9 by the date heading and one card per routine run (CAL-6 to CAL-10, screens 175, 177 to 179).*

### 11. History (all)
- Back arrow, "History", Start and End date fields, then entry cards: **exercise name** (bold) with edit pencil, date and time on the next line, sets stacked.
- Empty variant (21): "No history yet", "Log an exercise". If entries exist but none in range, show "Nothing in this date range" instead.

### 12. Weight
- Back arrow, "Weight", pill tabs Log | History | Graph.
- **Log:** date and time chips; Weight and Body fat stepper cards; "ADD MEASUREMENT" dashed chips (Muscle mass, Water, Waist, Chest, Custom); notes; "Save entry" at the bottom. *Sprint 9 (Z6, boards 187 to 189 and 192):* a card for Weight and for each measurement of the entry, two to a row, with × and "Last 42.1"; the rest are chips.
- **History:** cards per entry with rows (label, mono value, small delta).
- **Graph:** metric chips (Weight, Body fat), chart card (same lollipop style), stat tiles Latest and "Since {first date}". *Sprint 9 (Z7, boards 190 and 191):* a line on a time axis with the ranges 1M, 3M, 6M, 1Y and All at the top of the card, a legend, a tapped point, and the change over the range (BODY-15 to BODY-23).
- Empty variant (23): History and Graph show "No entries yet" / "No data" with "Add your first entry".

### 13. Settings
- Cards with a small uppercase section label: **APPEARANCE** (Theme segmented Dark | Light | System), **UNITS** (Weight segmented), **TRAINING** (Rest timer stepper `01:45`, Unfinished sets stepper `3 days`, Week starts on Mon | Sun), **DATA** (Import / Export row, Hidden items row).
- In the wireframe, choosing Light re-colours the Settings screen as a preview. In the app the theme applies globally.
- *Sprint 2:* the **Units** card now has Weight and **Distance and speed** (km and km/h / mi and mph). **Training** gains the switch **"Start timer after each set"**. The theme control still previews light mode on this screen.
- *Sprint 3:* new **Categories** row at the top of the DATA card (above Hidden items), opening screen 52. **Distance and speed** is visible again (it was hidden in sprint 2, D45).
- *Sprint 4:* a "Load presets" row under DATA (order Import / Export, Categories, Hidden items, Load presets; CLN-4 open). A new **HELP** card with "Replay tutorial" and the note "Shows the setup and hints again. Kept for testing." (RUN-8). The Distance and speed hint reads "Used by cardio activities." (CLN-3). Week starts on stays Mon | Sun as drawn (Saturday cut, D84).

### 52. Settings: Categories (sprint 3)
- Back arrow, "Categories". Intro text (hidden categories disappear from the filter and the pickers; exercises keep working and keep their history; create and rename when adding or editing an exercise). A card with one row per category: name, "{n} exercises" (plus " · hidden" when off), and a switch (52 x 30 track; on = accent).

### 14. Unfinished exercise (sheet)
- Over a dimmed Home. "UNFINISHED EXERCISE", exercise name, "Started {date} · {time}", sets stacked, an explanatory note about expiry, then **Resume** (primary), **Save as finished** and **Discard** (red-tinted outline).

### 24. Import / Export (modal)
- Centred dialog with a close X. Idle: EXPORT section (description, "Export backup" primary), divider, IMPORT section (description, "Choose file..."). Preview step: heading "Import backup", counts table (Exercises, Categories, Logged exercises, Sets, Body measurements), a note that existing items are skipped, buttons Back and Import.
- *Sprint 4:* a "Last exported" row under the Export text: "21 Sep 2026 · 3 weeks ago", or "Never" (BKP-7).

### 25. Edit session
- Close X, "Edit session", exercise name, date and time chips, column labels REPS and WEIGHT (unit), rows with a badge, two input fields and an X, dashed "+ Add set", bottom bar with "Save changes" and a red-tinted "Delete session". Delete opens a confirmation dialog (Cancel / Delete).

### 26. Edit exercise
- Close X, name input (with note "Renaming also updates it everywhere in your history."), **Type** shown read-only with a lock icon and note, category chips, "Save changes" and "Hide exercise". Hide opens a confirmation dialog (Cancel / Hide).
- *Sprint 2:* strength exercises get a **Weight unit** control (the sample shows "Settings (lb)" selected) and a **Rest time** block (the sample shows a custom 02:00) (minus/plus, "Use default rest time" button visible when a custom value is set). Type stays locked. Cardio activities use screen 30.
- *Sprint 3:* the same category chips with **Rename** and "+ New" as New exercise (see 4). For cardio activities the file shows the cardio variant (see 30).
- *Sprint 4 (26, 30):* the Type row shows only for strength exercises (CLN-1). Chips are 44 dp (CLN-2).

### 28. Hidden items
- Back arrow, intro text, **EXERCISES** and **CATEGORIES** lists. Each card: name, meta line, **Restore** pill button (becomes a muted "Restored" state after tapping).
- *Sprint 3:* **exercises only** (categories are hidden and shown in Settings > Categories, 52); the intro text says so. Hidden cardio activities are listed with the exercises, marked "Cardio" (CARDIO-13).

### 2. Menu (sprint 2)
- Item order: Home, Exercises, **Routines**, Categories, Tools; Settings at the bottom. Routines is active; the "LATER" section and "Soon" tag are gone.
- *Sprint 3:* items Home, Exercises, **Cardio**, Routines, Tools; Settings at the bottom. **Categories is gone.**

*Sprint 2:* Not changed visually but changed in behaviour: the Log, History and Graph tabs (swipe and keep-alive, NAV-1 to NAV-3), the stepper pre-fill (LOG-3'), the rest timer bar (TIMER-1' to TIMER-12), and every screen near the bottom edge (LAYOUT-1, LAYOUT-2).

## Sprint 2 screens (29 to 38)

> The sprint 2 cardio draft (29, 30, the Cardio type in 4, the cardio row in 3) was deferred (D45) and is **superseded by the sprint 3 cardio area** (29 and 30 redesigned, 44 to 47; see "Sprint 3 screens" below).

### 31. Routines
- App bar with hamburger and "Routines". Tapping a card opens the Routine screen (37), or the run screen (34) for the active routine. A card per routine: name (17 bold), meta line (`4 exercises`, or accent-coloured `In progress · 2 of 5 done` for the active run), a muted preview of exercise names, and a 52 x 52 rounded accent **play** button (Start, or Resume for the active run). The active routine's card has an accent outline. FAB "+" bottom right (28 above the safe area).
- *Sprint 4:* header with the pill and the page bar; the + is the shared one (NAV-24).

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
- **Finish workout** dialog when the run differs from the routine: "Finish workout?" with text such as "This workout differs from Push day: 1 skipped, 1 swapped. Update Push day to match, or keep it as it was?", buttons **Finish and update routine** (primary), **Finish, keep routine as it was** (outlined), **Keep training** (text). *(Sprint 3, ROUT-9': **Finish, keep routine as it was** (primary) on top, then **Finish and update routine** (outlined), then **Keep training** (text).)*
- *Sprint 3:* the bottom button can be **Discard workout** (see 43).

### 35. Swap exercise
- Over a dimmed run screen, a 700 dp tall sheet: handle, "Swap {exercise}", note "For this workout only. The routine stays as it is until you finish.", a search field, section **SAME CATEGORY · {CATEGORY}** and **OTHER EXERCISES** with radio rows (name, meta such as `Triceps · last 3 weeks ago`), buttons Cancel and **Swap**.

### 36. Home with routine in progress
- A card above the draft banner: 1.5 px accent border, 36 px accent square with a play glyph, "Routine in progress", "Push day · 2 of 5 done", chevron. Opens screen 34.

## Sprint 3 screens (39 to 53, and 29 and 30 redesigned)

Details of 1/53 (Home), 3/48/49 (filter pill), 4/26/50/51 (category chips), 7/41/42 (Log), 52 (Settings: Categories) are under those screens above.

### 40. Streak banner
- A floating card: `raised` fill, 1 px `lineStrong` border, radius 18, a soft shadow (about `0 10px 28px` at 55% black), 20 dp from the left and right and **28 dp above the bottom edge**; a 40 x 40 accent rounded square with a flame glyph; title "4-week streak" (15 / 700); text "You've trained at least once a week for 4 weeks." (12, muted). **No close button.** The whole card is the dismiss target. It disappears after **5 seconds** (the artboard stays visible; the timing is in the spec).
- *Sprint 4:* **removed** (STREAK-16). Screen 40 (`HomeStreak.dc.html`) is now Home with the **streak details sheet**: a compact bottom sheet with the current and best streak and the last 12 weeks as dots (STREAK-11 to STREAK-13).

### 49. Category filter sheet
- Handle, title "Category" (22 / 700), a list of rows (54 high, hairline dividers): a 24 px radio (selected = accent ring and dot), the name, the exercise count in mono at the right. First row "All exercises (29)". Then the categories alphabetically. Tapping a row applies and closes. No edit icons, no create row.

### 45 to 47. Cardio list and new activity
- **List (45):** menu button and "Cardio"; cards (72 high): name, meta ("Yesterday", "9 days ago", "No sessions yet") and at the right the last session's duration in mono with the caption "last session". FAB "+" bottom right.
- **Empty state (46):** "No cardio yet" with the text "Add the machines or activities you do, such as a treadmill or a rowing machine, and choose what to log for each." and the button "Add cardio activity".
- **New cardio activity sheet (47):** title, Name field (placeholder "e.g. Treadmill"), **Fields to log**: Duration (locked chip with a check), the six preset toggle chips, a dashed "+ Custom field" chip, the hint "Duration is always logged. Pick what this machine or activity shows, or add your own field.", Cancel and Save. No category.
- *Sprint 4 (45, 46, 47):* the Cardio list has the header with the pill and the page bar; the empty state (46) has the page bar, no pill and a "Load presets" button; New cardio activity's chips are 44 dp (CLN-2).

### 29 and 30. Cardio activity page and edit
- **29 (redesigned):** one set of values per session; Duration card, one stepper card per field (the sample: Level, Calories and the custom field Floors); bottom bar with Finish exercise and the date/time button. History: stacked label/value rows. Graph: chips Duration plus each field. Back arrow returns to the Cardio list. Rules: CARDIO-5 to CARDIO-9.
- **30 Edit cardio activity** (`ExerciseEditCardio.dc.html`, imports `ExerciseEdit.dc.html` with `kind="cardio"`): title "Edit cardio activity"; **Fields to log** group with the custom field chip (Floors, pencil) and the dashed "+ Custom field"; no category, unit or rest rows; the button reads "Hide activity" (CARDIO-10).
- *Sprint 4:* the Log button on 29 reads "Finish session" (CLN-3); 30 has no Type row (CLN-1).

### 39. Statistics
- Back arrow and "Statistics". Range chips, period row (earlier button, label, later button), streak card (flame square, `4 weeks`, "Current streak · at least 1 workout a week", "Best 9 weeks"), 2 x 2 totals tiles, the workouts chart card, the Most trained card with an Exercises | Categories switch and five ranked rows. The page scrolls.
- *Sprint 4:* the streak card is removed (STREAK-16). The y labels sit on their grid lines (STAT-10, not drawn yet).

### 43. Routine in progress, nothing done
- Same layout as 34 with every exercise To do and the first marked NEXT UP. Bottom bar: danger-outlined **Discard workout** with the note; confirmation dialog "Discard this workout?" with Cancel / Discard.

### 44. Custom field sheet
- Name, Unit (optional; note that custom units are not converted), a four-way step switch (0.1, 1, 5, 10), Save and Cancel, a divider, **Hide field** with its explanation.

## Sprint 4 screens (54 to 74) and changed screens

Merged from `docs/sprint4/SCREENS_SPRINT4.md` (phase U0). Each board is a `.dc.html` file in `docs/wireframes/`; read the file for exact values. Several boards are thin wrappers that import another file with a flag (the table says which). The six `AdBanner*` boards are **sprint 5** explorations with the old header: do **not** build them.

### New screens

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

### Changed screens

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

## Sprint 5 screens (75 to 86) and changed screens

Merged from `docs/sprint5/SCREENS_SPRINT5.md` (phase V0). Each board is a `.dc.html` file in `docs/wireframes/`; read the file for exact values. Several boards are thin wrappers that import another file with a flag: the table says which.

**Both looks.** The existing boards are the no-ads look and the base. The with-ads boards (75, 76, 79, 80, 81, 85) add the mock banner slot. Every other screen follows the same slot rule without its own board (LOOK-1, LOOK-3). The menu switch (85, 86) flips between the looks.

**Sprint 6 designs.** Board 82 (the Remove ads sheet) and the purchase rows of the Settings SUPPORT card are sprint 6 and go-live designs. Do not build them in sprint 5.

### New screens

| # | File | Screen | Rules |
|---|---|---|---|
| 75 | `LogBanner` | Log with the banner: Finish panel with no bottom padding, separator row (SAMPLE AD), ad, notes icon | ADS-6, ADS-8, LOG-1 |
| 76 | `LogBannerRoutine` | Log in a routine run with the banner: routine subtitle in the header, notes icon | LOG-1, LOG-2, ADS-6 |
| 77 | `BannerPlacement` | Reference, not an app screen: where the banner shows, where it never does, and the slot rules | ADS-6, ADS-12 |
| 78 | `AdsDecisions` | Reference, not an app screen: the ad decisions in one place | ADS-1 to ADS-13, RM-1 to RM-5, SUP-1 to SUP-6 |
| 79 | `HomeAds` | Home with the banner slot. Wrapper: imports `Main` with `ads` | ADS-6 |
| 80 | `ExercisesAds` | Exercises with the banner; the + sits above the separator row. Wrapper: imports `Exercises` with `ads` | ADS-6, ADS-9 |
| 81 | `SettingsAds` | Settings with the SUPPORT card (Support the developer) and the banner. Wrapper: imports `Settings` with `ads` | SUP-1 |
| 82 | `RemoveAdsSheet` | **Sprint 6.** The Remove ads purchase sheet over Settings. Wrapper: imports `Settings` with `ads="purchase"` and `sheet="remove"` | sprint 6 |
| 83 | `HomeStreakPerfect` | Streak sheet, perfect 12 of 12, option B. Wrapper: imports `Main` with `sheet` and `perfect="b"` | FIX-39 |
| 84 | `SettingsAbout` | Settings, ABOUT card: Privacy policy and version. Wrapper: imports `Settings` with `focus="about"` | PRIV-1 |
| 85 | `MenuAdsOn` | The menu with the Remove ads row at the bottom, switch off, ending above the banner. Wrapper: imports `Drawer` with `ads="on"` | RM-1, ADS-10 |
| 86 | `MenuAdsOff` | The menu with ads removed: "Ads are off", switch on, full height. Wrapper: imports `Drawer` with `ads="off"` | RM-2 |

Screens 77 and 78 are data references. Do not build them as app screens.

### Changed screens

| # | File | What changed |
|---|---|---|
| 3 | `Exercises` | Search and the category pill share one row. The pill shows a filter icon, the category name ("All" by default) and a chevron. The `ads` prop shows the banner slot and moves the + up. |
| 7, 38 | `ExerciseLog` | The notes field is a note icon on the THIS SESSION row. In a routine run the previous/next strip is gone from the panel and the header has the routine subtitle. |
| 13 | `Settings` | Back arrow (not the menu button). New ABOUT card after Help. In the with-ads look, a SUPPORT card at the top. The `ads`, `focus` and `sheet` props drive the board variants. |
| 40 | `HomeStreak` | The streak sheet: a 52 dp flame block with a bigger, centred flame. The perfect state is board 83. |
| 45 | `Cardio` | A search line under the page bar, like Exercises. |
| 54 | `PagerSwipe` | One lit segment, the page most on screen. The mid-swipe frame is now Cardio at 64 percent. Cardio and Exercises show their new search lines. |
| 59 | `FirstRunWelcome` | Name "Workout Tracker". Fact: "Your workouts stay on this phone. No account, no cloud." |
| 60 | `FirstRunUnits` | Week start offers Monday and Sunday only (Saturday was cut in sprint 4). |
| 62, 63 | `PresetPacksFirstRun`, `PresetPacksSettings` | Bodyweight row: "7 exercises" ("7 new" from Settings), "Reps only: push-up, pull-up, dip, sit-up and more." |
| 70, 71 | `Main` (hint states) | The backup reminder body reads "Your workouts stay private on this phone...". |
| 73 | `PresetContentsExercises` | Bodyweight is 7 exercises, Reps only. Plank is gone. |
| 2 | `Drawer` | The header reads "Workout Tracker". With the `ads` prop it gets the Remove ads row and ends above the banner slot (boards 85, 86). |

Header changes apply to the five swipe pages and their empty states only. Every other screen keeps its header.

### Known differences between the boards and the app

- Board 39 (Statistics) still draws the y-axis labels in their old position. The app puts them on the grid lines (STAT-10).
- The title fades out and then in during a swipe, rather than cross-fading (sprint 4 decision).
- Dates use the phone's format, so "21 Sept 2026" can read differently from the board.
- "Last exported 3 weeks ago" can wrap to two lines on the Tools tile.
- *(V0)* `Main` has a `hint="noads"` state, a Home card "Try the app without ads" that points to the menu **or Settings**. It is the dropped Home card (RM-4): not built (Q49).
- *(V0)* The separator line is `#2A2F36` on the Home and Exercises boards and `#3A4048` inside the Log panel (board 75); ADS-6 says "the border colour" (Q50).

## Sprint 6 screens (87 to 99) and changed screens

Merged from `docs/sprint6/SCREENS_SPRINT6.md` (phase W0). Each board is a `.dc.html` file in `docs/wireframes/`; read the file for exact values (colours, sizes, radii, copy). Several boards are thin wrappers that import another file with a flag, and the table says which. The boards for Home in the six palettes are copies of `Main` with the colours replaced, so only the colour values are meant to be read from them, and `PALETTES.md` (`DESIGN_TOKENS.md`) wins over any value in a board.

**Both looks.** The existing boards are the no-ads look and the base. Boards 75, 76, 79, 80, 81 and 85 show the with-ads look. Every screen works with and without ads in every palette (THEME-11).

**Sprint 7 designs.** Board 82 (the Remove ads purchase sheet) and the purchase rows of the Settings SUPPORT card belong to sprint 7. Do not build them.

### New screens

| # | File | Screen | Rules |
|---|---|---|---|
| 87 | `FirstRunLookCobalt` | First run, step 2 of 4: Pick your look. Cobalt is selected (the default), Mode is System | RUN-9, RUN-10 |
| 88 | `FirstRunLookBlush` | The same step after tapping Blush: the whole screen recolours at once (dark mode) | RUN-11 |
| 89 | `HomeColorPinkBeige` | Home in Blush, light mode. A copy of `Main` with the Blush light palette | THEME-1, THEME-4 |
| 90 | `HomeColorPinkGreige` | Home in Blush, dark mode | THEME-1, THEME-4 |
| 91 | `HomeColorStoneGreen` | Home in Forest, light mode | THEME-1, THEME-4 |
| 92 | `HomeColorForestDark` | Home in Forest, dark mode | THEME-1, THEME-4 |
| 93 | `HomeColorFogCobalt` | Home in Cobalt, light mode | THEME-1, THEME-4 |
| 94 | `HomeColorCobaltDark` | Home in Cobalt, dark mode (the default theme) | THEME-1, THEME-4 |
| 95 | `AppIconsByTheme` | The app icon per theme: the dark-mode primary tile with the dark glyph. The glyph is a placeholder | ICON-1, ICON-2 |
| 96 | `MotionRules` | Reference, not an app screen: durations, easing and the reduced-motion rule | ANIM-10 |
| 97 | `AnimFinishExercise` | Storyboard, not an app screen: the finish exercise streak, four frames | ANIM-1 |
| 98 | `AnimFinishRoutine` | Storyboard, not an app screen: the bigger routine finish, five frames | ANIM-2 |
| 99 | `AnimPerfectStreak` | Storyboard, not an app screen: the perfect streak twinkle and drift, three frames | ANIM-3, ANIM-4 |

Screens 96 to 99 are references and storyboards (some are wider than a phone). Do not build them as app screens.

### Changed screens

| # | File | What changed |
|---|---|---|
| 2 | `Drawer` | Order: navigation items, Remove ads, the line, Settings at the bottom. The banner is hidden while it is open and it uses the full height (boards 85, 86). |
| 75, 76 | `LogBanner`, `LogBannerRoutine` | The 24 dp gap above the ad holds a plain line with no text. The corner badge reads "Sample ad". |
| 77 | `BannerPlacement` | Reference: the gap rule, and that the banner is hidden while the menu is open. |
| 78 | `AdsDecisions` | Reference: the Remove ads row position. |
| 79, 80, 81 | `HomeAds`, `ExercisesAds`, `SettingsAds` | No line and no text above the ad, just the empty 24 dp gap. The corner badge reads "Sample ad". |
| 13 | `Settings` | No Help card (Replay tutorial is debug only). The new Appearance card (Theme and Mode) is not drawn. |
| 54 | `PagerSwipe` | Unchanged since sprint 5. |

*(W0: the changed files in the package are `Drawer`, `LogBanner`, `LogBannerRoutine`, `BannerPlacement`, `AdsDecisions`, `Main` (boards 79 and 85's separator), `Exercises` (board 80), `Settings` and `canvas.json`.)*

### Not wireframed (build minimally, in the style of the neighbouring screens, and log it)

- **Settings, Appearance card (THEME-7):** Theme (the three cards as in screen 87) and Mode (the Light, Dark, System switch), reusing the first-run components, at the top of Settings.
- **The icon-change notice** (ICON-6) and what the app shows while the icon switches.
- **The step progress bars** in Welcome, Units and Start, which now have four segments.
- **The perfect streak sheet in all six palettes**, and the finish animations in all six palettes.
- **Every screen not drawn in the six palettes** (THEME-9): Log, Statistics and charts, dialogs and sheets, the first-run steps. They follow the tokens.
- **The cross-fade** when the theme changes (ANIM-5), and the other animations in ANIM-6 to ANIM-9 (only the finish and the streak have storyboards).
- **The sheet and dialog states** for the new Mode and Theme choices, and the System mode following the phone.
- **The ad strip in the six palettes** (the creative is not themed, but the gap and the line are).

### Known differences between the boards and the app

- Home in Blush light (board 89) used a muted text colour with 4.1 to 1 contrast in its first version. It was corrected to the value in `PALETTES.md`, and the board was updated.
- The streak sheet and several other screens are only drawn in the Cobalt dark palette. The other palettes are by tokens.
- Board 39 (Statistics) still draws the y-axis labels in the old position. The app puts them on the grid lines.
- Dates use the phone's format, so "21 Sept 2026" can read differently from the board.

## Sprint 7 screens (100 to 113) and changed screens

Merged from `docs/sprint7/SCREENS_SPRINT7.md` (phase X0). Each board is a `.dc.html` file in `docs/wireframes/`; read the file for exact values (sizes, radii, copy). Colours come from `PALETTES.md` (`DESIGN_TOKENS.md`), which wins over any board. The new boards for records and reminders are drawn in the Cobalt dark palette, and the boards that were copied from older screens (102, 103) are in the older palette: only layout and copy are meant to be read from them. The record and reminder boards are named `Idea*`, but 104 to 112 are app screens to build.

**Both looks.** Every screen works with and without ads, in all eight palettes (LOOK-6). The sheets of this sprint sit above the banner.

**Sprint 8 designs.** Board 82 (the Remove ads purchase sheet) and the purchase rows of the Settings SUPPORT card belong to sprint 8. Do not build them.

### New screens

| # | File | Screen | Rules |
|---|---|---|---|
| 100 | `FixSettingsAppearance` | Settings, the compact Appearance card (Cobalt, dark, System) | THEME-13 |
| 101 | `FixSettingsAppearanceNeon` | The same with Neon selected in light mode (the fill and mark rule) | THEME-13, THEME-15 |
| 102 | `RoutineRunBanner` | The routine in progress with the banner: a plain line, and the pencil on done exercises | ADS-19, RUN-13 |
| 103 | `WeightBanner` | The weight entry with the banner: Save entry above a plain line | ADS-19 |
| 104 | `IdeaRecordSheet` | The new-record sheet after Finish, no buttons | PR-5, ANIM-11 |
| 105 | `IdeaRecordsHistory` | The exercise History tab with the compact Records strip and the RECORD mark | PR-6 |
| 106 | `IdeaRecordsList` | The Records screen (from Tools). Rows open the details sheet | PR-8 |
| 107 | `IdeaHomeRecords` | Home with RECORD marks on the set rows (a copy of `Main` in Cobalt dark) | PR-7 |
| 108 | `IdeaToolsRecords` | Tools with the sixth tile, Records (a copy of `Tools` in Cobalt dark) | PR-10 |
| 109 | `IdeaRecordDetails` | The record details sheet over the Records screen, no buttons | PR-9 |
| 110 | `IdeaRemindersOn` | Settings, the Reminders card with the Streak saver on | REM-2 |
| 111 | `IdeaRemindersDialog` | The permission question over Settings | REM-7 |
| 112 | `IdeaRemindersDenied` | Settings when notifications are refused: the switch is disabled, the explanation and the button | REM-7 |
| 113 | `IdeaRemindersNotifications` | Reference, not an app screen: the week with the two reminder days, and the two notifications | REM-3, REM-5 |

Screen 113 is a reference. Do not build it as an app screen.

### Changed screens

| # | File | What changed |
|---|---|---|
| 34 | `RoutineRun` | Done exercises show a pencil (44 dp) in place of the chevron. To-do exercises keep Swap and Skip. |
| 87, 88 | `FirstRunLookCobalt`, `FirstRunLookBlush` | Four theme cards now: Cobalt (DEFAULT), Blush, Forest and Neon. |
| 95 | `AppIconsByTheme` | Four icons: the light-mode primaries with a white glyph for Cobalt, Blush and Forest, and Neon with the original lime icon and a dark glyph. The built icons need this fix. |
| 77 | `BannerPlacement` | Reference: no gap and no line, except on the bottom-action screens (listed). |
| 78 | `AdsDecisions` | Reference: ads on by default, tester builds always fill. |
| 79, 80, 81 | `HomeAds`, `ExercisesAds`, `SettingsAds` | The ad sits directly under the content. The + sits 28 dp above the ad. |
| 75, 76 | `LogBanner`, `LogBannerRoutine` | Unchanged: the plain line and the gap, as the Log is a bottom-action screen. |
| 13 | `Settings` | The Appearance card is the compact one (board 100). A REMINDERS card is added (board 110). |

*(X0: the changed files in the package are `AdsDecisions`, `AppIconsByTheme`, `BannerPlacement`, `Exercises` (board 80: no gap, + at 84), `FirstRunLookCobalt`, `FirstRunLookBlush`, `Main` (boards 79 and 85: no gap), `RoutineRun`, `Settings` and `canvas.json`. The package also holds the superseded `Categories`, `CategoriesEmpty` and `CategoryEdit`, which are not copied, as in U0.)*

### Not wireframed (build minimally, in the style of the neighbouring screens, and log it)

- **Home in Neon and the other screens in Neon light:** they follow the tokens.
- **The Records screen empty state** and the **NEW tag** (copy is in PR-8).
- **The History jump:** scrolling to an old session and highlighting the set for a moment (PR-9).
- **The first-run step with four cards** at 360 dp, at font scale 1.3 and with a tall banner.
- **The new-record sheet and the details sheet** in all eight palettes, in light mode, and over the banner.
- **The reminders card** when the switch is on but notifications were later refused in Android.
- **The pencil's reopened state:** the exercise's Log looks like any unfinished draft.
- **The ad strip and the bottom-action screens** at 360 dp and with the 90 dp banner (a debug scenario).
- **Bottom sheets** with 24 dp of bottom padding above the banner.
- **Reduced motion** for the record sheet.

### Known differences between the boards and the app

- Boards 102 and 103 are copies of older screens, so their colours are the older palette.
- Board 107 is a Cobalt dark copy of Home with placeholder pound values. Records are shown in the exercise's own unit.
- Board 39 (Statistics) still draws the y-axis labels in the old position. The app puts them on the grid lines.
- Dates use the phone's format, so "21 Sept 2026" can read differently from the board.

## Sprint 8 screens (114 to 169) and changed screens

Merged from `docs/sprint8/SCREENS_SPRINT8.md` (phase Y0), as written. The boards are in `docs/wireframes/` (copied from `wireframes-sprint8.zip` in Y0, without the superseded `Categories`, `CategoriesEmpty` and `CategoryEdit`, as in sprint 4). `PALETTES.md` is merged into `DESIGN_TOKENS.md`; the warning coral is WARN-3 (the `warning` and `warningTint` roles).

Continues the numbering of `docs/wireframes/README.md` (screens 1 to 113). The wireframe files are in `docs/wireframes/` (copy the contents of `wireframes-sprint8.zip` there). Each board is a `.dc.html` file. Read the file for exact values (sizes, radii, copy). Colours come from the sprint 7 `PALETTES.md`, which wins over any board, except the warning coral, which is defined in WARN-3. All boards of this sprint are drawn in the **Cobalt dark** palette (the sample boards 120 to 127 show the coral in every palette), so read **roles** from them, not hex values.

**Both looks.** Every screen works with and without ads, in all eight palettes. The sheets, dialogs and pop-ups of this sprint sit above the banner. The full-screen stopwatch (screens 139, 140, 141 to 144) has **no banner** (TIME-6).

**Numbers.** Screens 128 to 132 are not used. Boards that were drawn and then replaced were renamed "Archive · ..." on the canvas and are **not** part of this package and must not be built.

**Real ads and the purchase** (board 82 and the purchase rows of the Settings SUPPORT card) belong to a later sprint. Do not build them.

### New screens (114 to 169)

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

### Changed screens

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

### Not wireframed (build minimally, in the style of the neighbouring screens, and log it)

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

### Known differences between the boards and the app

- **Boards 117 and 153** were drawn before the interval decision. They show Distance as a card on the cardio Log. With INT-6, **Distance is a whole-session field** and is asked in the totals sheet (board 158), not on the Log. The warning in board 117 applies only to a cardio activity that has no whole-session fields. Build INT-6, not the old card.
- **Boards 62, 63, 64 and 73** still show the Bodyweight pack of 7. The app shows 9 (PRE-18).
- **Boards 164 to 169 and 155 to 163** show example data (Upper day, Stairmaster, Pull-Up). Use the real names and the user's unit.
- **Boards 114 to 119 and 133 to 150** use sample numbers in kg. Weights are shown in the exercise's own unit.
- **The warning sentence** shows the user's reference value (WARN-4), not the sample "60 kg".
- **Boards 120 to 127** show the coral in every palette. They are samples for the tokens, not screens.
- Dates use the phone's format, so "Thu, 3 Dec 2026" can read differently from the board.
- Board 39 (Statistics) still draws the y-axis labels in the old position. The app puts them on the grid lines.

## Sprint 9 screens (170 to 195) and changed screens

Merged from `docs/sprint9/SCREENS_SPRINT9.md` (phase Z0), as written. The boards are in `docs/wireframes/` (copied from `wireframes-sprint9.zip`, without the superseded `Categories`, `CategoriesEmpty` and `CategoryEdit`).

Continues the numbering of `docs/wireframes/README.md` (screens 1 to 169). The wireframe files are in `docs/wireframes/` (copy the contents of `wireframes-sprint9.zip` there). Read each `.dc.html` file for exact values (sizes, radii, copy). All boards of this sprint are drawn in **Cobalt dark**: read **roles** from them, not hex values.

**Both looks.** Every screen works with and without ads, in all eight palettes (LOOK-8). The stopwatch (181, 182) has no banner.

**Do not build:** board 82 and the purchase rows of Settings (a later sprint). Boards titled "Archive · ..." on the canvas are not part of this package.

### New screens (170 to 195)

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

### Changed screens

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

### Not wireframed (build minimally, in the style of the neighbouring screens, and log it)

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

### Known differences between the boards and the app

- **Example data.** Names, numbers and dates are samples. Weights show in the user's unit, and dates and times in the phone's format.
- **Boards 172 to 174** cut the exercise list at the bottom of the phone. The page scrolls.
- **Boards 175 to 179** draw the dumbbell in the calendar grid as today. Nothing changes there.
- **Board 180** is taller than a phone, to show the whole order.
- **Board 183** shows the sample banner and a rest timer of 00:48 at rest. The rest timer is idle during a hold (TIME-11).
- **Boards 187 and 188:** the page scrolls under Save entry.
- **Board 189** draws a simple keyboard. The app uses the phone's.
- **Boards 194 and 195** are drawn without the banner.

### Wireframe README

In phase Z0, add screens 170 to 195 and the changed-screen notes above to `docs/wireframes/README.md`, in the same format as the file map.

## Empty states (15 to 23)

All use the same pattern: a large rounded square icon (muted), a title, one or two lines of muted text, and a primary button. Home's first-run variant is richer: accent logo square, "No workouts yet", two buttons (Add your first exercise, Import a backup) and a three-step "How it works" card.

| # | Screen | Title | Primary action |
|---|---|---|---|
| 15 | Home | No workouts yet | Add your first exercise |
| 16 | Exercises | No exercises yet | Add exercise |
| 18 | Log (new exercise) | No sets yet (inline) | Add set |
| 19 | Exercise history | No history yet | Log a set |
| 20 | Exercise graph | No data (inline in chart) | none |
| 21 | History (all) | No history yet | Log an exercise |
| 22 | Calendar | No workouts yet (card) | none |
| 23 | Weight | No entries yet / No data | Add your first entry |

Sprint 2 adds 32 (Routines, empty). Sprint 3 adds **46** (Cardio: "No cardio yet", "Add cardio activity") and removes 17 (Categories, empty) with the Categories page. Sprint 4: 15, 16, 32 and 46 show the page bar and no pill (NAV-25); 16, 32 and 46 get a "Load presets" button (PRE-11).

## Not wireframed (implement minimally and consistently)

See `DECISIONS.md` "Not wireframed": date and time pickers, the file picker UI, notification/permission prompts, snackbars/toasts, error states for invalid input, the unsaved-changes prompt on Edit session, Discard confirmation for a draft, editing/deleting a body measurement, and the Routines item (disabled; enabled in sprint 2).

Sprint 2 (build minimally, consistent with neighbours, and log in DECISIONS):

- The **ongoing rest notification** (system UI): title "Rest · {exercise}", live countdown.
- ~~**Edit session for a cardio entry**: wireframe 25's structure with a duration field and one field per tracked metric per interval.~~ *(Superseded by sprint 3, below.)*
- **Routine exercise picker** ("+ Add exercises" in the editor, and "+ Add exercise for today" in a run): list of visible exercises with search and category chips, multi-select in the editor, single-select for a run; excludes exercises already in the routine or run.
- **Start conflict dialog**: starting a routine while another run is active.
- ~~The **Unfinished sheet and Home cards for cardio** (intervals instead of sets).~~ ~~Cardio rows in **Home details, History (all) and the share text** (intervals stacked, CARD-9 format).~~ ~~Inline errors for cardio inputs (duration at least 1 second, ranges).~~ *(Superseded by sprint 3, below.)*
- **Hidden exercises inside a routine** (a "Hidden" tag in the editor).
- The **Reorder** gesture feedback in the routine editor.

Sprint 3 (build minimally, consistent with neighbours, and log in DECISIONS):

- **Statistics empty state** (no finished entries at all) and the line "Nothing logged in this period."
- **Edit session for a cardio entry**; the **Unfinished sheet and Home cards for cardio**.
- **Validation errors**: duplicate or too long custom field names, duplicate category names, cardio duration under 1 second.
- **Routine picker** and **start-conflict dialog** (from sprint 2) now also list cardio activities (two groups).
- **Visual feedback for swipes** (page transitions, edge swipe progress): platform defaults.
- The platform **date and time pickers**, themed to match.

Sprint 4 (build minimally, in the style of the neighbouring screens, and log in DECISIONS):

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

Sprint 5 (build minimally, in the style of the neighbouring screens, and log in DECISIONS):

- The note editor (LOG-1, proposed: a small bottom sheet with Save and Cancel).
- The sample ad flow: the intro dialog, the full-screen sample ad with its countdown and Close control, the thank-you dialog, and the states "No sample ad this time" and "Daily limit reached" (SUP-2 to SUP-5, copy in the spec).
- The slot on every screen that has no board, and on sheets and dialogs (ADS-10).
- The Legal notice row and page (PRIV-3, off).
- Light mode for every new or changed screen (LIGHT-2).
- The pill with the recentred flame (FIX-38c).
- The animation of the perfect state (FIX-39c) and the page bar during a fast swipe.
- The slot at 360 dp, at font scale 1.3 and with the 90 dp banner.
- The mock banner appearing late (a layout shift once per session) and a banner that never loads.

## Visual check list for sprint 2 (new and changed screens)

Per screen: header and app bar, card radii and borders, spacing, status dots and progress bar (34), chip states (4, 26, 30), the switch (13), icon style (swap, skip, play, drag handle), copy text, and the light-mode rendering of every new component (no light wireframe exists; judge against `DESIGN_TOKENS.md`).

## Visual check list for sprint 3

Changed screens: Home, Menu, Exercises, New exercise, Edit exercise, Tools, Log sets, Calendar, Settings, Hidden items, Routine in progress, Cardio activity (redesigned), Edit cardio activity. New screens: 39 to 53. Compare each with its markup in dark (390 x 844, seeder profiles in `WIREFRAME_SAMPLE_DATA.md`, sprint 3 appendix) and check light against `DESIGN_TOKENS.md`.

## Visual check list for sprint 4

Changed screens: Home, Exercises, Cardio, Routines, Tools (new header, pill and page bar; Home also loses the streak banner), New exercise, Edit exercise, Edit cardio activity, Log sets, Cardio activity, Settings, Import / Export, Statistics, Date and time, the empty states of Home, Exercises, Cardio and Routines. New screens: 54 to 72 (73 and 74 are data references). Compare each with its markup in dark (390 x 844, seeder profiles in `WIREFRAME_SAMPLE_DATA.md`, sprint 4 appendix) and check light against `DESIGN_TOKENS.md` and D26 (LIGHT-1).


## Visual check list for sprint 5

Both looks (LOOK-1): every screen with a with-ads board (75, 76, 79, 80, 81, 85) is checked with ads on and off; the others with the slot rule. New screens: 75, 76, 79 to 81, 83 to 86 (77 and 78 are references, 82 is sprint 6). Changed screens: Menu (2), Exercises (3), Log sets (7, 38), Settings (13, 84), Streak sheet (40, 83), Cardio (45), Swiping (54), the first-run Welcome and Units (59, 60), preset packs (62, 63) and the Home backup reminder (70, 71). Per screen: header, page bar (one lit segment), the search row and pill, the note icon and its dot, the routine subtitle, the flame block, the perfect ring, sparkles and star, the separator row (24 dp, SAMPLE AD), the ad creative and its heights (50, 56, 90 dp), the + offset, the Finish panel padding, sheets, dialogs and the menu ending above the banner, the Remove ads row and switch, the SUPPORT and ABOUT cards, and copy. Robustness: 360 and 412 dp, font scale 1.3, a 48 dp bottom inset, the 90 dp banner and light mode (LIGHT-2).

## Visual check list for sprint 6

Every palette (Cobalt, Blush, Forest × light, dark) once the palettes exist (W3), and both looks where a with-ads board exists (75, 76, 79, 80, 81, 85). New screens: 87 and 88 (Pick your look), 89 to 94 (Home in each palette), 95 (the icon, on a device). Changed screens: Menu (2, 85, 86: Remove ads above the line, banner hidden while open), Log and cardio Log with the banner (75, 76: plain line, no text), Home, Exercises and Settings with the banner (79 to 81: empty gap), Settings (13: no Help card in release, the Appearance card). Per screen: colours by role against the palette, the gap above the ad, the "Sample ad" badge, the banner height (56 dp in tester builds; the 50 and 90 dp debug cases), the four-segment progress bar, and copy. Animations (97 to 99) are checked on a device, with and without reduced motion. Robustness: 360 and 412 dp, font scale 1.3, a 48 dp bottom inset, the 50 and 90 dp banner.

## Visual check list for sprint 7

Every palette (Cobalt, Blush, Forest, Neon × light, dark) where a phase touches colour, and both looks where a with-ads board exists (75, 76, 79 to 81, 85, 102, 103). New screens: 100 and 101 (the compact Appearance card), 102 and 103 (the line on bottom-action screens), 104 to 109 (records: the new-record sheet, the History strip and mark, the Records screen, Home marks, the Tools tile, the details sheet), 110 to 112 (reminders: the card, the permission question, refused). Changed screens: the routine in progress (34: the pencil on done exercises), Pick your look (87, 88: four cards), the icons (95, on a device), Home, Exercises and Settings with the banner (79 to 81: the ad directly under the content, the + 28 dp above it), Settings (13: the compact card and the REMINDERS card). Per screen: colours by role against the palette (Neon light: marks in `primaryText`, THEME-15), the gap and line only on the twelve bottom-action screens (ADS-19), the + offset (`28 + banner height`), bottom sheets' 24 dp padding above the banner, the theme tiles' ring and check badge, the pencil (44 dp), the RECORD mark (14 dp trophy, 11 sp bold), the NEW tag, and copy. The record sheet motion (ANIM-11) is checked on a device, with and without reduced motion. Robustness: 360 and 412 dp, font scale 1.3, a 48 dp bottom inset, the 50 and 90 dp banner.

## Visual check list for sprint 8

Every palette (Cobalt, Blush, Forest, Neon × light, dark) where a phase touches colour (the coral in each, boards 120 to 127), and both looks (LOOK-7) except the full-screen stopwatch (139 to 144), which has no banner. New screens: 114 to 119 (the warning: coral outline and value, the line above the button, the outlined Add anyway, Finish anyway or Save anyway), 133 to 136 (the Time card, the play button, Time and Weight side by side, No target), 137 and 151 to 154 (the typed-time pop-up: min and sec, Cancel outlined and Save filled, 54 dp, radius 16, above the keyboard and the banner), 139 to 144 (the ring, the overtime arc, the result view with one filled button, Discard), 145 to 150 (Count with the lock, Use weight and its hints), 155 to 163 (intervals: the cards, Add interval, the list with pencil and ×, the Whole session sheet, History totals and avg, the 44 dp Intervals row, Edit cardio session, the scope choice), 164 to 169 (the quiet and the linked link icon with a 44 dp tap area, the SUPERSET label and outline, the group block, the switcher, Round N, rounds in THIS SESSION, the History tag). Changed screens: Home (1, 36, 53: the whole routine workout), New and Edit exercise (4, 26), the Log (7, 38, 57), Edit session (25), Weight (12), the cardio screens (29, 30, 44, 47), Edit routine (33), the routine in progress (34, 43, 102), History (8), Graph (9), the preset packs (62 to 64, 73: 9 Bodyweight exercises). The ring and the overtime arc are checked with and without reduced motion; the sounds and the notifications (138) on the owner's phone. Robustness: 360 and 412 dp, font scale 1.3, a 48 dp bottom inset, the 50 and 90 dp banner, and TalkBack on the play button, the Add goal and Add held buttons, the link icons, the interval rows, the switcher and the warning lines.

## Visual check list for sprint 9

Every palette (Cobalt, Blush, Forest, Neon × light, dark) where a phase touches colour, and both looks (LOOK-8) except the stopwatch (181, 182), which has no banner. New screens: 170 and 171 (the rating page: only Skip, then Save with a quiet Skip), 172 to 174 (the Finished Routine page: rated, not rated, editing), 175 and 177 to 179 (the Calendar: the date heading, one card per run, Other exercises or Exercises), 176 and 180 (Home: the routine line with stars and no chevron, two routines, Other exercises), 181 to 183 (the lead-in at 3 and at 1, and minimized), 184 to 186 (running items on top), 187 to 189 and 192 (the measurement cards, the custom pop-up, the first entry), 190 and 191 (the line graph at 3M and 1Y), 193 (the filled switch, the centred dots), 194 and 195 (the order in a running routine). Changed screens: Home (1, 36; 53 stays pixel-identical), the Calendar (10), Exercises and Cardio (3, 45, 48), Routines (31), the routine in progress (34, 102, 165), the Log header in a routine (38), the stopwatch and the Time card (135, 136, 139, 144), Weight (12, 23, 103, 118), the graphs (9, 20, 29) and Statistics (39). Per screen: colours by role (stars, the running border and text, the graph line and dots are marks: Neon light uses `primaryText`, LIGHT-6), empty tappable stars at 3:1, touch targets (stars 48 dp; the routine line, the card ×, the pencil and the graph ranges 44 dp), and copy. The lead-in sounds are checked on the owner's phone. Robustness: 360 and 412 dp, font scale 1.3, a 48 dp bottom inset, the 90 dp banner, reduced motion for the lead-in ring, and TalkBack on the stars, the routine lines and cards, the lead-in, the card ×, "Last" and the graph ranges.
