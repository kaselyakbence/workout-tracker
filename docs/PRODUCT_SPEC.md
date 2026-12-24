# Product spec

This document defines **what the app does**. Every rule has an ID so tests, commits and `DECISIONS.md` can reference it. "MUST" is mandatory; "SHOULD" is the default unless there is a good reason; items marked **[assumption]** were chosen by the spec author and need the owner's confirmation (they are also listed in `DECISIONS.md`).

Visuals are defined by the wireframes and `DESIGN_TOKENS.md`. Screens and states are listed in `SCREENS.md`.

**Sprint 2:** the rules of `docs/sprint2/SPEC_CHANGES.md` are merged into this file (phase S0). A revised rule keeps its ID with a prime (`TIMER-1'`) and says which rule it replaces; new rules continue the numbering. `SPEC_CHANGES.md` stays as the change record. `N#` refers to an item in `docs/TEST_NOTES.md`.

**Sprint 3:** the rules of `docs/sprint3/SPEC_CHANGES.md` are merged into this file (phase T0), with the same conventions; that file stays as the change record. The sprint 2 cardio draft (CARD-1 to CARD-15) is **deleted** and replaced by section 18 (CARDIO-1 to CARDIO-15). Removed rules keep a one-line marker so their IDs are never reused.

**Sprint 4:** the rules of `docs/sprint4/SPEC_CHANGES.md` are merged into this file (phase U0), with the same conventions; that file stays as the change record and wins where the two disagree. Its rule IDs are kept as written: the phone-note fixes `FIX-25` to `FIX-34` (TEST_NOTES 25 to 34), the clean-ups `CLN-1` to `CLN-4`, and the new families `DISC`, `RC`, `DT`, `STAT-10`, `NAV-19` to `NAV-26`, `STREAK-10` to `STREAK-16`, `RUN`, `PRE`, `HINT`, `BKP` and `LIGHT`. **CHECK** marks a point that depended on the code (the phase U0 answers are in `DECISIONS.md`, section 5); **PROPOSED** marks a suggestion the owner has not agreed yet (built as written and listed in the reports). Sizes are dp at 390 dp wide, from the wireframe markup.

**Sprint 5:** the rules of `docs/sprint5/SPEC_CHANGES.md` are merged into this file (phase V0), with the same conventions; that file stays as the change record and wins where the two disagree. Its rule IDs are kept as written: the phone-note fixes `FIX-35` to `FIX-40` (TEST_NOTES 35 to 40), `PRE-14` to `PRE-16`, `LIGHT-2`, and the new families `ADS`, `RM`, `SUP`, `PRIV`, `REL`, `COPY` and `LOOK`. **Sprint 5's `LOG-1` to `LOG-3` are new rules that reuse the IDs of section 5's LOG-1 to LOG-3.** They do not revise the old rules: they are kept as written in their own subsection of section 5 and referred to as "LOG-1 (sprint 5)" elsewhere (Q47 proposes new numbers). **CHECK** and **PROPOSED** as in sprint 4 (the phase V0 answers are in `DECISIONS.md`, section 5).

**Sprint 6:** the rules of `docs/sprint6/SPEC_CHANGES.md` are merged into this file (phase W0), with the same conventions; that file stays as the change record and wins where the two disagree. Its rule IDs are kept as written: the closed-test fixes `FIX-41` to `FIX-49` (TEST_NOTES 41 to 49; FIX-40 stays parked), `RUN-9` to `RUN-12`, `RM-6`, `ADS-14` to `ADS-17`, `PRIV-5`, `PRIV-6`, `REL-11` to `REL-13`, `LOOK-5`, `LIGHT-3`, and the new families `THEME`, `ICON` and `ANIM` (sections 30 to 32). Colour values are in `docs/sprint6/PALETTES.md` and `palettes.json` (merged into `DESIGN_TOKENS.md`). **CHECK** and **PROPOSED** as in sprint 4 (the phase W0 answers are in `DECISIONS.md`, section 5).

**Sprint 7:** the rules of `docs/sprint7/SPEC_CHANGES.md` are merged into this file (phase X0), with the same conventions; that file stays as the change record and wins where the two disagree. Its rule IDs are kept as written: the fixes `FIX-50` to `FIX-57` (TEST_NOTES 50 to 57; FIX-40 stays parked), `ADS-18`, `ADS-19`, `RUN-13` to `RUN-17` (the routine in progress; RUN-1 to RUN-12 are the first-run flow), `THEME-13` to `THEME-16`, `ICON-9`, `ICON-10`, `PRE-17`, `ANIM-11`, `PRIV-7`, `REL-14`, `REL-15`, `LOOK-6`, `LIGHT-4`, and the new families `PR` (personal records, section 33) and `REM` (streak reminders, section 34). **Sprint 7's `TIMER-1` is a new rule that reuses the ID of section 7's TIMER-1** (already revised as TIMER-1' in sprint 2). It does not replace TIMER-1': it is kept as written in its own subsection of section 7 and referred to as "TIMER-1 (sprint 7)" elsewhere (Q68 proposes a new number). Colour values are in `docs/sprint7/PALETTES.md` and `palettes.json` (merged into `DESIGN_TOKENS.md`; eight palettes). **CHECK** and **PROPOSED** as in sprint 4 (the phase X0 answers are in `DECISIONS.md`, section 5).

**Sprint 8:** the rules of `docs/sprint8/SPEC_CHANGES.md` are merged into this file (phase Y0), with the same conventions; that file stays as the change record and wins where the two disagree. Its rule IDs are kept as written: the fix `FIX-58` (TEST_NOTES 58; FIX-40 stays parked), `PR-15` to `PR-17`, `PRE-18`, `PRE-19`, `REL-16`, `REL-17`, `PRIV-8`, `LOOK-7`, `LIGHT-5`, and the new families `WARN` (unusual values, section 35), `POP` (the typed-time pop-up, section 36), `TIME` (timed exercises, section 37), `INT` (cardio intervals, section 38) and `SSET` (supersets, section 39). **Two sprint 8 families reuse older IDs.** Sprint 8's `HOME-1` to `HOME-5` (the Home "last workout", a subsection of section 10) reuse the IDs of section 10's HOME-1 to HOME-5, and sprint 8's `TIME-1` to `TIME-14` (section 37) reuse the IDs of section 3's TIME-1 to TIME-7. They do not revise the old rules: they are kept as written in their own subsection or section and referred to as "HOME-1 (sprint 8)" and "TIME-1 (sprint 8)" elsewhere (Q88 proposes new names). The warning colour is WARN-3 (merged into `DESIGN_TOKENS.md`); every other colour is still sprint 7's eight palettes. **CHECK** and **PROPOSED** as in sprint 4 (the phase Y0 answers are in `DECISIONS.md`, section 5).

**Sprint 9:** the rules of `docs/sprint9/SPEC_CHANGES.md` are merged into this file (phase Z0), with the same conventions; that file stays as the change record and wins where the two disagree. Its rule IDs are kept as written: the fixes `FIX-59` to `FIX-62` (TEST_NOTES 59 to 62; FIX-40 stays parked), `CAL-6` to `CAL-10`, `HOME-14` to `HOME-18`, `ROUT-18` to `ROUT-22`, `TIME-15` to `TIME-20` (they continue sprint 8's TIME family, section 37), `BODY-8` to `BODY-23`, `REL-18`, `REL-19`, `BKP-8`, `LOOK-8`, `LIGHT-6`, and the new families `RATE` (the rating and the Finished Routine page, section 40) and `LIVE` (running items on top, section 41). No ID is reused. Where a sprint 9 rule replaces an older one, the older rule carries a pointer (*Sprint 9: ...*) and the new rule wins (D190). Colours are roles of sprint 7's eight palettes plus the sprint 8 coral. **CHECK** and **PROPOSED** as in sprint 4 (the phase Z0 answers are in `DECISIONS.md`, section 5).

## 1. Glossary

| Term | Meaning |
|---|---|
| **Exercise** | A user-defined movement, e.g. "Bench Press". Has a name, a **type** (`repsWeight`, `repsOnly` or `cardio`), an optional **category**, and a `hidden` flag. Strength exercises may have their own rest time (EX-14) and weight unit (UNIT-10). An exercise of type `cardio` is a **cardio activity** (below); the type is internal. *(Sprint 8: strength exercises are described by **Count** and **Use weight**, TIME-1 (sprint 8).)* |
| **Cardio activity** | *(sprint 3)* A machine or activity in the separate Cardio area (a treadmill, a stair machine, rowing...), stored as an exercise of type `cardio`. Never listed in Exercises, no category; it has **fields** (CARDIO-1, CARDIO-3). |
| **Field** | *(sprint 3)* One value logged for a cardio activity besides its duration: a **preset** (Distance, Speed, Incline, Level, Heart rate, Calories) or a **custom field** (name, optional unit, step). Has a position and a hidden flag (CARDIO-3, CARDIO-4). |
| **Category** | A user-defined label for filtering exercises, e.g. "Chest". Optional per exercise (never on a cardio activity). Has a `hidden` flag. |
| **Entry** | One exercise performed once, on a date and time, made of one or more **sets** (strength) or, for a cardio activity, **one set of values**: a duration plus one value per field (CARDIO-6). The UI calls it a **session** on exercise screens. *(Sprint 8: a cardio session is a list of **intervals** plus whole-session values, INT-1.)* |
| **Set** | One row of a strength entry: reps, and weight for `repsWeight` exercises. *(Sprint 8: a **time set** of a timed exercise has a duration and no reps, TIME-4 (sprint 8).)* |
| **Routine** | A named, ordered list of exercises (and cardio activities, CARDIO-12), with no targets (ROUT-1). |
| **Run** | The active workout started from a routine: a checklist of its exercises that can be skipped, swapped or extended (ROUT-4 to ROUT-15). At most one at a time; never exported. |
| **Completion** | *(sprint 3)* The stored record of a finished routine run with at least one exercise done: routine id (if it still exists), the routine's name at that moment, the run's start and finish time (ROUT-16). |
| **Streak** | *(sprint 3)* Consecutive **qualifying weeks** (weeks with at least `MIN_WORKOUTS_PER_WEEK` = 1 workout) (STREAK-1 to STREAK-3). |
| **Personal record** | *(sprint 7)* An exercise's best finished set by one measure (heaviest weight, best set volume, most reps; the estimated one-rep max in the details only). **Derived** from history, never stored (PR-1, PR-2). |
| **Streak reminder** | *(sprint 7)* The "streak saver" local notification before a streak would end (REM-1 to REM-12). Off by default. |
| **Count** | *(sprint 8)* Whether an exercise counts **Reps** or **Time**. Fixed when the exercise is created. With **Use weight** (free to change at any time) it gives four kinds: Reps and weight, Reps only, Time only, Time and weight (TIME-1 (sprint 8)). |
| **Timed exercise** | *(sprint 8)* An exercise with Count = Time (a plank, a dead hang). Its Log has a **Time** card whose value is the **goal**; a **hold** runs on the full-screen stopwatch and is saved as a **time set** (TIME-4 to TIME-10 (sprint 8)). |
| **Interval** | *(sprint 8)* One part of a cardio session: a duration and the values of the per-interval fields (INT-1). Not the sprint 2 cardio interval that sprint 3 removed. |
| **Field scope** | *(sprint 8)* Whether a cardio field is entered **per interval** or once for the **whole session** (INT-6). |
| **Superset** | *(sprint 8)* A group of 2 to 4 neighbouring exercises in a routine, done back to back, one set each, then repeated (SSET-1). |
| **Unusual-value warning** | *(sprint 8)* An inline hint, never a block, when a value looks like a typo (WARN-1 to WARN-10). |
| **Typed-time pop-up** | *(sprint 8)* The one shared dialog for typing a time in minutes and seconds (POP-1 to POP-5). |
| **Preset pack** | *(sprint 4)* A bundled group of exercises, cardio activities or routines that can be loaded (Gym basics, Bodyweight, Cardio machines, Routines). Loaded items are ordinary items with no preset flag (PRE-1 to PRE-3). |
| **Hint** | *(sprint 4)* A one-time card or callout inside a screen with a "Got it" button (HINT-1 to HINT-4, H1 to H6). |
| **First-run flow** | *(sprint 4)* Welcome, Units and Start, shown on the first launch of a fresh install (RUN-1 to RUN-8). |
| **Mock ad** | *(sprint 5)* A banner or rewarded "sample ad" drawn by the app itself, with no ads software and no network. It earns and collects nothing (ADS-3, ADS-4, ADS-13). |
| **Ads gateway** | *(sprint 5)* The one interface that provides banner and rewarded ads. The mock implements it in sprint 5; a real implementation replaces it at go-live without changing a screen (ADS-2). |
| **Banner slot** | *(sprint 5)* The fixed strip at the bottom of the screen: a 24 dp separator row, then the ad (ADS-6). |
| **Workout** | A **derived** group of finished entries close together in time (section 10). Never stored. |
| **Draft** | An entry that has sets (for a cardio activity: a duration of at least 1 second, CARDIO-7) but has not been finished yet. |
| **Finished** | An entry the user completed with "Finish exercise" (or "Save as finished" from a draft). |
| **Body measurement** | A dated record of body weight, body fat % and optional extras (section 12). |
| **Rating** | *(sprint 9)* One to five stars and an optional note for **one finished run** (a completion), not for the routine; none means unrated (RATE-3, RATE-5). |
| **Finished Routine page** | *(sprint 9)* The page of one finished run: its rating, totals and sessions (RATE-7, RATE-8). |
| **Running item** | *(sprint 9)* An exercise, cardio activity or routine that is in progress and stands on top of its list (LIVE-1). |
| **Lead-in** | *(sprint 9)* The 3 second countdown before a hold starts (TIME-15). |

## 2. Units

- **UNIT-1** Weights are stored as kilograms (`double`) everywhere, always.
- **UNIT-2'** *(sprint 2, replaces UNIT-2)* The default unit is **kg** for everyone (D18); it is no longer guessed from the device region. Settings > Units > Weight sets the **default unit**.
- **UNIT-3** Conversion uses exactly `1 lb = 0.45359237 kg`.
- **UNIT-4** Display rounding: round to 2 decimals (half up) and strip trailing zeros, e.g. `88`, `112.5`, `63.55`. Totals (such as "lb lifted") are rounded to a whole number and use locale thousands separators. *(Sprint 4: a weight converted between kg and lb is shown with one decimal, FIX-28.)*
- **UNIT-5** Input: the user can type decimals with `.` or `,`, at most 2 decimal places; reps are integers; negatives are rejected; weight MAY be `0` (bodyweight); sanity maximum 9999. Invalid input shows an inline error and blocks the action.
- **UNIT-6'** *(sprint 2, replaces UNIT-6)* Changing the Settings unit or an exercise's unit changes only how values are displayed and entered; no stored kg value is modified. A 24 kg set on an exercise switched to lb shows as `52.91 lb`. *(Sprint 4: `52.9 lb`, FIX-28a.)*
- **UNIT-7** Round-trip stability: a value typed as `88` in lb MUST display as `88` after storage and reload (guaranteed by UNIT-4).
- **UNIT-8** Length measurements (waist, chest) are stored in centimetres and shown in cm when the weight unit is `kg`, inches when it is `lb`. **[assumption]**
- **UNIT-9** Volume of a set is `reps x weightKg`, computed in kg and converted for display. Sets without a weight contribute nothing to volume.
- **UNIT-10** *(sprint 2, N4)* An exercise has an optional **weight unit**: `kg`, `lb`, or `null` (follow the Settings unit; default). New exercise (wireframe 4) and Edit exercise (wireframe 26) have a "Weight unit" control with three options: "Settings (kg)" (label shows the current Settings unit), "kg", "lb". Not shown for cardio exercises.
- **UNIT-11** *(sprint 2)* An exercise's **effective unit** is its own unit, else the Settings unit. It is used for everything that shows or accepts that exercise's weights: Log steppers and typed input, set rows (Log, History, Edit session, Home cards, Unfinished sheet), the Exercises list top set, the Graph (axis and values, including Max weight and Volume), and the lines for that exercise in the share text. *(Sprint 3: the share text is removed, HOME-5.)*
- **UNIT-12** *(sprint 2)* **Totals across exercises** (Home "lifted" tile, total line in the share text, Calendar day card if it shows weights) use the **Settings unit**; each set is converted from kg. **Body weight** (Tools > Weight) follows the Settings unit. **[assumption]** *(Sprint 3: the share text is removed, HOME-5; Statistics "lifted" also uses the Settings unit, STATS-4.)*
- UNIT-4 (display rounding) and UNIT-5 (input rules) apply in the effective unit.
- **UNIT-13** *(sprint 3, N19, D52)* The **Weight** stepper card on the Log screen has a small **`kg | lb`** switch in its header (it replaces the unit in the label; wireframe 7). Choosing a unit **sets that exercise's own weight unit** (UNIT-10) as if chosen in Edit exercise, and **converts the number shown** so the weight stays the same (88 lb becomes 39.92 kg, UNIT-4 rounding); a value being typed converts too. From then on every place in UNIT-11 uses that unit. The Settings unit and stored kg are never changed. Edit exercise's "Settings (...)" option sets it back to "follow Settings". Not shown for Reps-only exercises or cardio. *(Sprint 4: 88 lb becomes 39.9 kg, FIX-28c.)*

### kg and lb rounding, original measurement (sprint 4, N28, N29, D67, D68)

- **FIX-28a.** A conversion between kg and lb is shown rounded to **one decimal**. 8 kg shows as 17.6 lb. This also applies to a number being typed when the unit is switched. *(Q36, D82: everywhere a single exercise weight is shown converted; body weight keeps 2 decimals and totals stay whole numbers.)*
- **FIX-28b.** The stored value is not changed by display rounding. Switching back shows the original value (8), not a rounded round trip (7.98).
- **FIX-28c.** Screen 7 shows 88 lb as 39.9 kg.
- **FIX-29a.** The steppers are prefilled from the last record's **original number and unit**, converted to the unit currently shown and rounded as in FIX-28a. Example: 8 kg logged earlier, exercise now shown in lb, suggestion 17.6 lb.
- **FIX-29b. CHECK:** whether the original number and unit are recoverable from what is stored (stored kg value). If they are not exact, ask the owner before adding columns (see `DATA_MODEL_V4.md`). *(Q34, D81: inferred from the stored kg; no new columns, no migration.)*

## 3. Time

- **TIME-1** An instant (entry time, measurement time) is stored as UTC epoch milliseconds **plus** `utcOffsetMinutes`, the offset of the user's local zone at that moment.
- **TIME-2** Display wall-clock time is `instant + storedOffset`. Travelling or changing time zones later MUST NOT change how past entries read.
- **TIME-3** The **local date** of an entry is the date part of its stored wall-clock time. It is used for the calendar, "today"/"yesterday" labels and day filters.
- **TIME-4** When the user edits the date/time chips they pick a wall-clock time; the app converts it using the device's zone rules for that date to produce the instant and offset. *(Sprint 3: on the Log screen the date and time are picked in the Date and time modal instead of chips, LOG-11; the rule is the same.)*
- **TIME-5** Future date-times cannot be chosen when logging.
- **TIME-6** All "now" comes from an injectable `Clock`.
- **TIME-7** Date and time formats follow the device locale (`intl`). The `dd/MM/yyyy` in the wireframes is only sample formatting.

*(Sprint 8: `TIME-1` to `TIME-14` in section 37 are a different family, timed exercises, that reuses these IDs (Q88). They are cited as "TIME-1 (sprint 8)". TIME-1 to TIME-7 above are unchanged.)*

## 4. Exercises and categories

- **EX-1** Creating an exercise requires a name (trimmed, 1 to 60 characters) and a type (default `repsWeight`). Category is optional. *(Sprint 3: New exercise offers two types, Reps & weight and Reps only; cardio activities are created in the Cardio area, CARDIO-1, CARDIO-2.)* *(Sprint 8: New exercise offers **Count** (Reps or Time) and **Use weight** in place of the two types, TIME-1 (sprint 8).)*
- **EX-2** Exercise names are unique, case-insensitively, across **all** exercises including hidden ones. If the clash is with a hidden exercise, the error says so and points to Settings > Hidden items. *(Sprint 3: the namespace includes cardio activities, CARDIO-13.)*
- **EX-3** An exercise's **type cannot change** after creation. *(Sprint 8: Count is fixed; Use weight can change at any time, TIME-1 (sprint 8), TIME-3 (sprint 8).)*
- **EX-4** The name and category can be edited at any time. Renaming applies everywhere (history, Home, calendar) because entries reference the exercise by id.
- **EX-5** **Hide** sets `hidden = true`. Hidden exercises are excluded from the Exercises list, search and every picker. Their entries remain in History, Calendar, Home and graphs under the exercise's name.
- **EX-6** **Restore** (Settings > Hidden items) sets `hidden = false`; the exercise reappears with all its history.
- **EX-7** There is **no delete** for exercises or categories.
- **EX-8** Exercises list: sorted by most recent finished entry (newest first); never-logged exercises come last, sorted by name. Each row shows: name; category name (omitted if none or if the category is hidden) and a relative "last completed" label; and the **top set** of the most recent finished entry (`reps x weight unit`; for `repsOnly` the highest reps, e.g. `12 reps`). Never logged: no top set. *(Sprint 2: the top set is shown in the exercise's effective unit, UNIT-11. Sprint 3: cardio activities are never in the Exercises list, CARDIO-1.)* *(Sprint 9: running exercises first, LIVE-2.)*
- **EX-9'** *(sprint 3, N23; replaces EX-9)* Filtering: a search box (case-insensitive substring on name) and the **category filter** (CAT-2), which replaces the category chips. They combine with AND.
- **EX-10** Category names are unique case-insensitively (1 to 40 characters), across all categories including hidden.
- **EX-11** Hiding a category keeps each exercise's `categoryId`. While hidden, its exercises behave as having no category (not shown in chips; shown without a category label). Restoring the category re-links them automatically. **[assumption]** *(Sprint 3: hiding and showing is done in Settings > Categories, CAT-5.)*
- **EX-12** Hiding an exercise that has a draft is allowed; the draft is unaffected.
- **EX-13** *(removed in sprint 3, N23, CAT-1)* The Categories screen no longer exists.
- **EX-14** *(sprint 2, N3)* An exercise has an optional **rest time** (seconds, 15 to 600). `null` means "use the Settings default". A new exercise starts with `null`.
  - Edit exercise (wireframe 26) has a **Rest time** row: current value (or "Default"), minus/plus (15 s steps) and a **"Use default rest time"** button, visible only when a custom value is set, which sets the value back to `null`. Not shown for cardio activities (CARDIO-10). *(Sprint 8: the row opens the typed-time pop-up, POP-4.)*
  - Changing the Settings default affects every exercise that has no custom value.

- **FIX-25** *(sprint 4, N25)* Default category on New exercise:
  - Opening New exercise (screen 4) while the Exercises filter pill is set to a category preselects that category. From All it stays None (screen 58).
  - If that category was hidden or deleted in the meantime, fall back to None.

### Categories (sprint 3, N23, D58)

- **CAT-1** The **Categories page, its drawer item, its empty state and the Edit category sheet are removed** (EX-13 is removed). Main pages: Home, Exercises, Cardio, Routines, Tools, Settings.
- **CAT-2** **Filter on Exercises** (wireframes 3, 48, 49; replaces the chip row of EX-9): under the search field a single **pill** reads **"Category: All ▾"**; with a category chosen it is accent-filled and reads **"{name} ▾"**. It opens a **bottom sheet** (wireframe 49), title "Category": a radio list with **"All exercises ({n})"** first and each visible category **alphabetically** with its count of visible exercises. **Tapping a row applies it and closes the sheet.** One category at a time. A category with 0 exercises stays listed (count 0); hidden categories are not listed. The pill and the search field combine with AND. The choice is **not remembered**: it resets to All each time the screen is opened. **[assumption]** *(Sprint 5: search and the pill share one row; the pill shows a filter icon, the name and a chevron, FIX-36.)*
- **CAT-3** **Creating** a category: the **"+ New"** chip in New exercise and Edit exercise opens a **New category dialog** (wireframe 50: Name, Cancel, Save; name rules EX-10). The new category is selected for the exercise being edited. **[assumption]**
- **CAT-4** **Renaming:** a **"Rename"** button beside the "Category (optional)" label in New exercise (wireframe 4) and Edit exercise (wireframe 26) switches the chips into rename mode (each category chip dashed with a pencil, "None" and "+ New" dimmed or hidden, the button reads "Done", hint "Tap a category to rename it."). Tapping a chip opens the **Rename category dialog** (wireframe 51: shows "{n} exercises use this category. They keep it under the new name."). The rename applies everywhere.
- **CAT-5** **Hide and show:** **Settings > Categories** (new row at the top of the DATA card; wireframe 52) lists every category with its exercise count and a **switch** (on = shown). A hidden category is removed from the filter sheet and the category chips; its exercises keep the link and their history (EX-11); turning the switch on restores it. **Hidden items** (wireframe 28) now lists **hidden exercises only**. *(Sprint 4: position of the row, CLN-4.)*
- **CAT-6** Still **no deletion** of categories (EX-7).
- **FIX-30d.** A user category cannot be named "Cardio" (case-insensitive). The error shows inline under the Name field, like a duplicate name. **CHECK:** existing categories already named Cardio.
- **CLN-4. Open (owner has not decided):** the position of the Categories row in Settings. The wireframe has Import / Export, Categories, Hidden items, then Load presets. Old rule CAT-5 said Categories at the top of the Data card. **PROPOSED:** build the wireframe order and update CAT-5.

### Search and category on one row (sprint 5, N36, D106)

- **FIX-36a.** On Exercises, the search field and the category picker share one row (4 dp above, 6 dp below, 10 dp gap). Search takes the remaining width (about 190 dp with "All") and must not shrink below that.
- **FIX-36b.** The picker is a pill (44 dp tall) with a filter icon, the category name ("All" when none is chosen) and a chevron. With a category chosen it keeps its accent fill and dark text. Its accessibility label is "Filter by category: <name>". Tapping opens the category sheet as before.
- **FIX-36c.** A long category name is truncated inside the pill, never the search field.

## 5. Logging an exercise

The Log screen (tab "Log" of an exercise) is where entries are created.

- **LOG-1** The screen has date and time chips (default: `Clock.now`, editable with pickers), a reps stepper, a weight stepper (not shown for `repsOnly`), an "Add set" button, a "This session" list, a notes field, a rest timer bar and "Finish exercise". *(Sprint 3: the date and time chips are replaced by LOG-1'.)* *(Sprint 5: the notes field becomes a note icon on the THIS SESSION row, LOG-1 (sprint 5).)*
- **LOG-1'** *(sprint 3, N15, D48; replaces the date and time chips of LOG-1)* The Log screen has **no date or time chips**. "Add set" shares its row with a **date/time button** (54 x 54, calendar-clock icon) and is narrower accordingly (wireframe 7). Applies to strength, reps-only and cardio Log screens (cardio: the button sits in the bottom bar beside Finish exercise, wireframe 29). **Edit session keeps its chips** (wireframe 25).
- **LOG-2** Steppers change the value by **1**. The value can also be **typed directly**. Weight accepts up to 2 decimals (UNIT-5).
- **LOG-3'** *(sprint 2, N9, D39; replaces LOG-3 and D21)* When the user is about to add set number *k* of an exercise, the steppers are pre-filled as follows:
  1. if the **most recent finished session** of this exercise has a set number *k*: its reps and weight;
  2. else, if the current session already has sets: the values of the **set just added** (previous set);
  3. else: `0` and `0`.
  "Most recent finished session" excludes drafts.
- **LOG-3a** *(sprint 2)* *k* is always (number of sets already in the current draft) + 1. Changing the stepper values for set *k* affects only that set. For set *k+1* the pre-fill is again taken from the last session's set *k+1* (not from what the user just typed). **(Owner answer: "last session's set 3".)**
- **LOG-3b** *(sprint 2)* Resuming a draft follows the same rule from the draft's current set count.
- **LOG-3c** *(sprint 2)* Reps-only exercises pre-fill reps only; cardio activities follow CARDIO-6.
- Sprint 4: the values come from the last record's original number and unit, converted to the unit shown and rounded (FIX-29a).
- **LOG-4** "Add set" requires reps >= 1 (and a valid weight). It appends a set to this exercise's draft, creating the draft if none exists, and **persists immediately** (DRAFT-2). It also starts the rest timer (TIMER-1'; since sprint 2 only when the auto-start setting is on).
- **LOG-5** The "This session" list shows the sets stacked, one per row, with a numbered badge and text like `8 reps x 88 lb`. Each row has an X that removes that set immediately; remaining sets renumber. *(Sprint 4: each row also has a pencil to edit the set, FIX-33.)*
- **LOG-6** "Finish exercise" is disabled while there are zero sets. Pressing it marks the draft **finished**, stores `finishedAt = now`, and navigates to Home. *(Sprint 2: it also resets the rest timer, TIMER-11; inside a routine run it goes to the next exercise to do instead of Home, ROUT-5.)*
- **LOG-7** Leaving the screen by any means never discards sets. The draft persists.
- **LOG-8** Opening the Log screen for an exercise that already has a draft loads that draft's sets, date/time and notes.
- **LOG-9** Sets are never held only in memory: if the app is killed after "Add set", the set is still there.
- **LOG-10** An entry with zero sets does not exist; removing the last set of a draft deletes the draft.
- **LOG-11** *(sprint 3, N15)* The date/time button opens a **modal** (wireframe 41): title "Date and time", note "When you did this session. It can't be in the future.", a **Date** field and a **Time** field (each opens the platform picker), **Reset to now** (shown only when changed), **Cancel**, **Done**. Future dates and times cannot be chosen (TIME-5). *(Sprint 4: the Reset label, DT-1 and DT-2.)*
- **LOG-12** *(sprint 3, N15)* The default is `Clock.now` when the Log screen is first opened for a new session; it does not tick. When changed, the button shows an **accent dot** and the header reads `THIS SESSION · dd/MM HH:mm` (wireframe 42). A draft counts as changed when its `performedAt` differs from `createdAt` by at least a minute.
- Sprint 8: the Log warns about unusual values (section 35); a timed exercise has a **Time** card in place of the Reps card (TIME-4 (sprint 8)); the rest timer's number is tappable (POP-4); in a superset the Log is combined (SSET-4).

### Editing a set before finishing (sprint 4, N33, D75)

- **FIX-33a.** Each set of the unfinished exercise on Log has a pencil icon (44 dp target) beside the delete X.
- **FIX-33b.** Tapping it loads that set's reps and weight into the steppers and highlights the row with a 1.5 dp accent border and radius 12.
- **FIX-33c.** While editing, "Add set" reads "Save set N" and a Cancel button (104 dp wide) replaces the date button.
- **FIX-33d.** Editing does not change the exercise's date and time.
- **FIX-33e.** Leaving the screen mid-edit drops the edit, with no dialog.
- **FIX-33f.** Finished sets are still edited through Edit session (screen 25).

### Date and time dialog (sprint 4, Q22, D64)

- **DT-1.** Behaviour unchanged: Reset goes back to when the unfinished exercise's first set was added.
- **DT-2.** The label is "Reset to start" when the exercise already has sets, and "Reset to now" otherwise. It still appears only when the time was changed.

### Notes icon and routine subtitle (sprint 5, D92)

*These three rules are sprint 5's LOG-1 to LOG-3, kept as written. They are not the LOG-1 to LOG-3 at the top of this section and do not revise them (Q47).*

- **LOG-1. Notes behind an icon.** The notes field at the bottom of the set list is replaced by a note icon button (44 dp target, 20 dp icon) at the right end of the "THIS SESSION" row. That row is 44 dp tall with 4 dp above it. Tapping the icon opens the note editor (**PROPOSED:** a small bottom sheet with a multi-line field and Save and Cancel). When a note exists, the icon shows a small accent dot. The note is saved with the session as before. No notes field remains in the layout.
- **LOG-2. Routine run header.** In a routine run, the previous/next strip is removed from the bottom panel. The routine name and position, "Push day · 1 of 5", become a 12 dp muted subtitle under the exercise name, with a small chevron. The header stays 64 dp. Tapping the title block (44 dp target) opens the routine overview (screen 34), where any exercise can be chosen. Accessibility label: "Push day, exercise 1 of 5. Open the routine." Outside a routine run the header is unchanged. *(Sprint 9: the position follows ROUT-19.)*
- **LOG-3. One layout.** These two changes apply with and without ads (LOOK-2). Neither depends on the banner.

## 6. Drafts

- **DRAFT-1** At most **one draft per exercise**.
- **DRAFT-2** A draft is created on the first "Add set" and updated on every change to its sets, date/time or notes.
- **DRAFT-3** Drafts are excluded from every list and aggregate (Exercises "top set"/"last completed", History, Calendar, Home summary, graphs, export) except the draft banner/sheet and the Log screen. *(Sprint 9: exception for the order and the text of three lists, LIVE-6.)*
- **DRAFT-4** **Expiry:** setting `draftRetentionDays` (1 to 14, default 3). A draft expires at `createdAt + retention`. Expired drafts (and their sets) are deleted on app launch, on resume from background, and whenever Home loads. No background job is needed.
- **DRAFT-5** **Banner on Home** (above the summary) when at least one draft exists. It shows the draft that expires soonest: "Unfinished: {exercise}", "{n} sets · expires in {x}", plus " · +{k} more" when other drafts exist. Tapping opens the Unfinished exercise sheet. **[assumption for multi-draft behaviour]**
- **DRAFT-6** The sheet shows the exercise, start time, the sets stacked, and the note "Unfinished exercises are removed automatically after N days. This one goes on {date}. Saving keeps its original date and time." Actions:
  - **Resume**: opens the Log screen with the draft loaded.
  - **Save as finished**: sets status to finished, keeping the original `performedAt`.
  - **Discard**: deletes the draft after a confirmation dialog.
- **DRAFT-7** "expires in {x}": `N days` (rounded up), `1 day`, or `today` when under 24 hours remain.
- Sprint 3: cardio drafts follow CARDIO-7 (one set of values instead of sets).

## 7. Rest timer

Sprint 2 (N2, N3, N7, N10, N11, N13; D36, D37): TIMER-1', TIMER-3' and TIMER-4' replace TIMER-1, TIMER-3 and TIMER-4; TIMER-9 to TIMER-12 are new and extend TIMER-5. TIMER-2, TIMER-5, TIMER-6, TIMER-7 and TIMER-8 stay.

- **TIMER-1'** *(sprint 2, replaces TIMER-1)* Adding a set starts the timer **if** the setting `autoStartRestTimer` is on (default **on**; N10). The timer starts with the **rest time of that exercise** (see EX-14). If the setting is off, Add set does not touch the timer; the user starts it with play. *(Sprint 7: only when the timer is at zero or idle, TIMER-1 (sprint 7).)*
- **TIMER-2** The timer bar on the Log screen has: reset, minus, `MM:SS`, plus, play/pause. *(Sprint 8: the `MM:SS` number is tappable and opens the typed-time pop-up, POP-4.)*
- **TIMER-3'** *(sprint 2, replaces TIMER-3)* Minus and plus change the time in 15 second steps (minimum 0:15, maximum 10:00): *(Sprint 8: a typed time follows POP-4.)*
  - while the timer is **idle**: the new value is **saved as this exercise's rest time** (EX-14);
  - while the timer is **running**: the change is **one-off** and affects only the remaining time; nothing is saved.
- **TIMER-4'** *(sprint 2, replaces TIMER-4)* Reset stops the timer and returns it to idle showing the rest time of the exercise whose screen is open. It does not change any saved value.
- **TIMER-5** The timer is **app-global**: it keeps running when the user leaves the Log screen **and when the app is in the background**. State is `endsAt`; remaining time is derived from it, not decremented by a ticker.
- **TIMER-6** When it reaches zero it plays a **sound**. If the app is in the background it also shows a local notification (with sound) scheduled at start and rescheduled or cancelled on adjust/reset/pause.
- **TIMER-7** Permissions (notifications, and exact alarms if used) are requested lazily when the first timer starts. Denial MUST NOT break the timer: it still works in the foreground with sound, and an unobtrusive hint explains that background alerts are off.
- **TIMER-8** The sound asset must be license-clean (own or CC0).
- *Background approach (sprint 1's TIMER-9, done):* chosen in the Phase 7 spike, recorded in `DECISIONS.md` (Phase 7, "TIMER-9 spike"): a scheduled notification, exact when "Alarms & reminders" is allowed, no foreground service. The ID TIMER-9 now belongs to the sprint 2 rule below.
- **TIMER-9** *(sprint 2)* **Reaching zero** plays the sound (or sends the background alert, TIMER-6) and then returns the timer to **idle** immediately. The display never stays at `00:00` (N2, N11).
- **TIMER-10** *(sprint 2)* **Idle display:** when the timer is idle, the bar on an exercise's Log screen shows **that exercise's rest time** (its own value, else the Settings default). When the timer is running, every exercise's bar shows the running countdown (one global timer).
- **TIMER-11** *(sprint 2)* **Finish exercise** (LOG-6) stops the timer and returns it to idle (N13). "Save as finished" from the Unfinished sheet does not touch the timer. **[assumption]**
- **TIMER-12** *(sprint 2)* **Ongoing notification (N7):** while the timer is running, a notification titled with the exercise name (for example "Rest · Bench Press") shows the live countdown, using a countdown chronometer so it keeps ticking without the app. It is removed when the timer is paused, reset, finished or reaches zero. The existing "rest is over" alert stays. It needs only the notification permission already requested (TIMER-7); if that is denied, nothing is shown. On Android 14 and later the user can swipe it away; this is accepted. **No foreground service** (rejected in the sprint 1 spike). **[assumption]** for the notification wording.

### A new set leaves a running timer alone (sprint 7, N52, D130)

Sprint 7's `TIMER-1` reuses the ID of TIMER-1 above (Q68). It narrows TIMER-1' and does not replace it: the auto-start setting and the exercise's rest time still apply when the timer does start.

- **FIX-52.** A new set in the same exercise must not restart a running rest timer: TIMER-1 (sprint 7).
- **TIMER-1 (sprint 7). Do not restart a running timer.** The rest timer starts after a set only when it is at zero or idle. A new set while the timer is **running**, or **paused with time left**, does not touch it, whatever the exercise or its own rest time. Pressing reset or play yourself still works as before. Finish exercise still resets the timer (the earlier rule). Unit tests cover running, paused, zero and idle.

- Sprint 8: starting a hold cancels a running rest timer (TIME-11 (sprint 8)); in a superset the timer starts only after the last exercise of a round (SSET-6); cardio never starts it (INT-11).

## 8. History, editing and deleting entries

- **HIST-1** The exercise **History** tab lists that exercise's finished entries, newest first. Each card: date (weekday, day, month, year), time, summary `N sets · M reps`, the sets stacked, and an edit button.
- **HIST-2** The **Edit session** screen (from the edit button, here or in History (all)): exercise name, date/time chips, one row per set with editable reps and weight fields and an X, "+ Add set", "Save changes", and "Delete session".
- **HIST-3** Save validates like LOG-2/LOG-4. An entry cannot be saved with zero sets (the user deletes the session instead; show a message).
- **HIST-4** **Delete session** shows a confirmation dialog ("This permanently removes {exercise} from {date}, including its {n} sets. This can't be undone.") and then hard-deletes the entry and its sets.
- **HIST-5** Closing the edit screen with the close button discards changes; if there are unsaved changes, ask first.
- **HIST-6** Removing a single set uses the X on its row (no confirmation; the change only applies when saved).
- Sprint 3: cardio entries follow CARDIO-8 (History rows and Edit session for a cardio entry).
- Sprint 8: time sets read as `0:45` or `0:45 × 10 kg` (TIME-14 (sprint 8)); Edit session and Edit cardio session warn about unusual values (WARN-8); cardio sessions show totals and interval rows (INT-7, INT-9); a superset member's card shows "Superset with …" (SSET-8).

### Discard changes (sprint 4, Q23, D61)

HIST-5 asks on Edit session; sprint 4 extends the question to four more edit screens.

- **DISC-1.** Edit exercise, Edit routine, Edit weight entry and Edit cardio activity ask "Discard changes?" before closing when something changed. Reuse the Edit session dialog (title "Discard changes?", buttons Keep editing and Discard).
- **DISC-2.** It applies to the X, the back button and the edge swipe. With no change, the screen closes silently as before.

## 9. Exercise graph

- **GRAPH-1** Metrics for `repsWeight` exercises: **Max weight** (highest set weight in the entry), **Volume** (sum of reps x weight), **Max reps** (highest reps in a set). For `repsOnly` exercises: **Max reps** and **Total reps**. *(Sprint 8: timed exercises, TIME-14 (sprint 8); weight turned on later, TIME-3 (sprint 8).)*
- **GRAPH-2** One point per finished entry whose local date is within `[from, to]` inclusive. Points are spaced evenly in chronological order; x labels are dates (thinned when crowded). The y axis auto-scales with about 5 nice ticks and does not have to start at zero. *(Sprint 9: the centre of the dot marks the value, FIX-60.)*
- **GRAPH-3** Default range: the last 3 months ending today. Both dates are editable.
- **GRAPH-4** Stat tiles: **Best** (max of the metric over the range) and **Sessions** (number of points).
- **GRAPH-5** No points in range: show "No data" inside the empty chart (see wireframe) with the stats showing `–` and `0`.
- **GRAPH-6** Each point gets a slot of at least 16 dp (the 14 dp dot plus a gap), so dots never overlap. When the points don't fit, the chart widens and scrolls horizontally, opening at the newest end (owner decision D25; about 17 points on a 390 dp phone).
- **GRAPH-7** Chart values respect the unit setting. *(Sprint 2: the exercise's effective unit, UNIT-11. Cardio graphs: CARDIO-9. The metric and date range survive tab switches, NAV-2; dragging on a scrollable chart scrolls it, NAV-3.)*

## 10. Home and workout grouping

- **HOME-1** **Grouping:** take all finished entries sorted by `performedAt` (UTC instant). A new workout starts when the gap between two consecutive entries is **greater than 4 hours**. A gap of exactly 4 hours stays in the same workout. The constant lives in one place so it is easy to change. *(Sprint 8: FIX-58 and HOME-1 to HOME-5 (sprint 8) below. Phase Y1 reports how this rule treats a routine entry saved late.)*
- **HOME-2** Home shows the **latest** workout: eyebrow "YOU LAST WORKED OUT", a relative day label ("Today", "Yesterday", "3 days ago"...) and the full date, then stat tiles, then "DETAILS". *(Sprint 3: HOME-2' and HOME-13.)*
- **HOME-2'** *(sprint 3, N17, D50; extends HOME-2)* When the latest workout belongs to a completion (ROUT-16), Home shows a **text line** above the exercise cards: a small accent play glyph, "Routine" in muted text and the routine's name in bold (wireframe 1). It is **text, not a badge**. A workout belongs to a completion when its latest entry's `finishedAt` falls within the completion's window (run start to finish time); the most recent completion wins. *(Sprint 9: one line per routine run, with its stars, tappable: HOME-15 to HOME-17.)*
- **HOME-3** Stat tiles: **exercises** (number of entries in the workout), **sets**, **reps**, **lifted** (sum of volume, in the display unit, whole number, with thousands separators). *(Sprint 2: "lifted" uses the Settings unit, UNIT-12. Sprint 3: cardio sessions count as exercises only, CARDIO-11.)* *(Sprint 8: time sets add nothing to lifted, PR-17.)*
- **HOME-4** Details: one card per entry, newest first, with name, time and the sets stacked (`reps x weight unit`). *(Sprint 2: each card in its exercise's effective unit, UNIT-11. Sprint 3: cardio cards show label/value rows, CARDIO-11.)*
- **HOME-5** *(removed in sprint 3, N14, D47)* No share button, no share-text code. (`share_plus` stays for the export fallback.)
- **HOME-6** *(removed in sprint 2, N1, D35)* Home has no "+" button. Logging starts from Exercises or the drawer. The first-run Home keeps its primary button (HOME-7 unchanged). Wireframe 1 is updated.
- **HOME-7** If there are no finished entries, show the first-run variant. Its primary button is "Add your first exercise" when no exercises exist, otherwise "Log an exercise". "Import a backup" opens the Import/Export modal.
- **HOME-8** Draft banner per DRAFT-5.
- **HOME-9** Entry totals are computed from finished entries only (DRAFT-3).
- Sprint 2: while a routine run is active, Home shows the "Routine in progress" card (ROUT-11).
- **HOME-13** *(sprint 3, N17, D50)* The **"DETAILS" label** is shown **only when there is no routine line**: with a routine the routine line replaces it; with exercises but no routine, "DETAILS" appears on the left (wireframe 53).
- Sprint 3: Home can show the floating **streak banner** (STREAK-4). *(Sprint 4: removed, STREAK-16; the streak is the header pill, STREAK-10.)*

### Home "last workout" (sprint 8, N58, D164)

*Sprint 8's `HOME-1` to `HOME-5` reuse the IDs of HOME-1 to HOME-5 above and do not revise them (Q88). Elsewhere they are cited as "HOME-1 (sprint 8)". Which of the rules above change is decided after the Y1 report (HOME-3, HOME-5 below).*

- **FIX-58.** An exercise saved late from a draft makes Home's "last workout" show only that exercise, while the Calendar and History show the whole routine workout. **Investigate first, fix after the owner approves.** The investigation is phase Y1 and its instruction block and report format are in `HOME_LAST_WORKOUT_INVESTIGATION.md`. The agent reports and **stops**: no fix, no production code change, no merge. The fix is phase Y2 and follows HOME-1 to HOME-5. The cause is **CHECK**.
- **HOME-1. Membership comes from the routine link, never from time.** An exercise started from a routine belongs to that routine's workout. Saving it later (from a draft, hours or days later) does not change that. decided
- **HOME-2. Home shows the whole workout.** When the most recent workout belongs to a routine, Home's "last workout" shows **all** the entries of that routine workout, in the same order as History, and the stats row (exercises, sets, reps, kg lifted) counts all of them. In the sample (`SAMPLE_DATA_SPRINT8.md`) that is 7 exercises and 24 sets. decided
- **HOME-3. Home, Calendar and History agree** on which entries make up a workout. If they use different rules today, the Y1 report names each rule, and Y2 makes them use one. decided
- **HOME-4. A late save does not reopen anything.** Adding the entry later must not reopen a finished routine workout, start a second one, ask a question, or change the streak. decided
- **HOME-5. Entries with no routine** keep working as they do today until the Y1 report says what that rule is. Do not change it. Attaching an existing standalone entry to a routine afterwards is **not built**. decided

### Several routines in one workout (sprint 9, D176, D178, D179)

- **HOME-14. What Home covers does not change.** Home still shows the **latest workout**: sessions less than 4 hours apart, or linked by the same run. It is not the whole calendar day, so a morning routine and an evening routine more than 4 hours apart show as one workout on Home and two cards in the Calendar. The stat cards count the whole workout. decided
- **HOME-15. One block per routine.** Inside the workout every routine run has its own line (the arrow glyph, "Routine", the name, the stars), followed by its exercises. The newest routine is on top, and the exercises inside a block are newest first, as today. The start time follows the name only when the workout has two or more routines. Board 180. **PROPOSED:** newest first (asked, not answered).
- **HOME-16. Other exercises.** Exercises without a routine come last, under the line **Other exercises** (same glyph, not tappable). A workout with **no** routine shows no such line: Home stays exactly as it is today, with DETAILS (HOME-13). decided
- **HOME-17. The routine line is tappable** (44 dp) and opens that run's Finished Routine page. There is **no chevron** beside the stars. Boards 176, 180. decided
- **HOME-18. Home and the Calendar agree** on which run a session belongs to: one shared pure function in `domain/`, used by Home, the Calendar and the Finished Routine page. History does not change. decided

## 11. Calendar

- **CAL-1** A horizontal list of month pills (from the month of the first finished entry, or the current month if none, through the current month + 3). The current month is selected by default.
- **CAL-2** The grid has weekday headers starting on the `weekStart` setting (Mon or Sun, default Mon). Days of adjacent months are shown dimmed. Today has an accent outline.
- **CAL-3** A day shows a small dumbbell marker if it has at least one finished entry (by local date, TIME-3), including dimmed adjacent-month days.
- **CAL-4** Tapping a day selects it. Below the legend, a card shows the selected day (default today): date, exercise names, `N exercises · M sets`. Tapping the card opens History (all) filtered to that day. A day with no entries shows a "No workouts" card without navigation. *(Sprint 9: replaced by CAL-6 to CAL-10: the date as a heading, one card per routine run, one for the loose exercises.)*
- **CAL-4'** *(sprint 3, N17; extends CAL-4)* The selected-day card shows the same text line as HOME-2' (play glyph, "Routine", bold name) for **each completion whose finish date is that day** (wireframe 10). The grid keeps its dumbbell markers. *(Sprint 9: replaced by CAL-7: one card per run with a session on that day.)*
- **CAL-5** With no finished entries at all, show the empty variant ("No workouts yet").
- Sprint 3: cardio sessions get markers and count in the day card like any entry (CARDIO-11). Swipes change the month (NAV-14).

### Several workouts on one day (sprint 9, D176 to D178)

- **CAL-6. The date is a heading.** Below the legend the selected day's date is a heading, shown once. The day's cards stand under each other below it, 10 dp apart, and the page scrolls when they don't fit. This replaces the single day card of CAL-4 and CAL-4'. Board 175. decided
- **CAL-7. One card per routine run.** Each finished run with at least one session on that day has its own card: the arrow glyph, "Routine", the name, the stars (RATE-13), the exercise names, and "3 exercises · 15 sets". It counts only that run's sessions on that day. Cardio done inside a routine stays in the routine's card. The same routine done twice gives two cards. Cards stand in the order they were started, **earliest first**. The start time follows the name ("Core day · 17:05") **only when the day has two or more routine cards**. Boards 177, 178. decided
- **CAL-8. Loose exercises are one card.** All sessions without a routine, cardio included, share **one** card, always last. Next to routine cards it is called **Other exercises**. When the day has no routine it is called **Exercises**. It has the same small arrow glyph as the routine cards, and no stars. Boards 177, 179. decided
- **CAL-9. Taps.** A routine card opens its Finished Routine page. Other exercises, or Exercises, opens History on that day, as the card does today. decided
- **CAL-10. Empty days and runs without a completion.** A day with nothing logged keeps the date and a "No workouts" card without navigation. Sessions whose run has **no completion** (the routine is still in progress, or it was deleted during its run) count as loose exercises. They move into the routine's card once the routine is finished (**PROPOSED**). The same goes for Home. decided

## 12. Weight and body measurements

- **BODY-1** The Weight screen (Tools) has tabs **Log**, **History**, **Graph**. *(Sprint 3: the tabs are swipeable and kept alive like an exercise page's, NAV-13.)*
- **BODY-2** **Log:** date/time chips, a **Weight** stepper and a **Body fat (%)** stepper (steppers change by 1; typing allowed; up to 2 decimals), an "Add measurement" row of chips (Muscle mass, Water, Waist, Chest, Custom) that adds an extra field for this entry, a notes field and "Save entry". Weight is required; body fat and extras are optional (body fat shows `–` until set). **[assumption]** Initial weight and body fat: the latest saved values. *(Sprint 9: every measurement is a card, BODY-8 to BODY-13; the Body fat prefill is replaced by BODY-12: only what the user enters is saved.)*
- **BODY-3** Extra measurements: Muscle mass (%), Water (%), Waist and Chest (length, UNIT-8), and Custom (user-supplied name and unit, stored as typed). **[assumption]**
- **BODY-4** **History:** newest first. Each card: date, time, and rows `Label  value  delta`. The delta is the change from the previous entry that has the same measurement (signed, 1 decimal; blank for the first).
- **BODY-5** **Graph:** metric chips (Weight, Body fat, plus any extra kind that has data). Needs at least two entries; otherwise show the "No data" message "A trend needs at least two entries." Stat tiles: **Latest** and **Change since first entry in range**. *(Sprint 9: replaced by the line graph with ranges, BODY-15 to BODY-23; the two-entry message stays, BODY-22.)*
- **BODY-6** *(Not wireframed.)* Tapping a history card opens the Log form in edit mode with a Delete action behind a confirmation dialog. *(Sprint 9: Edit entry uses the cards, BODY-14.)*
- **BODY-7** Weight values obey the unit rules (section 2).

### Measurements as cards (sprint 9, N62, D183, D184)

- **FIX-62.** On a new weight entry only Weight and Body fat are there, and everything else has to be added each time. Body fat also starts at the last value and is saved with every entry, measured or not. Fixed by BODY-8 to BODY-14. decided
- **BODY-8. Every measurement is a card** like Weight and Body fat: label, value, − and +, tap the value to type. It replaces the text field rows under ADD MEASUREMENT. Steps and parsing are those of Body fat (steps of 1, up to 2 decimals). Percentages stay within 0 to 100. Boards 187, 188. decided
- **BODY-9. Only Weight is compulsory.** Every other card, **Body fat included**, has a small × in its corner (44 dp target, accessibility label "Remove Muscle mass"). It removes the card from this entry only. A removed measurement returns to the chips. decided
- **BODY-10. Two columns.** Cards stand in rows of two. When the number of cards, Weight included, is **odd**, Weight takes the full row. When it is even, all are half width. decided
- **BODY-11. Which cards a new entry opens with.** Weight, and every measurement saved in **any of the last 3 entries**, custom ones included. The rest are chips. The very first entry shows only Weight, full width, with everything else as chips, Body fat too. The order never changes: Weight, Body fat, Muscle mass, Water, Waist, Chest, then custom ones by name. Boards 187, 192. decided
- **BODY-12. Starting values.** Weight starts at the last saved weight, as today. Every other card starts at **"–"** with **"Last 42.1"** under it. Tapping "Last 42.1" fills that value in, and − or + starts from it. A measurement that was never saved has no "Last" line, + starts at 1 and − is off. **A card left at "–" is not saved.** Nothing is estimated. "Last" is the most recent entry that has the measurement. For a value that is filled in, the line stays, in muted text. This replaces the Body fat prefill of BODY-2. decided
- **BODY-13. Custom.** "+ Custom" opens a pop-up with **Name** (required) and **Unit** (optional), Cancel and Add, and then the card appears, labelled "Biceps (cm)". A name and unit that already has a card shows "Already added." (**PROPOSED** copy). Board 189. decided
- **BODY-14. Edit entry** uses the same cards. It opens with the measurements saved in that entry, and removing a card and saving deletes that value. "Last" is taken from the entry before it. An untouched value keeps its exact stored number (UNIT-6). The body weight warning (WARN-6) does not change, and no other card warns. decided

### The line graph (sprint 9, D185)

- **BODY-15. A line on a real time axis.** The Weight page's graph is a **line chart**: the distance between two points follows the dates. It **always fits the width**, with no sideways scrolling. It replaces the lollipop chart for every measurement of the Weight page. The exercise and cardio graphs and Statistics keep theirs (with FIX-60). Boards 190, 191. This revises BODY-5. decided
- **BODY-16. Ranges.** 1M, 3M, 6M, 1Y and All, in one row at the top of the chart card. It opens on **3M**. The range ends today and starts the same day 1, 3, 6 or 12 months earlier. The choice is kept while you switch measurement or tab. When the first entry is later than the start of the range, the axis starts at the first entry. decided
- **BODY-17. 1M and 3M:** the line is the **7-day average** (for each entry, the mean of the entries of the 7 days ending that day, including days before the range) and the entries are faint dots behind it. The legend reads "7-day average" and "Entries". decided
- **BODY-18. 6M and longer:** one point per **week** (the mean of that week's entries, weeks as in the week start setting), no entry dots, and the legend reads "Weekly average". **All** switches to one point per **month** when it covers more than 2 years ("Monthly average"). A period without entries has no point, and the line runs straight across it. decided
- **BODY-19. Scale.** The y axis fits the values **in the shown range** (dots and line), with 5 rounded labels, as GRAPH-2. Date labels are whole and never cut off: month starts ("1 Oct") up to 3M, month names ("Mar") from 6M, years when needed. decided
- **BODY-20. Exact values.** A tap on the chart shows the nearest point: a thin vertical line, a dot, and a label with "Sat, 14 Nov · 74.2 kg" (6M and longer: "Week of 9 Nov · 74.8 kg", by month: "Nov 2026 · 74.8 kg", **PROPOSED** copy). A tap elsewhere moves it, and a tap outside the chart or a new range clears it. Dragging is not used, so the tab swipe keeps working. decided
- **BODY-21. The two boxes.** **Latest** is the newest entry of that measurement. The second is the change between the **first and last entry in the range**, not between the ends of the average line: "Last month", "Last 3 months", "Last 6 months", "Last year". For All, or when the data starts later than the range, it reads "Since 24 Feb" (with the year when it is not this year). With fewer than two entries in the range it shows "–". decided
- **BODY-22. Little data.** Fewer than two entries of a measurement overall: "A trend needs at least two entries.", as today. None in the range: the empty chart with "No entries in this range." (**PROPOSED** copy). One in the range: its dot, no line. decided
- **BODY-23. Accessibility.** The chart's label says the measurement, the range, the latest value and the change. The range options are a group with a selected state, and each has a 44 dp target. decided

## 13. Settings

All settings persist and apply immediately.

- **SET-1** Theme: Dark, Light, System. **Default: Dark.** *(Sprint 6: renamed **Mode**, Light, Dark, System, default System, THEME-2; a separate **Theme** chooses Cobalt, Blush or Forest, THEME-1, THEME-7.)*
- **SET-2** Weight unit: lb or kg (UNIT-2'; since sprint 2 the **default** unit, which exercises can override, UNIT-10).
- **SET-3** Rest timer default: 0:15 to 10:00 in 15 s steps; default 1:45.
- **SET-4** Unfinished sets: keep for 1 to 14 days; default 3.
- **SET-5** Week starts on: Mon or Sun; default Mon. *(Sprint 4: the first-run flow writes it, RUN-3. Saturday was proposed by STREAK-14 and STREAK-15 and cut by the owner: Monday or Sunday, D84.)*
- **SET-6** Import / Export: opens the modal (section 14).
- **SET-7** Hidden items: lists hidden exercises and categories with a Restore button each. *(Sprint 3: hidden exercises only, CAT-5; hidden cardio activities are listed with them, marked "Cardio", CARDIO-13.)*
- **SET-8'** *(sprint 2, replaces SET-8)* The drawer lists Home, Exercises, **Routines** (now active, between Exercises and Categories), Categories, Tools, and Settings at the bottom. The "LATER" section and the "Soon" tag are gone. *(Sprint 3: replaced by SET-8''.)*
- **SET-8''** *(sprint 3, CAT-1, CARDIO-1; replaces SET-8')* The drawer lists Home, Exercises, **Cardio**, Routines, Tools; Settings at the bottom. Categories is gone. *(Sprint 4: the drawer is unchanged, but Settings is no longer a swipe page, NAV-19, NAV-26.)* *(Sprint 5: a "Remove ads" row at the very bottom, below Settings, RM-1.)* *(Sprint 6: Remove ads moves right above the line over Settings, RM-6.)*
- **SET-9** *(sprint 2, N10)* Settings > Training has a switch row "Start timer after each set" (on by default), below "Rest timer" (`autoStartRestTimer`, TIMER-1'). Wireframe 13 is updated.
- **Distance and speed** *(sprint 2)*: km (km and km/h) or mi (mi and mph); default km. *(Sprint 3: visible again; preset distance and speed follow it, CARDIO-14.)*
- **Categories** *(sprint 3)*: Settings > Categories, a row at the top of the DATA card, shows or hides each category (CAT-5).
- *Settings after sprint 3:* Theme; Weight; **Distance and speed**; Rest timer default; Start timer after each set; Unfinished sets; Week starts on; Import / Export; **Categories**; Hidden items.
- **Load presets** *(sprint 4)*: a row in the DATA card that opens the pack picker (PRE-11; row order CLN-4).
- **Help** *(sprint 4)*: a card with "Replay tutorial" (RUN-8). *(Sprint 6: debug builds only, FIX-47.)*
- *Settings after sprint 4 (wireframe 13):* Theme; Weight; Distance and speed (hint "Used by cardio activities.", CLN-3); Rest timer default; Start timer after each set; Unfinished sets; Week starts on; Import / Export; Categories; Hidden items; **Load presets**; Help: **Replay tutorial**. *(Sprint 5: a SUPPORT card at the top while ads are allowed, SUP-1, and an ABOUT card after Help, PRIV-1.)*
- *Settings after sprint 6:* an **Appearance** card at the top with Theme and Mode (THEME-7, not wireframed); SUPPORT while ads are allowed; the rows above, without the Theme row; no Help card in release builds (FIX-47); ABOUT.

## 14. Import and export

Format details are in `EXPORT_FORMAT.md`.

- **IO-1** Entry points: Tools > Import / Export, Settings > Import / Export, and Home first-run "Import a backup". All open the same **modal**.
- **IO-2** **Export:** writes one JSON file with all categories, exercises (including hidden), finished entries with their sets, and body measurements. **Drafts are excluded.** The user chooses where to save it (system "save as"), with share-sheet fallback. Suggested name: `workoutlog-backup-YYYYMMDD-HHmm.json`.
- **IO-3** **Import:** "Choose file..." leads to a **preview** (counts of what the file contains and how many are new vs already present). Nothing changes until the user taps Import.
- **IO-4** Import is **idempotent and non-destructive**: items are matched by `id`; existing ids are skipped, never overwritten. Importing the same file twice changes nothing the second time.
- **IO-5** Import is **atomic**: one transaction; any validation failure aborts with a clear message and no partial data.
- **IO-6** Name clashes with a different id (an exercise or category with the same name, case-insensitive) are **merged by name**: the imported item's entries (or exercises) are attached to the existing item and no duplicate is created (owner decision D23). Where a merge cannot be done safely (for example, two exercises of different types), Phase 7 brings the case to the owner before choosing.
- **IO-7** Files from a newer major `schemaVersion` than the app supports are refused with an explanatory message.
- Sprint 2 (D42): the backup format is **version 2**. The app exports version 2 and imports versions 1 and 2. Version 2 adds cardio exercises and intervals (the sprint 2 cardio draft, never used), per-exercise rest time and weight unit, and routines (ROUT-13). It also states the current name-merge rules (IO-6, D23, D31). Details are in `EXPORT_FORMAT.md`.
- Sprint 3 (D57): the backup format is **version 3**. The app exports version 3 and imports versions 1, 2 and 3. Version 3 carries cardio activities, their fields and sessions (CARDIO-15) and routine completions (ROUT-16); the sprint 2 cardio fields (`cardioMetrics`, `intervals`) are gone. Details are in `EXPORT_FORMAT.md`.
- Sprint 4: the backup stays **version 3** (no new fields). A completed export sets `lastExportAt` and an import does not (BKP-5); the modal shows a "Last exported" row (BKP-7). Per-install state (first run, hints, export time) is proposed to stay out of the backup file (A68, `DATA_MODEL.md`).
- **BKP-8** *(sprint 9)*. **Backup.** The rating and the note are exported with the routine completion. Older files still import, and their runs are unrated. decided *(Backup version 8, built in Z1.)*

## 15. Formatting rules

- **FMT-1** Relative "last completed" labels: `today`; `yesterday`; `N days ago` up to 29 days; `N months ago` (1 to 11); `N years ago`. Singular forms for 1 ("1 month ago"). The same function drives Home's day label ("Today", "Yesterday", ...), capitalised.
- **FMT-2** Sets are written `N reps x W unit` (the multiplication sign in the UI), e.g. `8 reps x 88 lb`; compact chips elsewhere may use `8 x 88`.
- **FMT-3** Entry date headers: weekday, day, abbreviated month, year (locale-aware).
- **FMT-4** Numbers use mono styling per `DESIGN_TOKENS.md`.

## 16. Empty states

Every list-like screen has an empty state, designed in the wireframes (artboards 15 to 23; sprint 2 adds 32, Routines; sprint 3 adds 46, Cardio, and removes 17, Categories, with the page, CAT-1). They appear when there is no data, never as an error. Sprint 4: 15, 16, 32 and 46 show the page bar and no pill (NAV-25); 16, 32 and 46 also get a "Load presets" button (PRE-11).

## 17. Layout and navigation (sprints 2 and 3)

### Bottom insets (N5, N6; D41)
- **LAYOUT-1** (new). Every screen respects the system bottom inset (3-button navigation bar, gesture bar, display cutouts):
  - a floating action button sits **28 dp above the bottom edge of the safe area**, never under system buttons;
  - the last item of every scrollable list can be scrolled fully into view, with the usual bottom padding, above the navigation bar;
  - bottom bars (Log screen, edit screens) sit above the inset and add it to their own padding.
- **LAYOUT-2** (new). The reserved empty slot for a future ad banner must not consume or hide the bottom inset. When it is empty it has zero height beyond the inset. *(Sprint 5: the slot holds the mock banner, ADS-6 to ADS-12.)*
- Verification: test with a 48 dp bottom inset (3-button navigation) in widget tests, and once on a real phone with 3-button navigation.

### Tabs of an exercise (N8, N12; D40)
- **NAV-1** (new). The Log, History and Graph tabs of an exercise can be changed by **swiping horizontally** as well as by tapping the tab. Swiping on the first or last tab does nothing further.
- **NAV-2** (new). All three tabs **stay alive** side by side. Switching tabs never loses state: on Log, stepper values not yet added, typed text, the note and the date/time chips are preserved; on Graph, the metric and date range are preserved (this also fixes N12).
- **NAV-3** (new). On the Graph tab, a horizontal drag **on the chart** scrolls the chart when it is scrollable (GRAPH-6); a horizontal swipe **elsewhere** changes the tab.
- Swiping between the main drawer pages (Home, Tools, ...) is **not** part of this sprint. *(Sprint 3: it is, NAV-11.)*

### Swipe convention (sprint 3, N16, D49)

- **Hard right** = an edge swipe starting within about 24 dp of the left screen edge (opens the menu on main pages, existing). **Soft left/right** = a normal horizontal swipe anywhere in the content (existing: exercise tabs, NAV-1 to NAV-3).
- **NAV-10** Definitions as above.
- **NAV-11** **Main pages** (the drawer's order: **Home, Exercises, Cardio, Routines, Tools, Settings**): soft swipes move to the neighbouring page. No wrap-around. Hard right opens the menu. A stateful shell (for example `StatefulShellRoute` with a pager) is the expected implementation. *(Sprint 4: Settings leaves the loop; it is Home, Exercises, Cardio, Routines, Tools, NAV-19.)*
- **NAV-12** **Detail and sub pages** (anything with a back arrow or close X): hard right is **the same as the back arrow or X** (back to the screen the user came from: the Exercises or Cardio list, the run screen, Tools, ...). Edit screens with unsaved changes ask first, like Close. No menu on these pages.
- **NAV-13** **Pages with tabs** (an exercise page, a cardio activity page, **Tools > Weight**): soft swipes change the tab, exactly as NAV-1 to NAV-3 (Weight now keeps its tabs alive and preserves state like an exercise page).
- **NAV-14** **Pages with a period:**
  - **Tools > History:** soft right = **earlier week**, soft left = **later week**: both dates move by 7 days, the length is kept, the end date never goes past today.
  - **Tools > Calendar:** soft right = previous month, soft left = next month (within CAL-1). After a swipe the selected day is today (current month) or the 1st.
  - **Tools > Statistics:** soft right = earlier window, soft left = later window, moving by the window's own length (4 weeks, 13 weeks, 12 months); never past the current window; "All time" does nothing.
  - Direction everywhere: **right = earlier, left = later**.
- **NAV-15** **Scrollable areas win:** inside a horizontally scrollable widget (chart, month pills, range chips) the widget scrolls; a soft swipe elsewhere changes tab, page or period. Vertical scrolling is unaffected. While a drawer, dialog, modal or sheet is open there are no page swipes.
- **NAV-16** **System back gesture:** on phones with gesture navigation the system already treats the left-edge swipe as Back (the same result); the app must not trigger both (respect the system gesture insets). On phones with 3-button navigation the in-app edge swipe provides it.
- **NAV-17** **Future pages** declare their type (main, detail, tabbed, period) and follow the table; `CLAUDE.md` gets a copy of it.
- **NAV-18** Every swipe action has a **visible alternative** (back arrow, tabs, month pills, the Statistics earlier/later buttons, the History date fields).

| Page type | Hard right | Soft left / right |
|---|---|---|
| Main page (Home, Exercises, Cardio, Routines, Tools; NAV-19) | opens the menu | neighbouring main page (drawer order, no wrap) |
| Detail page | back (same as the back arrow or X) | nothing, unless tabbed or with a period |
| Tabbed (exercise, cardio activity, Weight) | back | previous / next tab |
| History (all) | back to Tools | earlier / later week |
| Calendar | back to Tools | previous / next month |
| Statistics | back to Tools | earlier / later window |

The swipe convention applies to every page, including pages added later.

### Header, page bar and + button (sprint 4, N26, N27, N34, D70 to D72)

- **FIX-26** *(N26)* Settings is reached from the menu only and is not a swipe page (NAV-19, NAV-26).
- **FIX-27** *(N27)* The page bar in the header (NAV-23) is the indicator. RUN-5 and HINT-4 teach the gesture.
- **FIX-34** *(N34)* The static header and + button: NAV-21 to NAV-24.
- **NAV-19.** The swipe loop is **Home, Exercises, Cardio, Routines, Tools**, in the menu order. In the main-pages row of the swipe table, Settings is removed.
- **NAV-20.** Sub-screens (Log, History, Edit screens, Settings and so on) are outside the loop. They keep their own back-arrow header and show no page bar and no streak pill.
- **NAV-21.** On the five pages the header (64 dp) holds the menu button (44 dp), the title (24 dp, 700) and the streak pill. It does **not** move while swiping.
- **NAV-22.** During a swipe the title text cross-fades and the body slides (screen 54). **CHECK:** how the pager is built today so the header and + can sit outside the page view. *(Sprint 5: the title shows the page most on screen, FIX-37b.)*
- **NAV-23. Page bar.** Directly under the header: five segments, row height 10 dp, side padding 20 dp, gap 4 dp, each segment 4 dp tall with radius 2. The current page's segment is the accent, the others `#2A2F36`. During a swipe the two segments involved are half-lit. *(Sprint 5: exactly one lit segment, the page most on screen; no half-lit segments, FIX-37.)*
- **NAV-24. + button.** Exercises, Cardio and Routines share one + button (60 dp, 20 dp from the right, 28 dp from the bottom). It does not slide. It fades out on Home and Tools. Its accessibility label follows the page ("New exercise", "New cardio activity", "New routine"). *(Sprint 5: while the banner is shown, its bottom offset is 28 + 24 + banner height, ADS-9.)*
- **NAV-25.** The first-run empty states (screens 15, 16, 32, 46) show the page bar and no pill, because the streak is 0.
- **NAV-26.** Settings is opened from the menu and closes with the back button, as today.

### One lit page; swipes parked (sprint 5, N37, N40, D105, D107)

- **FIX-37a.** While swiping, exactly **one** page-bar segment is lit: the page with the larger visible share of the screen. It switches at the halfway point. Two segments are never lit, and no segment is half-lit.
- **FIX-37b.** The title fade follows the same rule (the title shows the page that is most on screen).
- **FIX-37c.** This replaces the half-lit behaviour in NAV-23. Screen 54 shows one frame (Cardio 64 percent visible, only its segment lit).
- **FIX-40.** The owner finds swipes occasionally clumsy. It is low priority and not diagnosed. Do not change gesture thresholds in this sprint. When the owner next notices it, record the page, the direction and what the finger was doing, then triage. *(Sprint 6: still parked. The owner rechecks it during W8. Do not change gesture thresholds.)* *(Sprint 7: still parked; the owner rechecks it during X7. Do not change gesture thresholds.)* *(Sprint 8: The owner rechecks it during Y8. Do not change gesture thresholds.)*
- *(sprint 9)* **FIX-40.** The owner rechecks it during Z8. Do not change gesture thresholds.

## 18. Cardio (sprint 3, N24, D56, D59)

*Replaces the sprint 2 cardio draft (CARD-1 to CARD-15, deleted in phase T0). Cardio is its own area of the app.*

- **CARDIO-1** **Cardio is its own area of the app, not part of Exercises.** It has its own drawer item (between Exercises and Routines) and its own list of **cardio activities** (a treadmill, a stair machine, rowing...). Cardio activities **never appear in the Exercises list**, New exercise has **no cardio type**, and cardio activities **have no categories**. (Technically they remain exercise rows of type `cardio`; the type is internal.)
- **CARDIO-2** **Cardio list** (wireframe 45; empty state 46): header with menu button and "Cardio"; a card per activity with name, a meta line (relative time of the last session, "No sessions yet" if none; FMT-1) and, at the right, the **last session's duration** with the caption "last session"; a "+" button (28 dp above the safe area) opens the **New cardio activity** sheet (wireframe 47: Name, **Fields to log**, Cancel, Save). Tapping a card opens the cardio activity page (CARDIO-5). *(Sprint 5: a search line under the page bar, FIX-35.)* *(Sprint 9: running activities first, LIVE-2.)*
- **CARDIO-3** **Fields.** Duration is always logged. In addition an activity has any number of **fields**, each a **preset** or a **custom field**: *(Sprint 8: each field has a scope, per interval or whole session, INT-6.)*

  | Preset key | Label | Display unit | Stored as | Step |
  |---|---|---|---|---|
  | `distance` | Distance | km or mi | metres | 0.1 |
  | `speed` | Speed | km/h or mph | km/h | 0.5 |
  | `incline` | Incline | % | percent | 0.5 |
  | `level` | Level | none | number | 1 |
  | `heart` | Heart rate | bpm | integer | 1 |
  | `calories` | Calories | kcal | number | 10 |

  A **custom field** has a **name** (1 to 30 characters, unique within the activity, case-insensitive), an optional **unit** (up to 12 characters, free text) and a **step** (0.1, 1, 5 or 10). Values are numbers (up to 2 decimals), stored as typed; custom units are never converted.
- **CARDIO-4** Every field has a **position** (presets in catalog order, then custom fields in creation order) and a **hidden** flag. Hiding removes it from the Log screen and Graph chips but **keeps saved values**, which still show in History; it can be shown again.
- **CARDIO-5** **Cardio activity page** (wireframe 29): back arrow (to the Cardio list), name, pencil (Edit cardio activity); tabs **Log | History | Graph** (swipeable, NAV-13). **Log:** a compact **Duration** card (`MM:SS`, or `H:MM:SS` from one hour; minus/plus = one minute; typing accepts `mm:ss`, `h:mm:ss` or plain minutes), one **stepper card per visible field** in two columns (label with unit), a notes field, and a bottom bar with **Finish exercise** and the date/time button (LOG-11). No rest timer, no "Add" button, no set list. *(Sprint 4: the Log button reads "Finish session", CLN-3.)* *(Sprint 8: the Log has per-interval cards, Add interval and the interval list, INT-2, INT-3; whole-session fields leave the Log, INT-6; the Duration card opens the typed-time pop-up, POP-5.)*
- **CARDIO-6** **Session = one set of values:** a duration (at least 1 second) and one number per visible field; a value left empty is stored as nothing. **No intervals.** **Prefill** comes from the **most recent finished session** of that activity (duration and every visible field); otherwise duration `00:00` and empty fields (`–`). Input rules as UNIT-5. *(Sprint 8: a session is a list of intervals plus whole-session values, INT-1, INT-4; old sessions read as one interval, INT-12.)*
- **CARDIO-7** **Draft:** the values are kept as a draft once the duration is at least 1 second (one draft per activity, updated on every change, expiry as DRAFT-4). **Finish exercise** is disabled while the duration is under 1 second. The Home banner and the Unfinished sheet show `{activity} · {duration}` and the values as label/value rows. *(Sprint 8: a draft holds the intervals added so far, INT-10.)*
- **CARDIO-8** **History tab:** a card per session with date, time and the edit pencil, then **stacked rows** `Label  value` (Duration first, then fields in position order; hidden fields that have a value included). **Edit session** for a cardio entry reuses wireframe 25's structure (date/time chips, duration field, one field per cardio field, Save changes, Delete session with confirmation); not wireframed, build minimally. *(Sprint 8: totals, averages and the Intervals row, INT-7; Edit cardio session, INT-9.)*
- **CARDIO-9** **Graph tab:** metric chips **Duration** plus one per visible field; **one point per session** in the range, plotting that session's value (duration in minutes); tiles **Best** and **Sessions**; range, axis and empty-state rules as GRAPH-2 to GRAPH-7; custom fields show their unit. *(Sprint 8: the History card's totals and averages, INT-8.)*
- **CARDIO-10** **Edit cardio activity** (wireframe 30): name, a **Fields to log** group (Duration locked, the six presets as toggle chips, each custom field as a toggle chip with a pencil that opens the **Custom field sheet** (wireframe 44: Name, Unit, Step, Save, Cancel, Hide field), and a dashed **"+ Custom field"** chip), Save changes and **Hide activity**. No category, unit or rest-time rows. The same Fields to log group is in New cardio activity (wireframe 47). *(Sprint 4: no Type row, CLN-1; all chips 44 dp, CLN-2.)* *(Sprint 8: a custom field chooses its scope, INT-6.)*
- **CARDIO-11** **Everywhere else, cardio counts** (owner decision): a cardio session is one exercise in Home's "exercises" tile and adds nothing to sets, reps or lifted; its Home card shows label/value rows; it appears in the workout grouping, History (all), Calendar markers, Statistics (workouts, sessions, ranking by name) and streaks.
- **CARDIO-12** **Routines may include cardio activities.** The routine picker lists exercises and cardio activities in two groups; inside a run the cardio page shows the previous/next strip (ROUT-15) and Finish exercise advances (D44). *(Sprint 4: the picker has a built-in Cardio chip, FIX-30.)*
- **CARDIO-13** **Names** are unique across **all** exercises including cardio activities (EX-2). **Hide and restore:** a cardio activity is hidden with "Hide activity" and restored from **Hidden items** (listed with the exercises, marked "Cardio").
- **CARDIO-14** **Units:** the Settings row **"Distance and speed"** (km: km and km/h; mi: mi and mph; default km) is visible again; preset distance and speed follow it; stored values stay metric.
- **CARDIO-15** Backup version 3 carries cardio activities, fields and sessions (`EXPORT_FORMAT_V3.md`). Importing the owner's 3 old Stairmaster sessions is a later addition to the conversion script (Q19). *(Sprint 4: Q19 dropped, no import of the old Stairmaster sessions, D66.)*

### Clean-ups (sprint 4, D80)

- **CLN-1.** The Edit cardio activity screen (30) has **no Type row**. Edit exercise (26) keeps it for strength exercises.
- **CLN-2.** All chips are 44 dp tall (screens 4, 26, 30, 47): "+ New", the custom field chips, the Duration chip and "+ Custom field" match the preset chips.
- **CLN-3.** The cardio Log button (screen 29) reads "Finish session". The Settings hint reads "Used by cardio activities."

### Search (sprint 5, N35, D106)

- **FIX-35a.** The Cardio page has a search line directly under the page bar, exactly like Exercises (48 dp tall, magnifier icon, placeholder "Search cardio"). It filters the cardio list by name as the user types.
- **FIX-35b.** There is no category picker, because cardio has no categories.
- **FIX-35c.** The empty Cardio state (no activities) shows no search line.

## 19. Routines (sprint 2, D34, D44)

- **ROUT-1** A **routine** has a name (1 to 40 characters, unique case-insensitively among routines) and an **ordered list of exercises** (at least 1; each exercise at most once per routine; strength exercises and cardio activities allowed, CARDIO-12). It stores no targets (no sets, reps or weights).
- **ROUT-2** **Routines screen** (drawer item "Routines", now enabled; wireframe 31, empty state 32): a card per routine with name, "N exercises" (or "In progress · k of N done" for the routine with an active run), a text preview of its exercises, and a **Start** (or **Resume**) button; tapping a card opens the **Routine screen** (ROUT-14), except for the routine with the active run, whose card opens the run screen; a "+" button creates a routine. *(Sprint 9: the running routine stands on top, LIVE-2.)*
- **ROUT-3** **Editor** (wireframe 33): name; ordered list with drag-to-reorder and remove; "+ Add exercises" opens a **multi-select picker** of visible exercises (not wireframed; same list style as Exercises with search and category chips; exercises already in the routine are excluded); **Save routine**; **Delete routine** with a confirmation dialog. Deleting a routine never deletes exercises or logged history. Routines are hard-deleted (they have no history). A hidden exercise stays in the routine, shown with a "Hidden" tag, and can be removed; it is left out when a run starts. *(Sprint 3: the picker lists exercises and cardio activities in two groups, CARDIO-12.)* *(Sprint 4: the picker gets a built-in Cardio chip, FIX-30.)*
- **ROUT-4** **Starting:** Start creates a **run**, a copy of the routine's exercises in order. There is **at most one active run**. Starting another routine while a run is active asks (not wireframed): "Finish the current workout first?" with **Resume current** and **Finish it and start**.
- **ROUT-5** **Run screen** (wireframe 34): header with the routine name, progress text "{k} of {N} done" (plus " · {m} skipped"), a segmented progress bar, and one card per run item in routine order. Each item is in one of three states:
  - **Done**: a finished entry of that exercise exists with `finishedAt` at or after the run's start;
  - **To do**: otherwise (an exercise with a draft in progress shows "In progress · {n} sets" in its meta line);
  - **Skipped**: the user skipped it.
  The first To do item is highlighted **NEXT UP**. The order is **free**: tapping any card opens that exercise's Log screen. When Log was opened from the run, **Finish exercise goes straight to the next exercise to do** instead of Home (owner decision D44): the next To do item after the current one in run order, else the first earlier To do item. When no To do item is left (everything is Done or Skipped), it returns to the run screen, where Finish workout is the obvious next step. Finish exercise outside a run still goes to Home (LOG-6). The rest timer is reset by Finish as usual (TIMER-11), so the next exercise opens with its own idle rest time (TIMER-10). *(Sprint 9: the order and what comes next are replaced by ROUT-18 and ROUT-19: always the first exercise still to do.)*
- **ROUT-6** **Skip:** a To do item has a skip button; it becomes Skipped with an **Undo** button. Skipped items never block finishing.
- **ROUT-7** **Swap** (wireframe 35): a To do item has a swap button that opens a sheet "Swap {exercise}" ("For this workout only"), with search, a **same category** group first and **other exercises** below, single select, **Swap** / **Cancel**. The picker excludes exercises already in the run. After the swap the item's exercise is the substitute and the card shows "Instead of {original}". Swapping again replaces the substitute and keeps the original name. A Done item cannot be swapped.
- **ROUT-8** **Add exercise for today:** a dashed button at the end of the list opens the same picker; the chosen exercise is appended as a run-only item. To remove it, skip it.
- **ROUT-9** **Finish workout** ends the run and goes to Home. If the run differs from the routine (any skipped, **not-done**, swapped or added item) a dialog appears (wireframe 34): "Finish and update routine" / "Finish, keep routine as it was" / "Keep training" *(sprint 3: order and emphasis per ROUT-9')*. "Update" sets the routine's list to: the run's items in order, **without skipped or not-done ones**, with swaps applied (substitute in the original's position) and added items appended. If nothing differs, finishing needs no dialog. Entries already logged are unaffected either way. *(Sprint 9: with a completion recorded, the rating page opens before Home, RATE-1.)*
- **ROUT-9'** *(sprint 3, N18, D51; replaces the button order of ROUT-9)* Buttons top to bottom: **"Finish, keep routine as it was"** (primary, filled), **"Finish and update routine"** (secondary, outlined), **"Keep training"** (text). Everything else in ROUT-9 unchanged (wireframe 34).
- **ROUT-14** **Routine screen** (wireframe 37; modelled on the old app's routine screen): header with back arrow, the routine name and a pencil (opens the editor); a one-line hint; one card per exercise with its name and a meta line `{category} · last completed {relative time}` or `{category} · never logged` (FMT-1); a rounded-square **play** button (60 x 60, accent, 28 dp above the safe area) that **starts the run**. Tapping an exercise card starts the run **at that exercise** and opens its Log screen. A hidden exercise is shown with a "Hidden" tag and is left out of the run. The old app's overflow menu (three dots) is not carried over; Delete lives in the editor. **[assumption for the card tap]**
- **ROUT-15** **Previous and next** (wireframe 38; modelled on the old app's arrows): when a Log screen is opened from a routine or a run, a strip sits at the top of the bottom bar, above the rest timer: a **‹** button, the centre text `{routine} · {k} of {N}` with `Next: {name}` below it (tapping the centre opens the run screen), and a **›** button. ‹ and › move to the previous and next item of the run in run order (a swapped item counts as its substitute). ‹ is disabled on the first item and › on the last. Moving never marks anything Done or Skipped; an item left unfinished stays To do. At **Finish workout**, items still To do are treated like skipped ones for the update-routine question (ROUT-9). *(Sprint 5: the strip is removed from the Log screen; the routine and position become a subtitle in the header that opens the run screen, LOG-2 (sprint 5). The cardio page in a run: Q48.)* *(Sprint 9: the position counts in the display order, ROUT-19.)*
- **ROUT-10** The run **persists** across app restarts. A run with no activity for **12 hours** (since its start or its last finished entry) is discarded silently on app launch; its entries stay. *(Sprint 4: a run that expires with at least one finished exercise records a completion, RC-1, RC-2.)*
- **ROUT-11** **Home:** while a run is active, Home shows a **"Routine in progress"** card above everything else (wireframe 36) with the routine name and "k of N done"; tapping it opens the run screen. It appears together with the draft banner when both exist.
- **ROUT-12** A run does not change how entries are recorded or grouped (HOME-1 is unchanged); a run is only a checklist on top of normal logging. *(Sprint 8: HOME-1 (sprint 8) ties a run's entries to their routine workout, and sessions of a superset carry a shared key (SSET-8). Conflict noted in Q89.)*
- **ROUT-13** **Backup:** routines are exported and imported (name and ordered exercise ids); runs are not (they are transient). *(Sprint 3: completions are exported too, ROUT-16.)*
- **ROUT-16** *(sprint 3, N17, D50)* **Finish workout** (any finish option) with **at least one exercise done** records a **routine completion**: routine id (if it still exists), the routine's **name as typed at that moment**, the run's start and the finish time. Discarding (ROUT-17) or finishing with nothing done records nothing. The record keeps its name if the routine is later renamed or deleted. Completions are included in the backup. Shown on Home (HOME-2') and in the Calendar day card (CAL-4').
- **ROUT-17** *(sprint 3, N22, D55)* On the run screen the bottom button is **"Discard workout"** (danger outline, with the note "Nothing is done yet. Once you log an exercise, use Finish workout.") **while nothing in the run is done and no run exercise has a draft in progress** (wireframe 43); as soon as anything is done or in progress it becomes **Finish workout** automatically. Discard asks for confirmation ("Discard this workout? You haven't logged anything in it yet, so nothing is lost. The routine itself stays as it is."), deletes the run only, records no completion and returns to the Routines list.
- Sprint 8: neighbouring exercises can be linked into **supersets** (section 39).

### Reopen a finished exercise (sprint 7, N53, D131)

- **FIX-53.** In a running routine, a done exercise can be reopened as an unfinished draft: RUN-13 to RUN-17.
- **RUN-13. The pencil.** On the routine in progress, a **done** exercise shows a pencil button (44 dp) in place of the chevron (screens 34, 102). Exercises still to do keep Swap and Skip. A skipped exercise keeps Undo.
- **RUN-14. Reopen.** The pencil reopens the finished exercise as an **unfinished draft with its sets** and opens its Log. The card goes back to "in progress", and the progress bar and "N of M done" update. No confirmation is needed, because nothing is lost. **CHECK** how a finished session turns back into a draft in the data model (and that History, the Calendar and the streak, which are derived, recompute). *(Answered in X0: `DECISIONS.md`, section 5.)*
- **RUN-15. Finishing again.** Finish exercise on a reopened draft plays the finish animation again. The new-record sheet (PR-5) is not shown again for a record that was already announced in this run. Remember announced records in memory for the run (session, record type, value).
- **RUN-16. While reopened.** Its sets do not count, like any draft, until it is finished again. Draft expiry applies as usual.
- **RUN-17. Only during the run.** The pencil exists while the run is active. After Finish workout, a mistake is fixed in History, as before.

### Cardio in the add-to-routine picker (sprint 4, N30, D69)

- **FIX-30a.** The picker (screens 55, 56) has a built-in **Cardio chip** after All, with a pulse icon.
- **FIX-30b.** Choosing Cardio shows only cardio activities. Choosing a category chip hides cardio. All shows the group labels EXERCISES and CARDIO (only when both exist).
- **FIX-30c.** The Cardio chip is not a user category: it cannot be renamed, hidden or deleted.
- **FIX-30e.** Chips are 44 dp tall and the row scrolls horizontally.
- FIX-30d (no user category named "Cardio") is in section 4.

### Routine completions (sprint 4, Q24, Q25, Q28; D62, D63)

- **RC-1 (Q28).** A routine run that expires (12 h) with at least one finished exercise records a routine completion. Home and Calendar then show the routine line as for a finished run.
- **RC-2 (Q28).** That completion is dated the **day of the last finished exercise**, not the expiry time.
- **RC-3 (Q25).** Unchanged: a completion made with Finish workout is shown on the day Finish workout was pressed. *(Sprint 9: the Calendar shows a run on each day it has a session, CAL-7; Q99.)*
- **RC-4 (Q24).** Unchanged: a routine deleted mid-workout lets the run continue as "Workout".

### The order in a running routine (sprint 9, N61, D188, D189)

- **FIX-61.** In a running routine, doing the second exercise first sends you on to the third, and the first one only comes up after all the others. Fixed by ROUT-18 to ROUT-21. decided
- **ROUT-18. Next is always the first one still to do.** Finish exercise (and Finish superset) opens the **first exercise still to do, counted from the top**: the same one that is marked NEXT UP. This replaces "the next one after the finished exercise" (D44, ROUT-5). An exercise with unfinished sets is still to do. When nothing is left, the routine page opens, as today. decided
- **ROUT-19. Order on the routine page.** Boards 194, 195. decided
  1. **Done** exercises, in the order they were finished (the first one finished on top).
  2. **To do**, in the routine's order. The first is NEXT UP. Exercises added for today come after the routine's own.
  3. **Skipped**, in the routine's order, with Undo. Undo puts the exercise back in its normal place among the ones to do.

  The progress bar follows the same order. The position in the Log header ("Push day · 3 of 7") counts in this order too.
- **ROUT-20. Reopening and swapping.** A done exercise reopened with the pencil (RUN-14) goes back to its normal place among the ones to do, and joins the done ones again when it is finished, by its new finish time. A swapped exercise takes the place of the original. decided
- **ROUT-21. Only for today.** This is display order. The run's stored positions and the saved routine do not change, "Finish and update routine" writes the routine's own order (ROUT-9), and a different order is **not** a difference that makes the Finish dialog appear. decided
- **ROUT-22. Supersets move as one block.** The block goes to the done group when **every** member is done or skipped and at least one is done. Until then it stays in its normal place. Its members keep their order inside the block. If Finish superset leaves a member unlogged (A138), that member is still to do, so ROUT-18 can open it next. decided

## 20. Streaks (sprint 3, N20, D53)

- **STREAK-1** A **week** follows the "Week starts on" setting. A week **qualifies** when it has at least `MIN_WORKOUTS_PER_WEEK` workouts (**1**, one constant). A workout (HOME-1) belongs to the week of its **last entry's local date**. Cardio sessions count. *(Sprint 4: Monday, Sunday or Saturday, STREAK-14.)*
- **STREAK-2** **Current streak** = consecutive qualifying weeks ending with the current week if it qualifies, otherwise ending with the previous week (the current week cannot break a streak until it ends); 0 if the previous week does not qualify either.
- **STREAK-3** **Best streak** = the longest run of consecutive qualifying weeks ever.
- **STREAK-4** *(removed in sprint 4, N31, STREAK-16, D73)* No streak banner on Home; the streak is the header pill and its sheet (STREAK-10, STREAK-11).
- **STREAK-5** *(removed in sprint 4, STREAK-16)* Statistics no longer shows the streak; the current and best streak are in the sheet (STREAK-11).

### Streak pill and sheet (sprint 4, N31, D73, D74)

- **FIX-31** *(N31)* The streak moves out of Statistics into a clickable pill in the header: STREAK-10 to STREAK-16.
- **STREAK-10. Pill.** Text "N week streak" with the flame icon in the accent colour (not an emoji). 36 dp tall inside a 44 dp touch target, background `#17191C`, border 1 dp `#2A2F36`, text 14 dp 700. It sits at the right end of the header on the five pages. Hidden when the streak is 0. It is a button with the label "N week streak. Show details". *(Sprint 5: the flame is recentred, FIX-38c, proposed.)*
- **STREAK-11. Sheet (screen 40).** Tapping the pill opens a compact bottom sheet (padding 10 / 20 / 22, top radius 24, handle 40 x 4). Top row: flame block (44 dp), the streak in mono 24 dp ("4 weeks"), the caption "Current streak · at least 1 workout a week", and "Best" with the best streak on the right. *(Sprint 5: a 52 dp flame block with radius 16 and a centred flame about 30 dp tall, FIX-38; the perfect state is FIX-39.)*
- **STREAK-12. Last 12 weeks.** Below a hairline: the label "LAST 12 WEEKS", a counter such as "8 of 12", then **12 dots** (22 dp circles, spread across the width), oldest on the left and this week on the right. A week with at least one finished workout is an accent-filled dot, a week without is gray `#2A2F36`. **This week is an outline dot** (2 dp accent border) until it has a finished workout, then it fills. Captions "12 weeks ago" and "This week". *(Sprint 5: 12 of 12 including this week shows the perfect state, FIX-39.)*
- **STREAK-13.** The dots are static and not tappable. The best streak may be older than the 12 weeks shown.
- **STREAK-14. Definitions.** Weeks start on the day chosen in settings (Monday, Sunday or Saturday; *Saturday cut by D84*). The window is this week plus the 11 before it. The counter counts weeks with a finished workout in that window, including this week if it already has one. The streak does not break while this week is still open and last week had a workout (keep the sprint 3 grace rule).
- **STREAK-15. CHECK:** whether Settings already has a week-start setting. If it only knows Monday and Sunday, add Saturday and expose "Week starts on" in Settings. See `DATA_MODEL_V4.md`. *(D84: Saturday is not added; Settings keeps Mon | Sun.)*
- **STREAK-16.** The streak card is removed from Statistics. The 5-second streak banner on Home is removed.

### Bigger flame and perfect streak (sprint 5, N38, N39, D103, D104)

- **FIX-38a.** The flame icon block in the streak sheet is 52 dp (was 44) with a radius of 16, and the flame is about 30 dp tall (was about 17).
- **FIX-38b.** The flame is centred in its block, both ways. The old icon was drawn off-centre inside its box, so use a drawing whose bounds are centred, not a nudged offset.
- **FIX-38c. PROPOSED:** the pill in the header uses the same drawing. Recentre it as well, and check that it still reads at its size.
- **FIX-39a. Definition.** Perfect means a finished workout in **all 12 weeks of the window, including this week**. It shows while that holds. A streak of 12 or more weeks with an open this-week does **not** count (this week is an outline, so it is 11 of 12).
- **FIX-39b. Look (screen 83).** The sheet is the normal sheet with these changes: a double ring around the flame block (a 4 dp gap in the sheet colour, then a 2 dp accent ring); seven small four-point sparkles in the accent (sizes 7 to 12 dp) around the block and at both ends of the dot row; a filled star icon (13 dp) before the counter; the counter "12 of 12" in the accent; all 12 dots filled. The streak and "Best" read as they do today (a perfect window is at least 12 weeks).
- **FIX-39c. Animation (PROPOSED).** When the sheet opens in this state, the dots fill left to right (40 ms apart), then the ring pulses once (scale 1.00 to 1.06 and back, 300 ms). It plays once per opening. With reduced motion (system setting), show the end state with no animation.
- **FIX-39d. Light mode.** Ring, sparkles and star use `accentText` (LIGHT-1, LIGHT-2). *(Sprint 6: `primary` in dark palettes, `primaryText` in light ones, THEME-10.)*

### Perfect streak sparkles move (sprint 6, N42)

- **FIX-42.** The sparkles in the perfect streak sheet are no longer still. They twinkle and drift while the sheet is open (ANIM-4). Reduced motion keeps the still state. *(FIX-39c's opening animation is ANIM-3.)*

## 21. Statistics (sprint 3, N21, D54)

- **STATS-1** **Tools** gains a fifth tile, **Statistics** ("Totals and trends"), after Weight (wireframe 6), opening a page with back arrow and title "Statistics" (wireframe 39). *Tools after sprint 3:* History, Calendar, Weight, **Statistics**, Import / Export. *Tools after sprint 4:* Calendar, Weight, Statistics, History, Import / Export (FIX-32).
- **STATS-2** Content: **range chips** (4 weeks, 3 months, 12 months, All time; default **3 months**), a period label with earlier/later buttons (the visible alternative to the swipes), the **streak card** (current, best, "at least 1 workout a week"; independent of the range), **totals** (workouts, sets, reps, lifted), a **workouts chart**, and **most trained**. *(Sprint 4: no streak card, STREAK-16.)*
- **STATS-3** **Windows** are whole units ending with the current one: 4 weeks = current week plus 3 earlier; 3 months = current week plus 12 earlier (13 weeks); 12 months = current month plus 11 earlier; All time = the whole history. Swiping or the buttons move the window by its own length (NAV-14).
- **STATS-4** **Totals:** **workouts** (HOME-1 groups with entries in the window), **sets** and **reps** (strength and reps-only entries), **lifted** (sum of reps x weight, whole number, **Settings unit**). Cardio sessions add to workouts only.
- **STATS-5** **Chart:** workouts per bucket: weeks (4 weeks, 3 months), months (12 months), years (All time). Lollipop style, 5 y ticks from 0 to a rounded maximum, x labels thinned when crowded, scrolls horizontally if needed. *(Sprint 4: y labels on their grid lines, STAT-10.)* *(Sprint 9: the centre of the dot marks the value, FIX-60.)*
- **STATS-6** **Most trained:** a switch **Exercises | Categories**; top 5 by **number of finished sessions** in the window, ties by name, with a proportional bar and the count. The Exercises list includes **cardio activities by name**. Hidden exercises and categories still count. Entries without a category (including all cardio) are left out of the Categories ranking. *(Sprint 9: the selected half of the switch is filled completely, FIX-59.)*
- **STATS-7** Empty window: totals 0, "No data" in the chart, "Nothing logged in this period." under Most trained; a history with no finished entries at all shows a plain empty state (not wireframed).
- **FIX-32** *(sprint 4, N32)* Tools order: Calendar, Weight, Statistics, History, Import / Export (screen 6).
- **STAT-10.** The y-axis labels sit on their grid lines, like the exercise graph. Update screen 39 to match.

### The switch and the chart dots (sprint 9, N59, N60, D186, D187)

FIX-60 applies to every use of the shared lollipop chart: also sections 9 and 18.

- **FIX-59.** In the Most trained card the selected option fills its **whole half** of the switch box. Today the filled part is only as big as the word plus a small margin, with empty space around it. The switch keeps its place beside "Most trained": a box 36 dp high with 3 dp padding, two equal halves, the selected one filled with `primary`. The touch target of each half stays 44 dp high. The ranking rows and bars do not change. Board 193. decided
- **FIX-60.** In the lollipop charts the **centre** of the dot marks the value. Today its top edge does, so 5 workouts looks like 4.7. It applies to every use of the shared chart: Statistics, the exercise graph and the cardio graph. The stem runs from the centre to the baseline. Low values are no longer pushed up to keep the dot above the baseline. Nothing is cut off at the top (a value on the highest line, also when the chart scrolls) and a dot at or near 0 does not touch the date labels: add room rather than move the dot. The wireframes 9, 20, 29 and 39 drew the old position; this rule wins. Board 193. decided

## 22. First-run flow (sprint 4, D76)

- **RUN-1.** Shown on the first launch of a fresh install (screens 59, 60, 61). Every step has a back button. Nothing in the flow is a hint (HINT-1).
- **RUN-2. Welcome (59).** App name (placeholder "Workout Log"), one line, three facts including "Everything stays on this phone. No account, no cloud." Button "Get started". "Skip" top right goes to Home with the defaults. *(Sprint 5: the name is "Workout Tracker" and the fact reads "Your workouts stay on this phone. No account, no cloud.", COPY-1, COPY-3.)*
- **RUN-3. Units (60).** Three segmented choices: Weight kg or lb, Distance and speed km or mi, Week starts on Monday, Sunday or Saturday (*Monday or Sunday only, D84*). Helper under the week choice: "Your streak counts whole weeks." Values are written to the same settings Settings uses. "Skip" goes to Home with the preselected values.
- **RUN-4.** The choices are preselected from the phone's region. **PROPOSED:** lb and Sunday for regions that use them, otherwise kg, km and Monday. *(Decided in U9, Q39: kept as built, D86.)*
- **RUN-5. Start (61).** Two cards: "Load presets" (opens screen 62) and "Start empty" (goes to Home). Start empty is the same as skipping.
- **RUN-6.** A three-segment progress bar shows the step. *(Sprint 6: four segments, RUN-9.)* The flow ends on Home (screen 15 if nothing was loaded, otherwise screen 1).
- **RUN-7.** Ending or skipping the flow sets `firstRunDone`. The flow is not shown again.
- **RUN-8. Replay tutorial.** Settings (screen 13) has a Help card with "Replay tutorial" and the note "Shows the setup and hints again. Kept for testing." It reopens the flow and resets every hint's seen flag. It never deletes data and never reloads presets silently. The entry may be removed after testing. *(Sprint 6: removed from release builds, debug only, FIX-47.)*

### Pick your look and Replay tutorial (sprint 6, N47, D114, D120)

- **RUN-9.** The first-run flow gets a new **step 2 of 4, "Pick your look"**, right after Welcome (screens 87, 88). Units and Start become steps 3 and 4, and the progress bar has four segments.
- **RUN-10.** The step shows the title "Pick your look" and the line "You can change this any time in Settings." Then **THEME**: three cards (Cobalt with a DEFAULT tag, Blush, Forest), each with a split preview (a light half and a dark half) and a mood line ("Clear and cool", "Soft and warm", "Calm and natural"). The selected card has a primary border and a check. Then **MODE**: Light, Dark, System (System selected) and the line "System follows your phone's light or dark setting." Button "Continue". *(Sprint 7: four cards, with Neon last, THEME-13, THEME-14.)*
- **RUN-11.** Tapping a theme or mode recolours the screen at once, so the choice is visible before Continue. Skip keeps Cobalt and System. Welcome (step 1) is shown in Cobalt and System.
- **RUN-12.** The app icon is changed once, **at the end of the first-run flow**, not while the user taps themes (ICON-5).
- **FIX-47.** "Replay tutorial" is removed from Settings in release builds, together with its Help card. It stays as a **debug-only** entry so the first run can still be retested. This amends RUN-8.

## 23. Presets (sprint 4, D77)

Data is in `docs/sprint4/PRESETS.md` and `docs/sprint4/presets.json` (a draft the owner has not approved yet, A67). *(Sprint 5: `docs/sprint5/PRESETS.md` and `docs/sprint5/presets.json` replace them, PRE-14 to PRE-16.)*

- **PRE-1. Packs.** Gym basics (24 exercises in 7 categories), Bodyweight (8 exercises), Cardio machines (6 activities), Routines (4 routines). *(Sprint 5: Bodyweight is 7 exercises, all Reps only, PRE-14, PRE-15.)* *(Sprint 8: Bodyweight is 9 exercises, PRE-18.)*
- **PRE-2.** Routines requires Gym basics. Ticking Routines ticks Gym basics. Gym basics cannot be unticked while Routines is ticked (the row carries the tag "Needed by Routines").
- **PRE-3.** Loaded items are ordinary items with **no preset flag**. They can be hidden, renamed or deleted like any other.
- **PRE-4.** Names are unique across exercises and cardio. An item whose name already exists (case-insensitive) is **skipped** and counted as skipped. A routine that uses a skipped exercise points at the existing one.
- **PRE-5.** A preset exercise's category is reused if it exists, otherwise created. **CHECK:** whether category names are matched case-insensitively. There is no Cardio category.
- **PRE-6.** Cardio activities get Duration plus the listed fields, from the existing preset field list. **CHECK:** that every listed field exists.
- **PRE-7. CHECK:** whether bodyweight exercises can be logged without a weight (or with 0). If not, stop and ask the owner.
- **PRE-8.** Loading the same presets twice is safe: everything that exists is skipped.
- **PRE-9.** Names are English only in this sprint.
- **PRE-10. First run (screen 62).** Nothing exists yet, so "Add N items" (exercises + cardio + routines of the ticked packs) loads straight away and goes to Home.
- **PRE-11. From Settings > Data > Load presets or the Load presets button on the empty Exercises, Cardio and Routines pages (screen 63).** The same picker with a back arrow and the title "Load presets". Each row shows new versus existing counts. "Review" opens the preview dialog (screen 64): Exercises, Cardio activities, Routines, Categories (new ones) and "Skipped, already exist". "Back" returns and "Load" adds.
- **PRE-12. PROPOSED:** after loading from Settings or an empty page, a short confirmation such as "Added 22 exercises, 6 cardio activities, 4 routines". It is not drawn.
- **PRE-13. CHECK:** whether import can add to a non-empty database. If it can only replace, the loader needs its own add-only path (see `DATA_MODEL_V4.md`).

### Sprint 5 changes (D102)

- **PRE-14.** Plank is removed from the Bodyweight pack. *(Sprint 8: reversed, PRE-18.)*
- **PRE-15.** The Bodyweight pack is 7 exercises, each of type **Reps only** (no weight): Push-Up (Chest), Pull-Up (Back), Chin-Up (Biceps), Dip (Triceps), Bodyweight Squat (Legs), Lunge (Legs), Sit-Up (Abs). The pack row reads "7 exercises" with the description "Reps only: push-up, pull-up, dip, sit-up and more." and, from Settings, "7 new". Gym basics, Cardio machines and Routines are unchanged. **CHECK:** the Reps only exercise type exists and how a preset sets it. *(Sprint 8: 9, with Plank and Dead Hang, Time only, PRE-18.)*
- **PRE-16.** Installs that already loaded the old Bodyweight pack are not changed. The pack's items already there are skipped on a new load, as PRE-4 says.

### Sprint 7 check (N57, D102)

- **FIX-57.** Check that Plank is gone from the Bodyweight preset pack, and remove it if it is still there: PRE-17.
- **PRE-17.** Plank is not in the Bodyweight pack (PRE-14). If it is still there, remove it, so the pack has 7 exercises, all Reps only (PRE-15). Installs that already loaded the pack are not changed (PRE-16). **CHECK** and report. *(Answered in X0: `DECISIONS.md`, section 5.)* *(Sprint 8: reversed by PRE-18.)*

### Plank and Dead Hang (sprint 8, D154)

- **PRE-18. Plank and Dead Hang.** The **Bodyweight** preset pack gains **Plank** and **Dead Hang**, both **Time only** (7 exercises become 9). **PROPOSED** goals: Plank 1:00, Dead Hang 0:30. This **reverses** PRE-17 (Plank was removed from the pack in sprint 7 because it was reps based, and a hold needs the Time count). Sprint 5's decision S5-D16 is superseded by this rule. decided
- **PRE-19. Loading again.** Loading the Bodyweight pack again on a phone that has the old 7 **adds only the 2 missing exercises** and does not touch the others or the owner's own exercises of the same name. A user's own "Plank" (Reps) is left as it is and the preset is skipped by the existing duplicate-name rule (**CHECK** how the loader handles a name that already exists). decided

## 24. Hints (sprint 4, D78)

- **HINT-1.** Hints are small cards or callouts inside the screens, not overlays. Each shows **once**, has a "Got it" button, and keeps a persistent seen flag. None shows during the first-run flow.
- **HINT-2. PROPOSED:** at most one hint per screen visit. If two are due, the one earlier in the list below goes first and the other waits for the next visit.
- **HINT-3.** *(Sprint 6: colours by role, the `tint` card with a `primary` border and `primaryText` links, THEME-3.)* Style: tinted card `#14180B`, 1 dp accent border, radius 16 to 18, body 13 dp `#9BA1AA`, "Got it" in the accent (44 dp target). Callouts have a 12 dp arrow pointing at the control.
- **HINT-4.** The empty Home state already explains logging, so it has no hint.

| ID | Screen | Appears when | Copy | Style |
|---|---|---|---|---|
| H1 | 65 Log | The first set is added | "Add set saves one set. Finish exercise saves the whole exercise. An unfinished exercise is kept for about 3 days." | Card under the Add set row |
| H2 | 68 Log | The first set is added and H1 was already shown | Title "Logging an old workout?", body "Tap the date to change when it happened." | Callout at the date button |
| H3 | 69 Home | The unfinished banner shows for the first time | "Unfinished exercises stay here for about 3 days. Tap to continue." | Callout under the banner |
| H4 | 66 Home | After the first finished exercise | Title "Swipe to move between pages", body "Home, Exercises, Cardio, Routines and Tools are one swipe apart." | Card at the top of Home |
| H5 | 67 Home | The first time the streak pill appears | Title "Your first streak week", body "Train at least once a week to keep your streak going." | Callout at the pill |
| H6 | 70, 71 Home | See BKP-2 and BKP-3 | See BKP-4 | Card at the top of Home |

**PROPOSED** order on Home when several are due: H3, H4, H5, H6.

## 25. Backup reminders and "Last exported" (sprint 4, D79)

- **BKP-1.** The app is local-only. The reminder gives the privacy reason and says that a lost or reset phone loses the data.
- **BKP-2. First version (screen 70).** Title "Back up your data". Appears after **10 finished exercises** or **14 days** after first launch, whichever comes first, if the user has never exported.
- **BKP-3. Repeat version (screen 71).** Title "Your last backup is N weeks old" (real age). Appears whenever the last export is more than **12 weeks (84 days)** old.
- **BKP-4. Body.** "Your data stays private on this phone, with no account and no cloud copy. If the phone is lost or reset, it is gone. Export a backup in Tools > Import / Export." *(Sprint 5: replaced by COPY-2.)*
- **BKP-5.** The card has the link "Open Import / Export" (opens screen 24) and "Got it". "Got it" snoozes the card for **4 weeks (28 days)**; the seen flag is not permanent for this hint. A completed export clears the card and resets the age. An import does not count as an export.
- **BKP-6. Tools tile (screen 6).** The subtitle reads "Last exported 3 weeks ago", or "Never exported". **PROPOSED:** under 1 day "Last exported today", 1 to 6 days "N days ago", 7 days or more "N weeks ago" (rounded down).
- **BKP-7. Import / Export dialog (screen 24).** A row under the Export text: label "Last exported", value "21 Sep 2026 · 3 weeks ago" in the app's date format, or "Never".

## 26. Light mode (sprints 4 and 5; replaced by THEME-12 in sprint 6)

- **LIGHT-1.** No light wireframes exist. Follow D26: lime is only for fills with dark text on them. Any accent line or mark on a light background uses `accentText` (`#4D6B00`). This covers the pill's flame, the streak dots (filled and outline), hint borders and links, the lit page-bar segment, and the Cardio chip when selected. *(Sprint 5: LIGHT-2 adds the new marks.)*
- **LIGHT-2.** No light wireframes exist. Follow D26 and LIGHT-1: lime only for fills with dark text on them, `accentText` for lines and marks. New marks this sprint: the perfect ring, sparkles and star, the note dot, the filter icon on an unselected picker, the switch track when on. The separator line and label use the divider and muted tokens. The ad creative is not themed.
- **LIGHT-3.** See THEME-12. *(Sprint 6: LIGHT-1, LIGHT-2 and D26 become one rule for every palette.)*
- **LIGHT-4** *(sprint 7)*. Neon light follows THEME-15 (marks in `primaryText`). All other palettes follow THEME-12.
- **LIGHT-5** *(sprint 8)*. The warning coral follows WARN-3 in light mode (`#B03A32`), and the ring, the overtime arc and the link icon follow THEME-12 and THEME-15 in light mode, in every palette.
- **LIGHT-6** *(sprint 9)*. Filled stars, the running border and text, the graph line and its dots are marks: `primary` where it has 3:1 on its background, otherwise `primaryText` (THEME-15). Empty stars must have 3:1 where they can be tapped (RATE-3, RATE-9). The contrast test covers them in all eight palettes.

## 27. Mock ads (sprint 5, D87 to D91, D93, D94, D97)

Mock ads are the first stage of the ads feature. Everything about layout, placement and behaviour is the same as for real ads, so that going live later is a swap behind one interface.

- **ADS-1. One check.** All ad behaviour goes through a single "ads allowed" check: it is true unless Remove ads is switched on (RM-2). Nothing else decides whether ads show. The purchase of a later sprint plugs into the same check.
- **ADS-2. The gateway.** Ads are provided by an interface (banner and rewarded) with one implementation in this sprint, the **mock gateway**. Select it with a build setting (`ads mode = mock`). The `live` mode is not implemented in this sprint: selecting it must fail loudly in debug and fall back to mock in release. Tests use a fake with deterministic results.
- **ADS-3. No ads software.** The app contains no ads SDK, no consent platform, no AdMob app ID or ad unit ID, no network request for ads and no new Android permission. Nothing about ads leaves the phone.
- **ADS-4. Mock realism.** The mock behaves like real ads so the layout meets real edge cases: the banner loads after a delay of 0.8 to 2 s, about one request in five returns no ad, and the banner height is one of 50, 56 or 90 dp (the tall case). *(Sprint 6: one height per session, 56 dp in tester builds, ADS-15.)* *(Sprint 7: tester builds always fill; the no-fill case is a debug scenario only, ADS-18.)* The creative is a neutral placeholder (an app icon block, two text bars, an install button, and the "Ad" corner badge, as on the boards), with at least three variants. *(Sprint 6: the badge reads "Sample ad", FIX-41c.)* In debug builds the delay, the no-fill rate and the height can be forced, so each case is testable. A retry after no ad waits at least 30 s.
- **ADS-5. Label.** While ads are mock, the separator label reads **SAMPLE AD**. When real ads go live it reads ADVERTISEMENT. The creative keeps its "Ad" corner badge. The slot's accessibility label is "Sample ad". *(Sprint 6: the separator has no label; the words move into the corner badge, FIX-41.)*
- **ADS-13. No revenue, no data.** The mock earns nothing and sends nothing. The app must not describe it as earning money or supporting the developer financially (SUP-2).

### The banner slot

- **ADS-6. The slot.** A fixed strip at the bottom of the screen: a 24 dp separator row, then the ad. The separator row is a full-width 1 dp line in the border colour with the centred label (10 sp, 600, letter spacing 0.08em, muted) with a 10 dp gap each side; it takes the background of the surface above it. The ad is flush with the bottom edge and above the system navigation inset, with the height from ADS-4 (at least 50 dp). It sits outside the scrolling area and never overlaps content. *(Sprint 6: the line and its label go; the gap stays, with a plain line only on the two logging screens, FIX-41.)* *(Sprint 7: no gap and no line, except on the twelve bottom-action screens, ADS-19.)*
- **ADS-7. Loading.** Request the first banner at app start (not during the first-run flow). The slot appears when the first ad has loaded and then stays for the session, even if a later request returns no ad (keep the previous ad). If no ad ever loads, there is no slot and no blank strip. This limits the layout shift to at most once per session. *(Sprint 7: the first request is made when the first-run flow ends, ADS-18.)*
- **ADS-8. Minimum distance.** The distance between any control and the ad is at least 24 dp, which the separator row provides. A panel above the banner (for example the Log Finish panel) drops its own bottom padding while the banner is shown, so the total gap stays 24 dp, not 44. *(Sprint 7: the 24 dp gap only on the bottom-action screens, ADS-19.)*
- **ADS-9. The + button.** While the banner is shown, the + sits 28 dp above the separator row: its bottom offset is `28 + 24 + banner height` (108 dp for a 56 dp banner). Without the banner it stays at 28 dp (NAV-24). *(Sprint 7: `28 + banner height`, 84 dp for a 56 dp banner, ADS-19.)*
- **ADS-10. Sheets, dialogs and the menu.** Sheets, dialogs and the navigation menu sit above the banner. The scrim covers the area above the slot only, and the banner stays visible and unobstructed below (screens 85). **PROPOSED:** build the slot outside the navigator so this happens by construction. *(Sprint 6: the banner is hidden while the menu is open, ADS-14.)*
- **ADS-11. Keyboard.** While the keyboard is open, the banner is hidden, so it never floats over a field. It returns when the keyboard closes.
- **ADS-12. Placement list.** One list says, per screen, whether the banner is shown. **Shown:** every screen except those below. **Hidden:** the first-run flow (Welcome, Units, Start, preset packs in first run) and the full-screen sample ad. Dropping a screen later is a one-line change. The list is the single source (screen 77).

### Both looks

- **LOOK-1.** Every screen works with and without ads. The existing wireframes are the no-ads look and the base.
- **LOOK-2.** The with-ads look adds only the slot (ADS-6) and the rules that follow from it (ADS-8, ADS-9, ADS-10, ADS-11). No screen has a separate layout for ads. Log's note icon and routine subtitle are the same in both.
- **LOOK-3.** Screens 75, 76, 79, 80, 81 and 85 show the with-ads look. Other screens follow the same slot rule without their own boards.
- **LOOK-4.** Testers and the owner switch the looks with the Remove ads switch in the menu (RM-2). There is no separate debug switch for ads. Widget tests cover Log, Home, Exercises, Settings and the menu at 390 dp with ads on and off.

### Sprint 6 changes (N41, N46, N49; D118, D119, D121)

- **FIX-41a.** The separator line and its text above the ad are removed on every screen except the two logging screens (the exercise Log and the cardio Log). There the gap holds a plain line with **no text**.
- **FIX-41b.** The 24 dp gap stays on every screen, empty. Controls keep their distance and the + button keeps its place, 28 dp above the gap.
- **FIX-41c.** The words "Sample ad" move into the ad's corner badge. When real ads go live the badge reads "Ad".
- **FIX-41d.** This amends ADS-6 and ADS-8. Board 75 and 76 show the line, boards 79 to 81 show the empty gap.
- **FIX-46.** The banner does not show over the side menu: it is hidden while the menu is open (ADS-14).
- **FIX-49.** A tester saw the mock banner at two different heights within a minute, after closing and reopening the app. The mock must keep one height for the whole session, and the creative must lay out at any height (ADS-15 to ADS-17). **CHECK** the cause first. *(Answered in W0: `DECISIONS.md`, section 5.)*
- **ADS-14. The banner and the menu.** The banner is hidden while the menu is open, and the menu uses the full height. Sheets and dialogs still end above the banner. This amends ADS-10.
- **ADS-15. One height per session.** The mock banner's height is chosen **once per session** and kept. Page changes, refreshes and the app being closed and reopened within the process never change it. Tester builds use a fixed **56 dp**, like a real adaptive banner on this phone. The 50 and 90 dp cases remain debug scenarios only. This amends ADS-4.
- **ADS-16. The creative scales.** The mock creative lays out at any slot height of 50 dp or more: vertically centred, with the "Sample ad" badge not covering the icon.
- **ADS-17. Investigate the growth.** Find out why the height changed after reopening (screenshots: about 85 dp on Home and about 47 dp on Cardio, a minute apart). Check where the height is chosen (per request, per widget build or per session), whether the banner is created once in the shell or once per page, and what a resume does. Report the cause. Add tests: the height is constant across ten page changes and a simulated resume.
- **LOOK-5.** Both looks (sprint 5) still apply: every screen works with and without ads, in every palette. The menu switch flips the ads.

### Sprint 7 changes (N50, N51; D127 to D129)

- **FIX-50.** A fresh install shows ads: ADS-18.
- **FIX-51.** The stripe is removed except on screens with a bottom action: ADS-19.
- **ADS-18. Ads on by default.** `adsRemoved` is false on a fresh install. The first banner request is made **when the first-run flow ends**, not only at the next app start. Tester builds always fill (the mock's no-fill case is a debug scenario only) and the banner appears within about a second. Installs that already stored a value keep it. **CHECK** whether the stored value was written by the old default or by a user action. If the two cannot be told apart, reset it once to "ads shown" in this version (the switch is free) and say so in the release notes. This amends ADS-4, ADS-7 and RM-2. *(Answered in X0: `DECISIONS.md`, section 5.)*
- **ADS-19. The slot without the stripe.** The ad sits **directly under the content**, flush with the bottom edge, with **no gap and no line**. The + button sits 28 dp above the ad (its bottom offset is `28 + banner height`, 84 dp for a 56 dp banner). **Screens with an action at the bottom** keep a 24 dp gap above the ad with a plain 1 dp line, with no text. The panel above drops its own bottom padding, so the gap stays 24 dp. These screens are: the exercise Log, the cardio Log, the routine in progress, the weight entry, the Add to routine picker, New exercise, Edit exercise, New cardio activity, Edit routine, Edit session, the Unfinished exercise screen, and Import / Export. **Bottom sheets** keep 24 dp of bottom padding while the banner shows. The placement list gets one flag per screen, "has bottom action", and one place decides. This amends FIX-41, ADS-6, ADS-8 and ADS-9. Boards 75, 76, 79 to 81, 102 and 103 show it.
- **LOOK-6.** Every screen works with and without ads, in all **eight** palettes (sprint 5's both-looks rule and THEME-11). The sheets and dialogs of this sprint sit above the banner.

### Sprint 8

- **LOOK-7** *(sprint 8)*. Every screen of this sprint works with and without ads, in all **eight** palettes (the sprint 5 both-looks rule and THEME-11), except the stopwatch overlay, which has no ad (TIME-6). Sheets and dialogs sit above the banner.

### Sprint 9

- **LOOK-8** *(sprint 9)*. Every new and changed screen works with and without ads and in all eight palettes. Boards without a banner are drawn without ads: the banner slot is the same as everywhere. The stopwatch has none (TIME-6).

## 28. Remove ads and Support the developer (sprint 5, D95, D96)

### Remove ads (menu only, for now)

- **RM-1. The row.** *(Sprint 6: the row moves right above the line over Settings, RM-6.)* The navigation menu has a "Remove ads" row at the very bottom, below Settings (screen 85): a no-ads icon, the title "Remove ads", the subtitle "Free while testing", and a switch on the right (44 by 26 dp; off). The whole row is the control (60 dp tall) and its accessibility role is a switch.
- **RM-2. Behaviour.** Switching it on sets `adsRemoved`. The banner slot disappears at once, the "Support the developer" row is hidden, and the menu row reads "Ads are off" with the subtitle "Tap to show ads again" and the switch on (screen 86). The menu then uses the full height. Switching it off shows the banner (after it has loaded again, ADS-7) and the Support row. *(Sprint 7: off, so ads shown, on a fresh install, ADS-18.)* The app looks exactly like the no-ads boards while the switch is on.
- **RM-3. Storage.** `adsRemoved` is stored on the phone, survives restarts and is per install. It is not part of the backup file.
- **RM-4. Only here.** For now the switch exists only in the menu. There is no row in Settings and no Home card (a drawn Home card was dropped).
- **RM-5. Go-live.** At go-live the row opens the one-time purchase (sprint 6 designs, screen 82) and the wording "Free while testing" goes. Testers who removed the ads for free will see them again then. Mention it in the release notes. *(Sprint 6: the purchase is sprint 7, D109.)* *(Sprint 7: the purchase is sprint 8, D126.)*
- **RM-6. Menu order** *(sprint 6, N45, D119)*. Top to bottom: the navigation items, the **Remove ads** row, the divider line, and **Settings** at the very bottom (screens 85, 86). This amends RM-1.
- **FIX-45** *(sprint 6, N45)*. The Remove ads row sits right above the line over Settings (RM-6).

### Support the developer (a mock rewarded ad)

- **SUP-1. Entry.** Settings has a SUPPORT card at the top (screen 81) with the row "Support the developer" (subtitle "Watch a sample ad. Nothing is earned yet."). The row is hidden while Remove ads is on (RM-2). It has no other rows in this sprint.
- **SUP-2. Flow (PROPOSED copy).** Tapping the row opens a dialog: title "Support the developer", body "This is a sample ad, so nothing is earned yet. Watch it to try the flow.", buttons "Watch sample ad" and "Not now". "Watch sample ad" opens a full-screen sample ad: a placeholder creative with a 5 second countdown and a Close control (a close without finishing gives no reward). When the countdown ends, a dialog reads "Thanks for trying it!" with a Close button. Nothing is unlocked.
- **SUP-3. Opt-in.** The sample ad starts only after the user taps "Watch sample ad".
- **SUP-4. Cap.** At most 3 completed sample ads per local day, counted at local midnight. At the cap the row is disabled with the subtitle "You have tried it 3 times today. Thank you!".
- **SUP-5. State (PROPOSED copy).** When the mock returns no ad (ADS-4): "No sample ad this time. Try again in a minute." It needs no network, so there is no offline state.
- **SUP-6.** No retry loops. One request per tap.

## 29. Privacy, About, release and copy (sprint 5, D98 to D101)

### Privacy and About

- **PRIV-1. About card.** Settings has an ABOUT card after Help (screen 84), in both looks. Row 1 "Privacy policy" (subtitle "Opens in your browser") opens the hosted policy page. Row 2 shows "Workout Tracker" and "Version 0.5.0 (1)" (static, from the build). *(Sprint 6: the version from the build, 0.6.0, REL-11.)*
- **PRIV-2. URL.** The policy URL is one configuration constant. **PROPOSED:** `https://kaselyakbence.com/workout-tracker/privacy`. The owner hosts the page. *(Sprint 6: replaced by PRIV-5, GitHub Pages.)* The text for this stage is `PRIVACY_POLICY.md` (no ads software). `PRIVACY_POLICY_LIVE.md` replaces it at go-live.
- **PRIV-3. Legal notice.** A third row "Legal notice" exists behind a build flag that is **off**. The owner decides after checking whether an Impressum is required. When on, it opens a bundled text page.
- **PRIV-4.** The policy page must name the developer exactly as the Play listing will. That is the owner's task, not the app's.
- **FIX-43** *(sprint 6, N43, D117)*. The privacy policy is hosted on GitHub Pages (PRIV-5, PRIV-6).
- **PRIV-5. URL** *(sprint 6)*. The policy URL constant is `https://kaselyakbence.github.io/workout-tracker/privacy` (D193, 2026-12-24; before that `https://kaselyakbence.github.io/workout-tracker-privacy/privacy`, Q66, which must keep redirecting for builds up to 0.9.0 (5)). The earlier `kaselyakbence.com/workout-tracker/privacy` is dropped.
- **PRIV-6. Hosting** *(sprint 6)*. The policy page is published with GitHub Pages from the app's public repository, and nothing else of the repository is (D193; before that a repository of its own). The text is `PRIVACY_POLICY.md`; a push that changes it publishes it. The About card (PRIV-1) and, later, Play Console use the same URL. The page must stay public and must name the developer as the Play listing does. Changing the URL later needs a new build.
- **PRIV-7. The policy's permissions text** *(sprint 7)*. The rest timer already posts notifications, so the policy sentence that the app asks for no special permission may be wrong. **CHECK**, and change section 4 of `PRIVACY_POLICY.md` to name notifications (for the rest timer and the streak reminders) if the app uses them. The owner updates the hosted page. Also update the Data safety answer if needed (no data is collected either way). *(Answered in X0: `DECISIONS.md`, section 5.)*
- **PRIV-8** *(sprint 8)*. **Notification text.** The stopwatch notification (TIME-12) may need a foreground service or another permission. **CHECK** in Y0 what it needs. If it needs a new permission, ask the owner **before** adding it. Update section 4 of `PRIVACY_POLICY.md` and the Data safety answer if the text changes. No data is collected either way. The owner updates the hosted page.

### Release prerequisites

- **REL-1.** The app name is **Workout Tracker** everywhere: launcher label, menu header, Welcome, About.
- **REL-2. Application id.** `com.kaselyakbence.workouttracker`. **Warning:** a different id makes Android install a different app next to the old one, and its data does not carry over. The owner exports a backup from the old install first and imports it into the new one. Do not uninstall the old app until that is verified.
- **REL-3. Version.** 0.5.0, build 1 (`0.5.0+1`). Every upload to Play needs a higher build number.
- **REL-4. Signing.** Prepare the release signing configuration (a git-ignored `key.properties`). The owner generates the upload keystore, stores it outside the repo, and backs it up in two places. Never commit it. Document the steps. Play App Signing is chosen when the owner creates the app in Play Console.
- **REL-5. Icon.** *(Sprint 6: one icon per theme, section 31.)* Keep the current icon. Check that it is a valid adaptive icon. Store graphics are the owner's task for the Play listing.
- **REL-6. Release build.** Produce a release app bundle for upload and a release APK for a device smoke test. The smoke test covers first run, logging, presets, backup and restore, and the mock ads with Remove ads on and off.
- **REL-7. Permissions audit.** The release manifest adds **no new permission**. The app still needs no network. List every permission in the design notes.
- **REL-8. Target level.** **CHECK** Google's current target API requirement for new apps and meet it. Report the value.
- **REL-9.** Debug-only features (the seeder and the forced mock cases) are compiled out or inert in release builds. "Replay tutorial" stays. *(Sprint 6: Replay tutorial is debug only, FIX-47.)*
- **REL-10. Closed-test build.** The build after phase V4 is the one the owner uploads first. It contains no ads yet. Later phases arrive as updates to the same test, each with a higher build number. The upload, the Play Console declarations and the tester recruitment are the owner's tasks (section K).
- **REL-11** *(sprint 6)*. Version **0.6.0**. The build number must be higher than the last uploaded build (the owner states it).
- **REL-12** *(sprint 6)*. The first sprint 6 upload is the build after W1 (the quick fixes), the second after W4 (the themes), the last after W8. Upload them as separate updates to the closed test.
- **REL-13** *(sprint 6)*. The icon aliases need no new permission. The release manifest still adds no permission (REL-7).
- **REL-14** *(sprint 7)*. **Version.** **0.7.0**. The build number must be higher than the last upload (the owner states it).
- **REL-15** *(sprint 7)*. **Uploads.** Upload separate builds to the closed test after X1 (the fixes), after X5 (themes, icons and records) and after X7 (the last). The release notes mention: ads on from the first launch, the reminders (and that they ask for notification permission), and, if it applies, that the ads switch was reset once.
- **REL-16** *(sprint 8)*. **Version.** **0.8.0**. The build number must be higher than the last upload (the owner states it).
- **REL-17** *(sprint 8)*. **Uploads.** Upload separate builds to the closed test after Y3 (the Home fix and the warnings), after Y5 (timed exercises and the stopwatch), after Y7 (intervals and supersets) and after Y8 (the last). The release notes mention: unusual-value warnings, timed exercises with a stopwatch (and the notification while a hold runs), cardio intervals, supersets, and the Home fix.
- **REL-18** *(sprint 9)*. **Version.** **0.9.0**. The build number must be higher than the last upload (the owner states it).
- **REL-19** *(sprint 9)*. **Uploads.** Separate builds to the closed test after Z3 (the rating, the Finished Routine page, Calendar and Home), after Z5 (the routine order, running items, the lead-in and Statistics) and after Z8 (Weight and the last fixes).

### Copy

- **COPY-1.** Welcome fact (screen 59): "Your workouts stay on this phone. No account, no cloud." (was "Everything stays on this phone...").
- **COPY-2.** Backup reminder body (screens 70, 71): "Your workouts stay private on this phone, with no account and no cloud copy. If the phone is lost or reset, they are gone. Export a backup in Tools > Import / Export."
- **COPY-3.** The name is "Workout Tracker", not "Workout Log" (menu header, Welcome).
- **COPY-4.** The first two sentences stay true when real ads arrive, as long as they speak about workouts and not about everything.

The closed-test owner tasks and the draft Play Console answers (`SPEC_CHANGES.md`, section K) are in `RELEASE.md`, section 7. They are not app work.

## 30. Themes and Mode (sprint 6, D110 to D113)

- **THEME-1. Three themes.** **Cobalt** (the default), **Blush** and **Forest**. Names are by mood and the same for everyone. Each has a light and a dark palette, six in all. The lime look is removed. *(Sprint 7: Neon, the lime look, returns as the fourth theme; eight palettes, THEME-14, THEME-16.)*
- **THEME-2. Mode.** The old dark/light setting is renamed **Mode** with three choices: Light, Dark and **System** (the default). System follows the phone. **Migration:** a stored dark becomes Dark, a stored light becomes Light, nothing stored becomes System. An upgraded install gets the Cobalt theme and keeps its mode. **CHECK** the name and values of the current setting. *(Answered in W0: `DECISIONS.md`, section 5.)*
- **THEME-3. Tokens.** Colours come from named roles only: `bg`, `surface`, `border`, `border2`, `divider`, `track`, `text`, `muted`, `tint`, `primary`, `onPrimary`, `primaryText`. No hex values in feature code. Use `primary` for fills and marks, `onPrimary` for text on a primary fill, and `primaryText` for small text or links in the primary colour.
- **THEME-4. Palettes.** The values are in `PALETTES.md` and `palettes.json`. They win over the boards if the two differ. *(Merged into `DESIGN_TOKENS.md`.)*
- **THEME-5. Contrast.** Text on `bg` and `surface` 4.5:1, `muted` text 4.5:1, `primary` as a mark or line 3:1, `onPrimary` on `primary` 4.5:1, `primaryText` on `bg` and `tint` 4.5:1. An automated test checks all six palettes against these, and fails the build if a pair drops below. *(Sprint 7: all eight, with the mark rule, THEME-15.)*
- **THEME-6. Applying.** A theme or mode change applies at once with a 220 ms cross-fade (ANIM-5). The status bar and navigation bar icon brightness follow the mode. **PROPOSED:** the navigation bar colour follows `bg`.
- **THEME-7. Settings.** Settings has an Appearance card at the top with **Theme** (three cards, as in screen 87) and **Mode** (a Light, Dark, System switch). It reuses the first-run components. Not wireframed (see `SCREENS_SPRINT6.md`). *(Sprint 7: the compact card, THEME-13.)*
- **THEME-8. Persistence.** `themeId` (`cobalt`, `blush`, `forest`; *sprint 7:* `neon`) and `modeSetting` (`light`, `dark`, `system`) are stored on the phone, per install. They are not in the backup file.
- **THEME-9. What is themed.** Every screen, sheet and dialog, the menu, the first-run screens, charts, the streak sheet, the hints, the page bar and the pill. **Not themed:** the mock ad creative and its badge (a neutral placeholder), and the app icon (ICON-1).
- **THEME-10. The perfect streak.** The ring, sparkles and star use `primary` in dark palettes and `primaryText` in light ones (FIX-39d).
- **THEME-11. Both looks.** Themes and ads combine. Home, Log, Exercises, Settings and the menu are tested in all six palettes with ads on and off (LOOK-4 from sprint 5). *(Sprint 7: eight, LOOK-6.)*
- **THEME-12. Generalised rule.** The sprint 3 rule D26 (lime only for fills, a deeper colour for lines) and LIGHT-1 and LIGHT-2 become this: every palette defines `primary`, `onPrimary` and `primaryText`, and screens use the right role. There is no per-colour rule.

### Compact picker and Neon (sprint 7, N55, N56, D133, D134)

- **FIX-55.** The Settings Appearance card takes too much space. Replace it with the compact version: THEME-13.
- **FIX-56.** Add the original neon look as a fourth theme: THEME-14 to THEME-16.
- **THEME-13. The compact picker.** Settings > Appearance is **one card** (screens 100, 101). It has a **Theme** row (the title, and the selected theme's name at the right) with **four tiles in a row**: each a swatch 44 dp tall showing a light half and a dark half, and the theme name below at 12 sp. The selected tile has a 2 dp ring in `primaryText` and a check badge (18 dp) in `primary` with `onPrimary`. Then a divider, then the **Mode** row with the Light, Dark, System switch (44 dp tall, selected in `primary`), and "Follows your phone" at the right when System is selected. The card is about 245 dp tall. The mood lines are not shown in Settings. Behaviour is as in sprint 6: the screen recolours at once with the 220 ms cross-fade, and the icon changes when the user leaves the Theme choice (ICON-5). This amends THEME-7. The first-run step keeps the larger cards (RUN-10) and now has four.
- **THEME-14. Neon.** The fourth theme is **Neon**, the original look. Order: Cobalt (default), Blush, Forest, Neon. Its dark palette is the original (lime `#C8F25C` on `#0E0F11`). Its light palette is in `PALETTES.md`. The mood line in the first-run step is "Bright and bold" (PROPOSED). The first-run step now lists four cards, and the swatch for Neon uses `#59780A` for its light half's marks.
- **THEME-15. Marks in Neon light.** In Neon light, `primary` is a **fill only**: lime has only 1.2 to 1 on the background. Marks, lines and small text there use `primaryText` (`#59780A`). In general: marks use `primary` when it has 3:1 on the background, and `primaryText` otherwise. The contrast test covers all eight palettes and checks this rule (the page bar, outline dots, the ring, links).
- **THEME-16. Eight palettes.** The tests, the Mode migration and the tokens now cover eight palettes. `themeId` gains the value `neon`. A fresh install is still Cobalt and System.

## 31. App icon per theme (sprint 6, D115, D116)

- **ICON-1.** One launcher icon per theme (Cobalt, the default, then Blush and Forest; *sprint 7:* and Neon, ICON-10). It is the **same in light and dark mode**: the icon never changes with Mode.
- **ICON-2.** Each tile is the theme's **dark-mode** `primary` with its dark `onPrimary` glyph: Cobalt `#6C8CFF`, Blush `#E87FA5`, Forest `#6CAC8C` (screen 95). Cobalt is the default. *(Sprint 7: replaced by ICON-9, the light-mode primaries with a white glyph.)*
- **ICON-3.** The design is the existing app icon recoloured. The owner supplies the file, best as a vector or as adaptive-icon layers. Until then the boards show a placeholder glyph. **CHECK** the real icon's structure (flat or layered) and which parts follow the theme. *(Answered in W0: `DECISIONS.md`, section 5.)*
- **ICON-4. Method.** Each icon is an alias of the launcher entry, and exactly one alias is enabled. The main activity has no launcher entry of its own. Switching enables the chosen alias and disables the others with the "don't kill the app" flag. Only icons bundled in the build can be used.
- **ICON-5. When it changes.** The icon changes when the **theme** is confirmed, never for a mode change and never during live preview taps. In the first run, it changes once at the end of the flow. In Settings, it changes when the user leaves the Theme choice. The first switch may close the app on some phones, so save all state first.
- **ICON-6. Notice (PROPOSED copy).** Before the first switch in Settings: "Your home screen icon will change to match. The app may close and the icon can take a moment to update." As far as known, on some launchers an icon placed on the home screen can disappear and must be re-added from the app drawer. Put this in the release notes.
- **ICON-7.** The Play Store listing icon stays one static icon (Cobalt). It cannot follow the theme.
- **ICON-8. PROPOSED:** add a monochrome layer to each adaptive icon, so Android 13 and later can recolour it with the wallpaper. That is separate from the themes.

### Icon colours (sprint 7, N54, D132)

- **FIX-54.** The built icons use the dark-mode colours of the themes. They must use the light-mode primaries: ICON-9, ICON-10.
- **ICON-9. Light-mode primaries.** The icons for Cobalt, Blush and Forest are the light-mode primaries with a **white glyph**: Cobalt `#2457E6`, Blush `#D6336C`, Forest `#1B6B47` (screen 95). The built icons use the dark-mode colours, so this is a fix. Recolour the icon assets already in the repo. The weak case is a very dark wallpaper (Forest about 2.9 to 1, Cobalt about 3.2 to 1), which the owner accepted. The Play listing icon is the Cobalt one.
- **ICON-10. Neon's icon.** Neon keeps the **original icon**: a lime `#C8F25C` tile with a dark glyph, because a white glyph on lime would not read. It is the fourth launcher alias (ICON-4). Rules ICON-1 and ICON-3 to ICON-8 apply to it too.

## 32. Animations (sprint 6, N42, N44, N48, D122 to D124)

- **FIX-44.** Finishing an exercise runs a light streak around the screen edge (ANIM-1). Finishing the last exercise of a routine runs a bigger version (ANIM-2).
- **FIX-48.** The animations in ANIM-5 to ANIM-9 are added, under the shared rules in ANIM-10. The streak pill does not bump (the owner declined it).
- **ANIM-1. Finish exercise.** One light streak runs once, clockwise from the top-left, around the content edge in **800 ms** (ease-in-out): a 3 dp core in the primary colour with a soft glow. A short haptic tick at the start. It stops above the ad strip. Reduced motion: a single 200 ms outline flash. It never blocks input or going back (screen 97).
- **ANIM-2. Finish routine.** Finishing the last exercise of a routine: the same streak, thicker (5 dp), two laps, **1,400 ms**, then a soft edge glow and a check that pops in the middle (scale 1.18 to 1.0 over 300 ms) with the routine name ("Push day done"). A double haptic. It also stops above the ad strip. Reduced motion: the check and name fade in, with no streak (screen 98).
- **ANIM-3. Perfect streak, opening.** The dots fill left to right, 40 ms apart, then the ring pulses once (scale 1.00 to 1.06 and back, 300 ms). Once per opening.
- **ANIM-4. Perfect streak, loop.** Each of the seven sparkles twinkles (size and brightness) on its own rhythm of 1.4 to 2.6 s and drifts in a small loop of up to about 6 dp. The loop runs **only while the sheet is open and visible** and stops when it closes. Reduced motion: still (screen 99).
- **ANIM-5. Theme or mode change.** Colours cross-fade in 220 ms.
- **ANIM-6. New set.** The new row slides in from the right in 220 ms and its numbers tick in 150 ms.
- **ANIM-7. Switches, segments, buttons.** The knob and the highlight slide in 150 ms. Buttons press in to 0.97 over 100 ms.
- **ANIM-8. Page title.** A true cross-fade in 220 ms, replacing the fade out then in.
- **ANIM-9. Row delete.** The row collapses in 220 ms.
- **ANIM-10. Rules.** Three standard durations: 150, 220 and 300 ms (the celebrations are longer). Ease-out for things entering, ease-in-out for loops and the streak. All timings are defined once, in a motion constants file. One shared check for reduced motion (the system "remove animations" setting): no motion, or a simple fade. **Nothing animates in the ad strip.** Loops run only while visible. Animations never block input. Use GPU-friendly properties (transform and opacity). **CHECK** smoothness on a low-end phone (screen 96).
- **ANIM-11** *(sprint 7)*. **The record sheet motion.** The sheet slides up in 300 ms, and the trophy pops (scale 1.15 to 1.0, 300 ms), using the shared motion rules (ANIM-10). Reduced motion: a simple fade.

## 33. Personal records (sprint 7, D135 to D137)

- **PR-1. Record types** (per exercise, finished sets only, never drafts): for a **Reps and weight** exercise, **heaviest weight** (the weight and its reps), **best set volume** (reps × weight) and **estimated one-rep max**. For a **Reps only** exercise, **most reps in one set**. Cardio has no records. *(Sprint 8: timed exercises, PR-15; weight-0 sets, PR-16.)*
- **PR-2. Derived, not stored.** A pure function takes an exercise's finished sets and returns its records and the sets that hold them. No schema change. Edits, deletions and imports stay correct by themselves.
- **PR-3. Comparing.** Compare in **kg**, the stored unit, so display rounding (8 kg reads 17.6 lb) never creates a false record. A tie is not a record. The first-ever session of an exercise is not a record, because nothing was beaten. A back-dated session is compared with all other finished sessions, whatever their dates.
- **PR-4. Estimated one-rep max.** A standard formula (Epley), counting only sets of **12 reps or fewer**. It appears **only in the details sheet** (PR-9) and is never announced as a new record.
- **PR-5. The new-record sheet** (screen 104). When Finish exercise makes a set hold a new **heaviest weight** or **best set volume** (or **most reps**), a sheet appears after the finish animation (and, for the last exercise of a routine, after the routine animation): a trophy in a ring, the title "New record", the exercise and date, and one row per new record with the old value ("was 60 kg × 8") and a chevron. It has **no buttons**: it closes by swiping down, tapping outside or pressing back. Tapping a row opens the details sheet. At most **one sheet per finish**. It does not block navigation: it appears over the screen the app goes to after Finish. It sits above the banner. **PROPOSED:** no setting to switch it off yet.
- **PR-6. The History tab** (screen 105). A compact **Records strip** above the sessions: two columns side by side, "Heaviest" and "Best set volume", each with a trophy, the value and its date (a Reps only exercise shows "Most reps" in one column). It is about 70 dp tall. The set that currently holds a record gets a **RECORD mark** (a 14 dp trophy and the word RECORD, 11 sp bold, in `primaryText`) and its text in `primaryText`. Marks are derived, so they move when a later session beats the record.
- **PR-7. Home** (screen 107). No records card. Set rows in the exercise cards of the latest workout get the same RECORD mark when that set currently holds a record.
- **PR-8. The Records screen** (screen 106, from the Tools tile PR-10). A search field, the chips "All" and "Last 30 days", and one card per exercise that has records, sorted by the newest record: a trophy disc, the name, the best line ("Heaviest 62.5 kg × 8" or "Most reps 12"), the date, and a chevron. A record from the last 7 days gets a NEW tag. Tapping a card opens the details sheet. Hidden exercises are not listed (**PROPOSED**). Empty state (**PROPOSED** copy): "No records yet. Finish an exercise and your bests show up here."
- **PR-9. The details sheet** (screen 109). The exercise name and "Personal records", then one row per record type: **Heaviest weight**, **Best set volume**, **Estimated one-rep max** (with the line "A guide worked out from your best sets of 12 reps or fewer, with a standard formula."), each with its date and "was" value. A Reps only exercise shows **Most reps** only. **No buttons**: each row opens the exercise's History tab at the session that set the record (scrolled to it, with the set highlighted for a moment), and the sheet closes by swiping down, tapping outside or pressing back. The History tab must be able to reach an old session that is not among the most recent ones.
- **PR-10. The Tools tile** (screen 108). Tools has a sixth tile, **Records** ("Personal bests"), between Statistics and History. It fills the empty cell, so the order is Calendar, Weight, Statistics, Records, History, Import / Export.
- **PR-11. Units.** Records are shown in the exercise's own unit (kg or lb), with the same rounding rules as elsewhere.
- **PR-12. Backups.** Nothing is stored for records. After an import they are simply derived again.
- **PR-13. Performance.** Compute per exercise on demand and cache the result until that exercise's sessions change.
- **PR-14. Looks.** The trophy and marks use `primary` in dark palettes and `primaryText` in light ones. The sheets sit above the banner and keep 24 dp of bottom padding. Every control has a TalkBack label (the rows, the marks, the tile).

### Timed exercises and volume (sprint 8, D149)

- **PR-15. Longest hold.** A **Time only** exercise has the record type **Longest hold** (in the place of Most reps). A **Time and weight** exercise has **Longest hold** and **Heaviest weight**. The new-record sheet, the Records strip, the RECORD mark, the Records screen and the details sheet handle it like the others. Ties and the first session are not records. No separate "New best" cue on the stopwatch result view. decided
- **PR-16. A set with weight 0 is no weight record.** A set whose weight is 0 or missing (for example early sets of an exercise that had weight turned on later) can never be a **Heaviest weight**, **Best set volume** or **estimated one-rep max** record. decided
- **PR-17. Volume skips time sets.** Volume and "kg lifted" totals (Home stats, Calendar, Statistics, the History header) **skip** sets that are timed. Time and weight sets do not add to kg lifted. decided

## 34. Streak reminders (sprint 7, D138 to D140)

- **REM-1. One reminder.** Only the **streak saver**. There is no weekly schedule.
- **REM-2. The Settings card** (screens 110, 112). A REMINDERS card (after the Units and training card, **PROPOSED** position) with one row: the title "Streak saver", the line "A reminder 3 days and 1 day before your streak would end, if you haven't trained that week.", and a switch. It is **off by default**. There are no schedule rows, because the times are fixed.
- **REM-3. When.** At **18:00** local time, on the day 3 days before and the day 1 day before the last day of the week. For a week that starts on Monday that is Thursday and Saturday. For a week that starts on Sunday it is Wednesday and Friday. The time is fixed (**PROPOSED**).
- **REM-4. Conditions.** Send only if the user has **no finished workout** (strength or cardio) in the current week **and** the streak counted up to last week is **2 weeks or more**. Training on any day cancels the rest of the week's reminders.
- **REM-5. The texts** (screen 113). The first: "Your N-week streak is at risk" / "No workout yet this week. Train by Sunday to keep it going." The second: "Your streak ends tomorrow night" / "One workout keeps all N weeks. Even a short one counts." N is the real streak, and "Sunday" is the real last day of the user's week. **PROPOSED** copy.
- **REM-6. Channel.** A separate notification channel, "Streak reminders", so the user can mute it in Android. The rest timer keeps its own.
- **REM-7. Permission** (screens 111, 112). Turning the switch on first shows the question "Allow reminders?" ("To remind you before a streak ends, Workout Tracker needs permission to show notifications. You can turn reminders off any time."). **Continue** opens Android's own prompt (Android 13 and later). **Not now** leaves the switch off. If notifications are refused, the switch is disabled and the card says "Notifications are off for Workout Tracker. Turn them on in Android settings to use reminders." with a button "Open Android settings". **CHECK** how the app already handles notification permission for the rest timer, and reuse it. *(Answered in X0: `DECISIONS.md`, section 5.)*
- **REM-8. No exact alarms.** Do **not** use the exact-alarm permission. Inexact scheduling is fine: a delay of a few minutes does not matter. **CHECK** the notifications package in use. *(Answered in X0: `DECISIONS.md`, section 5.)*
- **REM-9. Scheduling horizon.** Plan the next 14 days. Re-plan when the app opens, when a workout is finished, when the switch or the week start changes, and when the time zone changes. A phone restart may drop scheduled notifications until the app next opens (**CHECK** whether a restart receiver is already present; add one only if it needs no new permission). *(Answered in X0: `DECISIONS.md`, section 5.)*
- **REM-10. A pure function** decides what to schedule: (now, week start, last workout date, streak) returns a list of notifications. Unit-test it across time zones, daylight saving changes and both week starts.
- **REM-11. Storage.** A per-install setting `streakReminders` (default false). It is not part of the backup.
- **REM-12. Not built.** The weekly schedule, a reminder time setting, and a Home hint inviting users to turn reminders on.

## 35. Unusual values (sprint 8, D145 to D148)

The app warns when a value looks like a typo (620 kg instead of 62.0, a 180-minute walk). The warning is a hint, never a block. Boards 114 to 127.

- **WARN-1. Always on, inline, no setting.** There is no switch. The check runs for: the weight and the reps on the exercise Log (reps only for Reps only exercises, see WARN-5), the set time of a timed exercise, the total duration of a cardio session, the body weight entry, and the same fields in Edit session and Edit cardio session. It does **not** check other body measurements (body fat, muscle mass, water, waist, chest, custom). decided
- **WARN-2. How the warning looks.** The warned field card gets a coral outline and coral value. A warning line sits **above** the button, in coral on the coral tint, with the copy below. The button keeps working and its label changes: **Add anyway** (set), **Finish anyway** (cardio Log without a sheet), **Save anyway** (body weight, Edit session, the totals sheet). While warned, the button is **outlined** in coral, not filled. When the value changes back to a normal one, the line disappears and the normal filled button returns. There is no dialog and nothing is blocked. decided
  - Weight too high: "That’s far above your usual 60 kg. Check the weight." (board 114)
  - Weight too low: "That’s far below your usual 60 kg. Check the weight." (board 116)
  - Reps too high (Reps only): "That’s far above your usual 12 reps. Check the reps." (board 115)
  - Cardio duration: "That’s far above your usual 30 min. Check the duration." (board 117)
  - Body weight: "That’s far above your usual 72 kg. Check the weight." (board 118)
  - Edit session: "Set 3 is far above your usual 60 kg. Check the weight." (board 119)
  - Cardio totals: "The total is far above your usual 13 min. Check the intervals." (board 159)
  - "Far below" is used in the same sentence shape for low values. The number is the reference value (WARN-4) in the exercise's unit, rounded for reading.
- **WARN-3. Colour.** A muted coral that is **the same in all four themes**: dark mode `#D9847C`, light mode `#B03A32`. The tint behind the warning line is the page background mixed 12% with the coral in dark mode, and the surface mixed 10% with the coral in light mode (dark tint about `#231719` on Cobalt dark). The coral is a warning colour, separate from the theme `primary`. Boards 120 to 127 show it in all eight palettes. Add `warning` and `warningTint` roles to the tokens, with a contrast test: the coral on the page background and on the tint must have at least 4.5 to 1 for the line text and 3 to 1 for the outline. If a pair fails, change the coral value slightly and say so. decided
- **WARN-4. The reference.** For an exercise, the reference is the **median of the heaviest set** (for Reps only: the set with the most reps; for a timed exercise: the longest hold) of the **last 5 finished sessions**. At least **3 finished sessions** are needed: with fewer, nothing is checked. Drafts, hidden sessions and the session being edited are ignored. Compare in kg for weights. For cardio, the reference is the median **total duration** of the last 5 finished sessions of that activity, again with at least 3. For body weight, see WARN-6. decided
- **WARN-5. The thresholds.** All "about" values are fixed in code, in one place, and covered by unit tests. decided
  - **Too high:** the entered value is above about **2 times the highest** value among those last 5 sessions.
  - **Too low:** the entered value is below about **0.2 times the median** (a fifth).
  - **Cardio duration and time-set duration:** too high above **2.5 times the longest** of the last 5; too low below **0.2 times the median**.
  - Weighted exercises check the **weight**; Reps only exercises check the **reps**; Reps and weight exercises do not check reps. A timed exercise with a weight checks the time and the weight separately; each one that is unusual shows its own line (the time first).
  - A new exercise, or an exercise with fewer than 3 finished sessions, is never warned.
- **WARN-6. Body weight.** Reference: the median of the last 5 entries, at least 3 entries. **PROPOSED:** warn when the entry is more than **30% above or below** that median (72 kg: above 93.6 kg or below 50.4 kg). The owner did not give numbers for this one; build it as written and list it.
- **WARN-7. Cardio is checked once.** Cardio sessions are checked **once, on the total duration, when the user taps Finish session** (not on each interval). If the activity has whole-session fields, the **totals sheet** (INT-5) opens, and the warning line and **Save anyway** sit in the sheet (board 159). If it has none and the sheet is skipped, the warning line and **Finish anyway** sit on the Log, above the button (board 117). An unusual single interval is not warned. decided
- **WARN-8. Edit screens warn too.** Edit session (board 119) and Edit cardio session (board 162) run the same checks on the edited values, with the warning line above the button and **Save anyway**. Several rows can be unusual: show one line for the **first** unusual row and name the set ("Set 3 is far above ...", WARN-2). decided
- **WARN-9. What is not built.** No setting to turn it off or tune it. No check on the stopwatch result view (the Add buttons there save a time the user just held). No check on other measurements. No sound or haptic for the warning. decided
- **WARN-10. Units.** Weights are compared in kg after conversion, so the unit switch (kg, lb) and a per-exercise unit never produce a false warning. The sentence shows the value in the unit the user sees. decided

## 36. The typed-time pop-up (sprint 8, D155)

One shared pop-up for typing a time, used wherever a time is entered with a number. Boards 137, 151 to 154.

- **POP-1. Look and size.** A dialog with a title, one line of explanation, two number fields (**min** and **sec**, number keyboard, each with its label), then **Cancel** and **Save** side by side, each **full half width, 54 dp tall, radius 16**. **Cancel is outlined, Save is filled**, so it matches the app's other dialogs. It sits above the keyboard and above the banner, and closes by Cancel, tap outside or back. It is one shared component. decided
- **POP-2. Fields.** Minutes and seconds are whole numbers. An empty field counts as 0. Seconds above 59 carry into the minutes when saved. **PROPOSED:** the largest value is 59:59 for a Time goal and for a rest time, and 999 minutes for a cardio duration (see POP-5).
- **POP-3. Time goal (timed exercises).** Tapping the value on the Time card opens it (TIME-4). Title "Time", note "Used as the stopwatch target. 0:00 means no target." decided
- **POP-4. Rest timer.** The number on the rest timer (Log and routine run) is tappable, with a **44 dp** tap area. Title "Rest time". Typing sets **this exercise's own rest time**, exactly as the −/+ buttons do. When the timer is **running**, it also sets the time left now ("The timer is running: this sets the time left, and this exercise's rest time."). **0:00 means no rest.** The Edit exercise page's Rest time row opens the same pop-up (board 154), with the note "This exercise’s rest time. Use default rest time resets it." The existing "Use default rest time" reset stays. This changes the rest timer's display from read-only to tappable. decided
- **POP-5. Cardio Duration.** The Duration card on the cardio Log (board 153) opens it, titled "Duration", with the note "Minutes can go above 59." decided

## 37. Timed exercises (sprint 8, D149 to D153)

*In this section, TIME-n means sprint 8's rule, not section 3's (Q88). Elsewhere it is cited as "TIME-n (sprint 8)".*

A timed exercise counts how long you hold (plank, dead hang, wall sit). Boards 133 to 150.

- **TIME-1. Two choices, not three types.** An exercise has **Count** (**Reps** or **Time**) and a **Use weight** switch. Together they give four kinds: Reps and weight, Reps only, Time only, Time and weight. Cardio is separate. **Count is fixed when the exercise is created.** On Edit exercise it shows with a **lock icon** and the line "Fixed once the exercise exists, because its sets depend on it. To count differently, create a new exercise." **Use weight can be changed at any time.** On New exercise the defaults are **Count = Reps and Use weight on**. Boards 145 to 150. decided
- **TIME-2. Existing exercises.** Every exercise that exists now becomes **Count = Reps**. Those with a weight keep **Use weight on**, bodyweight (Reps only) ones get **Use weight off**. Nothing is rewritten. **CHECK** how Bodyweight is stored today (a flag, or a missing weight) and map it to Use weight.
- **TIME-3. Switching weight on or off.** decided
  - Turning weight **off** only **hides** the weight field and the weights in the lists. Saved weights are kept, and turning it on again shows them ("Turning it off hides the weight. Weights you saved are kept.").
  - Turning weight **on** for an exercise with older sets without a weight: those sets are read as **0** in the exercise's unit when weight is on. History keeps showing them as "8 reps" (no "× 0 kg"). The **Graph** shows those early sessions at 0 and then rises. The Edit exercise hint says: "Earlier sets count as 0 kg. They still read as reps only in History, and the Graph starts at 0 kg."
  - Old sets are **never rewritten**.
  - The weight unit rows (Settings, kg, lb) show when weight is on.
- **TIME-4. The Time card.** A timed exercise's Log has a **Time** card in the place of the Reps card, with the same look: the value as m:ss, **−/+ in 5 second steps**, and tapping the value opens the typed-time pop-up (POP-3). **The value is the goal.** 0:00 means **no goal**, and the card shows "No target". For Time and weight, the **Time** and **Weight** cards sit side by side (board 134), the Weight card as for any weighted exercise. **Add set** saves a set with the card's time. The new set shows as "0:45" (Time only) or "0:45 × 10 kg" (with weight). A timed set has no reps. **PROPOSED:** a new timed exercise starts at a goal of 1:00 and then follows the last set's goal, as the Reps card follows the last reps. decided
- **TIME-5. Start.** A small **outlined play button** sits in the corner of the Time card (boards 133, 134). Tapping it starts the stopwatch (TIME-6). While a hold runs, the card shows the elapsed time and "of 1:00" (board 135), and the play button is replaced by the running state. decided *(Sprint 9: a 3 second lead-in comes first, TIME-15.)*
- **TIME-6. The full-screen stopwatch.** Start opens a **full-screen overlay**: the exercise name and "Set 4" (and the weight for weighted ones, "Set 4 · 10 kg"), a big time counting **up** inside a **progress ring**, "of 1:00" under it, "Last set 0:50", one big **Stop** button, and a **minimize** chevron that returns to the Log while the hold keeps running. **No banner ad** on this screen, and the **screen stays awake** while it is open. The ring fills clockwise to the goal. **Past the goal**, a white arc continues around the ring and the time shows "+0:02" with "Goal reached" (board 140). Boards 139, 140. decided
- **TIME-7. Sounds at the goal.** A short beep each second in the **last 3 seconds** before the goal. At the goal, the sound and the notification (TIME-12) come **immediately**, with the **same channel, sound and vibration as the rest timer** and **no grace period**. The clock keeps counting in overtime ("Goal reached · +0:02"). Respect the phone's silent and vibrate modes as the rest timer does. decided
- **TIME-8. The result view.** Tapping **Stop** opens the result view (boards 141 to 143): "YOU HELD", the held time, and "Goal 1:00 · +0:02". Below, two buttons: **Add goal** ("Add 1:00" with "your goal") and **Add held** ("Add 1:02" with "what you held"). **Exactly one is filled** (the suggested one), the other is outlined. Which one is filled: decided
  - **The goal is filled** when the overtime is within a threshold that depends on the goal: goal under 30 s: **2 s**; goal 30 s to 60 s: **3 s**; goal over 60 s: **5 s**. Board 141 (1:02 on a 1:00 goal).
  - **Otherwise the held time is filled** (board 142, 1:07 on a 1:00 goal).
  - **No silent rounding.** The saved value is always exactly the number on the button the user taps.
  - A **Discard** link below drops the hold without saving.
  - **Stopped before the goal** (board 143, "Goal 1:00 · 0:32 short"): only one button, **Add 0:28** (what you held). The card returns to the goal afterwards.
- **TIME-9. No goal.** With the goal at 0:00 the stopwatch counts up with "No target", the ring is **one minute that restarts**, and there is **no sound** and **no choice** at Stop: the result view has only "Add 0:41" (what you held) and Discard. Board 144. decided
- **TIME-10. After Add.** **Add** saves the set (with the weight card's value for weighted exercises), **starts the rest timer** (unless the exercise's rest time is 0:00, TIMER-1 applies), closes the overlay and returns to the Log with the new set in THIS SESSION. The Time card goes back to the goal. decided
- **TIME-11. Rest timer and a hold.** **Starting a hold cancels a running rest timer** (the timer goes to idle). A hold never runs together with the rest timer. decided
- **TIME-12. Notifications.** While a hold runs, an **ongoing notification that cannot be swiped away** shows a chronometer: "Plank 0:32 of 1:00" with a **Stop** action. **PROPOSED:** the Stop action stops the hold and opens the app on the result view. At the goal, a **second notification with sound** shows "Plank: goal reached 1:00", "Keep holding or tap Stop". Both disappear on Stop, Add or Discard. They use the rest timer's channel. Board 138. **CHECK** what the app's notification code supports (a foreground service or not, chronometer, channel, sound, the keep-awake call) and what permission it needs (PRIV-8).
- **TIME-13. Timestamps.** The hold is based on **start and end timestamps** from the injected Clock, never a counter, so it survives the screen locking and the app going to the background. **PROPOSED:** the start timestamp of a running hold is stored, so if the app is killed during a hold, reopening it shows the overlay again with the correct time.
- **TIME-14. Lists, History and the Graph.** In THIS SESSION and in History a time set reads "0:45" or "0:45 × 10 kg", and a History card's header counts sets ("3 sets") and **PROPOSED** the total time ("3 sets · 2:15"). History keeps showing earlier sets of an exercise that had weight turned on as "8 reps". The **Graph** of a Time only exercise plots the **longest hold per session**, and for Time and weight the same metrics as a weighted exercise plus the longest hold. **CHECK** how the Graph chooses its metric today. A timed set has no reps, so nothing counts it in the reps totals.

### The lead-in (sprint 9, D180)

- **TIME-15. Three seconds to get ready.** Tapping the play button on the Time card opens the stopwatch with a **3 second countdown**, and then the hold starts at 0:00. Fixed: **no setting**. For every timed exercise, with a weight, without a goal and inside a superset. **Not** for the rest timer or cardio. decided
- **TIME-16. The screen.** Boards 181, 182. The big number 3, 2, 1 inside the ring, "Get ready" under it, the ring in **muted** draining clockwise over the 3 seconds, then "of 1:00" (or "No target") and "Last set 0:50". A quiet link **Start now** starts at once. The bottom button is an outlined **Cancel**. No banner, and the screen stays awake (TIME-6). With reduced motion the ring steps once per second. decided
- **TIME-17. Sounds.** One short beep on 3, 2 and 1 (the existing beep), and a **longer beep** when the hold starts. The longer one needs a new bundled sound, self-made like the others (**CHECK** the audio licence note). They follow the phone's silent and vibrate modes as the goal beeps do. decided
- **TIME-18. Cancel** closes the stopwatch, saves nothing and shows no result view. The rest timer was already cancelled by the play button (TIME-11) and does not come back. The system back button minimizes, as during a hold (**CHECK** today's behaviour and keep it). decided
- **TIME-19. Minimized.** The Time card shows the countdown number and "Starting in 3… · of 1:00", and its corner button is a cancel cross in place of the stop square. Board 183. decided
- **TIME-20. The real start counts.** The hold's start timestamp is the **end of the countdown**, so the held time, the goal, the goal sound and the notification all count from there. The ongoing notification appears at the real start, not before. The countdown is derived from timestamps through the Clock (TIME-13): it goes on when the app is in the background or was closed. decided

## 38. Cardio intervals (sprint 8, D156 to D159)

A cardio session is a list of intervals, like an exercise is a list of sets. Use case: on the Stairmaster, 1 minute at level 6, 2 at 8, then 10 at 10. Boards 155 to 163.

- **INT-1. A session holds intervals.** A cardio session has a list of **intervals**, each with a duration and the activity's per-interval values, plus **whole-session values** entered once at the end. decided
- **INT-2. The Log.** The cardio Log looks like the exercise Log: a card for **Duration** and a card for each **per-interval field** (Level, Speed, Incline, and custom fields that count per interval), an **Add interval** button with the date button next to it (as for exercises), and below it THIS SESSION with "N intervals · total duration" (boards 155 to 157). Whole-session fields (INT-6) are **not** on the Log. decided
- **INT-3. The list.** Each added interval is a row such as "01:00 · Level 6" with a **pencil** and a **×**. The pencil loads the interval into the cards and the button becomes **Save interval N**. × removes it. The next interval is **prefilled from the last added one** (the first one from the last interval of the previous session, as the cards prefill today). An empty list says: "No intervals yet. Add one for each speed or level you do. Finish session with nothing added saves the values above as one interval." decided
- **INT-4. Finish session.** With an **empty list**, Finish saves the **current card values as one interval**. With a **list**, values left in the cards and not added are **ignored** (decision 2A). A session with no intervals and no values cannot be finished (as today). decided
- **INT-5. The whole-session sheet.** After Finish, if the activity has whole-session fields, a sheet **"Whole session"** opens: "3 intervals · 13:00 total", then a field for each (Calories, Floors, Distance, Heart rate ...), "Optional. Leave a field empty to skip it.", **Cancel** (back to the Log, nothing saved) and **Save session**. An empty field stays empty. If the activity has no whole-session fields, the sheet is skipped. The WARN-7 warning sits in this sheet. Boards 158, 159. decided
- **INT-6. Which fields count how.** decided
  - **Whole session:** the presets **Distance**, **Calories** and **Heart rate** (the session average).
  - **Per interval:** **Duration**, **Speed**, **Incline** and **Level**.
  - **Custom fields** get a choice **"Per interval | Whole session"** in the field editor (board 163), default per interval, with the text "Per interval: you enter it for every interval. Whole session: you enter it once, when you finish. Saved sessions keep what you entered."
  - Changing a field's scope later does **not** rewrite saved sessions.
- **INT-7. History.** One card per session (boards 160, 161). **Duration, Distance and Calories** show **totals**. **Speed, Incline and Level** show the **duration-weighted average** with "avg" ("9.4 avg"). Heart rate shows the entered average. A row **Intervals** (44 dp) opens the interval list (rows "01:00 · Level 6"). **Old sessions and sessions with one interval show no Intervals row.** decided
- **INT-8. Graph.** The Graph plots the same numbers as the History card (totals and averages per session). decided
- **INT-9. Edit cardio session.** The edit screen (board 162) lists the intervals as rows with Duration and each per-interval field, a **+ Add interval** row, then a WHOLE SESSION group with its fields, **Save changes** and **Delete session**. The unusual-value check runs (WARN-8). decided
- **INT-10. Drafts.** A cardio session that was started but not finished is a **draft**, with the intervals added so far, handled by the same draft rules as an unfinished exercise (expiry, the Unfinished screen). **CHECK** how a cardio draft is stored today.
- **INT-11. No rest timer.** Cardio has no rest timer and never starts one. decided
- **INT-12. Old sessions.** A session saved before this sprint reads as **one interval** with its existing values, and its Distance, Calories and so on count as whole-session values. Nothing is rewritten. Export and import: **CHECK**, see `DATA_MODEL_V8.md`. decided

## 39. Supersets (sprint 8, D160 to D163)

Two or more exercises done back to back, one set each, then repeated (bench press, then pull-ups, then bench press again). The app calls it a **Superset** for any group of 2 to 4. Routines only. Boards 164 to 169.

- **SSET-1. Rules of a group.** Only in **routines**. A group is **2 to 4 neighbouring exercises**. **Cardio can't be linked.** A routine can have several groups. An exercise belongs to at most one group. decided
- **SSET-2. Edit routine.** Between each two neighbouring strength or timed exercises sits a **link icon** with a **44 dp** tap area (boards 164, 169). **Unlinked:** a quiet small icon (14 dp, a muted blue-grey that is clearly weaker than the text), so nothing looks pressed. **Linked:** a filled blue link, the neighbouring rows joined by a "SUPERSET" label and a joined outline. Under the list: "Tap the link between two exercises to do them back to back as a superset. Up to 4 in a group. Cardio can’t be linked." The link is disabled when the group would have more than 4 or when a neighbour is cardio. **Dragging an exercise out of a group breaks its link.** Removing an exercise from a group of two dissolves the group. decided
- **SSET-3. The routine in progress.** A group shows as **one outlined block** with the label **SUPERSET · NEXT UP** when it is the next to do (board 165). Each exercise inside keeps its own **Swap** and **Skip**. The progress still counts **exercises** ("0 of 4 done"). Tapping the block opens the combined Log (SSET-4). decided
- **SSET-4. The combined Log.** The page title is **Superset**. In the place of the Log, History and Graph tabs a **switcher** of the member exercises (chips: "Bench Press", "Pull-Up") is shown, and **"Round N"** with the note "Rest starts after Pull-Up". Below, the cards of the selected exercise (Reps and Weight, a Time card for a timed member, with its stopwatch), Add set, and THIS SESSION **grouped by round** ("ROUND 1": each member's set in order, "Up next" for the one still to do). The footer button is **Finish superset**. Boards 166, 167. decided
- **SSET-5. Auto-advance.** **Add set** saves the set for the selected exercise and **moves the switcher to the next exercise** of the group. After the last one a new round starts. The user can tap the switcher at any time. **Uneven rounds are allowed:** an exercise can have more sets than another, and Finish superset does not require equal counts. decided
- **SSET-6. The rest timer.** It starts only **after the last exercise of a round**, never between members. Its length is the **longest rest time among the members** (each member's own rest time as set in POP-4 or its default). TIMER-1 still applies: a running timer is not restarted. A timed member's hold cancels a running rest timer as in TIME-11. decided
- **SSET-7. Finish superset.** It finishes **all members at once**, each as a normal finished exercise (the draft rules, the finish animation once, the records sheet once with all records of the group). **Timed exercises are allowed** in a group, and a finished hold counts as a set. An exercise with no sets in the group is finished as skipped, not saved. decided
- **SSET-8. History, Graph, records and Calendar** are **unchanged**: each member has its own sessions and sets. A History card of a member shows a small tag **"Superset with Pull-Up"** (with 3 or more: "Superset with Pull-Up, Row"), derived from a shared key stored with the member sessions (`DATA_MODEL_V8.md`). Board 168. decided
- **SSET-9. Unusual values and drafts.** The WARN checks run per member exercise on the combined Log. If a superset is left unfinished, **each member stays a draft** by the normal rules, and reopening a draft member opens its normal Log. **PROPOSED:** the pencil on a finished group (RUN-13) reopens **all members** as drafts and opens the combined Log.
- **SSET-10. Not built.** Supersets outside routines (started ad hoc from Exercises), cardio in a group, circuits with a timed rest between exercises, and a separate tag in Calendar. decided

## 40. Rate a finished routine (sprint 9, D171 to D176)

- **RATE-1. When the page appears.** After **Finish workout** (and its dialog, if it shows one) the app opens the **rating page** instead of going to Home. Only when that finish recorded a completion. decided
  - The order around it does not change: the routine animation (ANIM-2) plays when the last exercise is finished, the new-record sheet follows it (PR-5), and Finish workout is tapped after that. The rating page never appears over either of them.
  - **Not shown:** after "Finish it and start" (ROUT-4), after a run that expired by itself (ROUT-10), after Discard workout, for a routine deleted during its run (no completion is recorded), and for exercises done without a routine. An expired run can still be rated on its Finished Routine page.
- **RATE-2. What it shows.** The label ROUTINE FINISHED, the routine's name, date and duration ("Mon, 12 Oct 2026 · 42 min"), "HOW WAS IT?" with **five stars**, the field "Add a note (optional)", and the exercises with their sets, newest first, with RECORD marks as on Home (PR-7). **No** stat cards and **no** effort question. Boards 170, 171. decided
- **RATE-3. The stars.** Always five. Empty ones are outlined, and tapping the fourth fills four. Whole stars only. Tapping another star changes the score. Tapping the star that is already the score clears it (**PROPOSED**). Each star has a 48 dp touch target. The drawn size is in the board. decided
- **RATE-4. Skip and Save.** With nothing entered the only button is **Skip**. Once there is a score **or** a note, **Save** (filled) appears with a quiet **Skip** under it. Both go to Home. Skip stores nothing. A note without a score is allowed. The system back button and the edge swipe act as Skip. If something was entered they ask "Discard changes?" first, with the existing dialog (**PROPOSED**). decided
- **RATE-5. What is stored.** The score (1 to 5, or none) and the note (or none) belong to **that finished run** (`DATA_MODEL_V9.md`), not to the routine: every time the routine is done it has its own. An unrated run is "none", never 0. The note uses the same field and limit as the session note (**CHECK** the limit). decided
- **RATE-6. Asked once.** A run is never asked for a rating twice. Saving a leftover draft later adds the exercise to the run (HOME-1 (sprint 8)), but asks nothing and keeps the rating (HOME-4 (sprint 8)). decided

### The Finished Routine page

- **RATE-7. What it is.** A page for one finished run. It opens from a routine card in the Calendar (CAL-9) and from a routine line on Home (HOME-17). Back returns to where it was opened. It is a detail page: a back arrow, and the edge swipe goes back. decided
- **RATE-8. Content.** Boards 172, 173. decided
  - Header: the routine's name as it was when it was finished.
  - "Mon, 12 Oct 2026 · 17:05 to 17:47 · 42 min": the date, start and finish of the run and its length. An exercise saved late does not change these times.
  - The rating card: YOUR RATING, the stars, "4 / 5", the note, and a **pencil** (44 dp, no text).
  - Four stat cards: exercises, sets, reps, kg lifted, counted as on Home (HOME-3, PR-17).
  - EXERCISES: every finished session of the run, newest first, in the same cards as on Home, with RECORD marks. Cardio and timed exercises show as they do on Home.
- **RATE-9. Not rated yet.** The card shows five empty stars, "Tap a star to rate this workout." and "Add a note", without a pencil. Tapping a star opens the edit state with that score already chosen. "Add a note" opens it with the note field focused (**PROPOSED**). Board 173. decided
- **RATE-10. Editing.** The pencil turns the rating card into an editor: the big stars, **Clear rating**, the note field, and **Cancel** and **Save** at the bottom. The header shows an X in place of the back arrow. Clear rating empties the stars and keeps the note. Leaving with changes asks "Discard changes?" (DISC-1, DISC-2). Saving with no score and no note makes the run unrated again. Board 174. decided
- **RATE-11. Tapping an exercise** on the page opens that exercise's **History** tab (for cardio, the activity's History). decided
- **RATE-12. Which sessions belong to it.** The finished sessions that carry the run's link (HOME-1 (sprint 8)). For an older completion **without** a link, the sessions finished between its start and finish. The sprint 8 migration already linked most old runs, so this is the exception. Drafts never count. Deleted sessions disappear from the page. When the last one is deleted, the run has no card and no line any more, so the page can't be opened. If that happens while the page is open below, going back skips it (**PROPOSED**). decided

### Where the stars show

- **RATE-13. Small stars** (14 dp, five, filled by the score) stand at the right end of the routine's line on Home and on its Calendar card. **An unrated run shows no stars there.** The **note** never shows on Home or in the Calendar. Accessibility label: "Rated 4 out of 5". Boards 175, 176. decided

## 41. Running items on top (sprint 9, D181, D182)

- **LIVE-1. What counts as running.** An exercise with **unfinished sets** (a draft), a cardio activity with an **unfinished session**, an exercise with a **stopwatch running** before its first set, and the routine with the **active run**. Also when it was started yesterday. Only opening an exercise does not count. decided
- **LIVE-2. On top.** Running items come first in **Exercises**, **Cardio** and **Routines**. Several at once: the most recently started first. The rest keep today's order. After finishing or discarding, the item returns to its normal place. The list updates live. Boards 184, 185, 186. decided
- **LIVE-3. How it looks.** The border of the active routine card (1.5 dp, primary; ROUT-2). The text under the name is **"In progress · 2 sets"** in primary, **in place of the category and the last date**. Cardio: "In progress · 12:30" (the time so far). A stopwatch before its first set: "In progress". If it was not started today, the day follows: "In progress · 3 sets · yesterday". The routine card looks as it does today. decided
- **LIVE-4. The right side** still shows the top set (cardio: the duration) of the last **finished** session. decided
- **LIVE-5. Search and the category filter still apply.** A running item that does not match is not shown, and matching ones come first. Hidden exercises stay hidden (EX-5). decided
- **LIVE-6. Only these three lists.** Home, the pickers, the swap sheet, Hidden items and the statistics do not change. Exercises started in a routine move up one by one as they are started, never the whole routine. This is an exception to DRAFT-3 for the order and the text of these lists only. decided

## 42. Out of scope


- **MVP (sprint 1):** cloud sync and accounts; ads and purchases; preset exercises and categories; iOS; localisation beyond English; backup reminders; widgets, wearables, social features. (Routines and cardio, also listed here for the MVP, are in sprint 2; the old-app conversion was done as a separate script.)
- **Sprint 2 (D32):** release readiness, preset exercises and categories, tutorials, Analysis and personal records. Also parked: routine targets (sets, reps, weights per exercise), swiping between main drawer pages, localised date pickers (see `DECISIONS.md` section 6). *(Swiping between main pages is in sprint 3, NAV-11.)*
- **Sprint 3 (D46):** backup safety (a "last backup" indicator or reminder), Analysis and personal records, preset exercises, tutorials, release readiness. Also parked: see `DECISIONS.md` section 6. *(Sprint 4 brings backup reminders, presets, a first-run flow and hints: sections 22 to 25.)*
- **Sprint 4 (D60):** ads, rewarded ads, billing, consent message, a Remove ads entry, release readiness (final name, package id, icon, privacy policy URL, Play listing), translated presets, personal records and Analysis, tappable streak dots. Also parked: see `DECISIONS.md` section 6.
- **Sprint 5 (D87):** real ads (ads software, consent form, ad unit IDs, permissions), the one-time purchase and everything tied to it (the Remove ads sheet, screen 82; Restore purchase; the paid state), Play billing, and the legal and tax steps that real ad revenue needs. Also parked: see `DECISIONS.md` section 6.
- **Sprint 6 (D109):** real ads (ads software, consent form, ad unit IDs, permissions), the one-time purchase, Play billing, and the legal and tax steps they need (sprint 7). Also parked: the Remove ads sheet and Restore purchase, a Remove ads row in Settings, a theme-aware ad creative, per-mode icons, a free colour picker, the streak pill bump, the swipe tuning (FIX-40), tappable streak dots, store graphics and listing (`DECISIONS.md` section 6).
- **Sprint 7 (D126):** real ads (ads software, consent form, ad unit IDs, permissions), the one-time purchase, Play billing, and the legal and tax steps they need (sprint 8). Also parked: the Remove ads sheet and Restore purchase, a Remove ads row in Settings, weekly-schedule reminders, a reminder time setting, milestone badges, the Undo message after Finish, a setting to switch off the record celebration, a records card on Home, the swipe tuning (FIX-40), tappable streak dots, store graphics and listing, translated presets (`DECISIONS.md` section 6).
- **Sprint 8 (D144):** real ads (ads software, consent form, ad unit IDs, permissions), the one-time purchase, Play billing, and the legal and tax steps they need (a later sprint). Also not built: the Remove ads sheet and Restore purchase, weekly-schedule reminders, milestone badges, the Undo message after Finish, store graphics, translated presets, supersets outside routines and a Calendar tag for them (SSET-10), attaching a standalone entry to a routine afterwards (HOME-5 (sprint 8)), a "New best" cue and warnings on the stopwatch result view (PR-15, WARN-9) (`DECISIONS.md` section 6).
- **Sprint 9 (D169):** real ads (any ads SDK, consent, ad unit IDs, permissions), the one-time purchase, Play billing, and the legal and tax steps (a later sprint). Also not built: an effort question, a "Do later" button or dragging in a running routine, a setting for the lead-in, rating statistics. The streak reminders are not touched (D170).
