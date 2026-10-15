# Product spec

This document defines **what the app does**. Every rule has an ID so tests, commits and `DECISIONS.md` can reference it. "MUST" is mandatory; "SHOULD" is the default unless there is a good reason; items marked **[assumption]** were chosen by the spec author and need the owner's confirmation (they are also listed in `DECISIONS.md`).

Visuals are defined by the wireframes and `DESIGN_TOKENS.md`. Screens and states are listed in `SCREENS.md`.

**Sprint 2:** the rules of `docs/sprint2/SPEC_CHANGES.md` are merged into this file (phase S0). A revised rule keeps its ID with a prime (`TIMER-1'`) and says which rule it replaces; new rules continue the numbering. `SPEC_CHANGES.md` stays as the change record. `N#` refers to an item in `docs/TEST_NOTES.md`.

## 1. Glossary

| Term | Meaning |
|---|---|
| **Exercise** | A user-defined movement, e.g. "Bench Press". Has a name, a **type** (`repsWeight`, `repsOnly` or `cardio`), an optional **category**, and a `hidden` flag. Strength exercises may have their own rest time (EX-14) and weight unit (UNIT-10); cardio exercises have a list of tracked metrics (CARD-2). |
| **Category** | A user-defined label for filtering exercises, e.g. "Chest". Optional per exercise. Has a `hidden` flag. |
| **Entry** | One exercise performed once, on a date and time, made of one or more **sets** (strength) or **intervals** (cardio). The UI calls it a **session** on exercise screens. |
| **Set** | One row of a strength entry: reps, and weight for `repsWeight` exercises. |
| **Interval** | One row of a cardio entry: a duration plus a value for each tracked metric (CARD-3). The cardio equivalent of a set. |
| **Routine** | A named, ordered list of exercises, with no targets (ROUT-1). |
| **Run** | The active workout started from a routine: a checklist of its exercises that can be skipped, swapped or extended (ROUT-4 to ROUT-15). At most one at a time; never exported. |
| **Workout** | A **derived** group of finished entries close together in time (section 10). Never stored. |
| **Draft** | An entry that has sets but has not been finished yet. |
| **Finished** | An entry the user completed with "Finish exercise" (or "Save as finished" from a draft). |
| **Body measurement** | A dated record of body weight, body fat % and optional extras (section 12). |

## 2. Units

- **UNIT-1** Weights are stored as kilograms (`double`) everywhere, always.
- **UNIT-2'** *(sprint 2, replaces UNIT-2)* The default unit is **kg** for everyone (D18); it is no longer guessed from the device region. Settings > Units > Weight sets the **default unit**.
- **UNIT-3** Conversion uses exactly `1 lb = 0.45359237 kg`.
- **UNIT-4** Display rounding: round to 2 decimals (half up) and strip trailing zeros, e.g. `88`, `112.5`, `63.55`. Totals (such as "lb lifted") are rounded to a whole number and use locale thousands separators.
- **UNIT-5** Input: the user can type decimals with `.` or `,`, at most 2 decimal places; reps are integers; negatives are rejected; weight MAY be `0` (bodyweight); sanity maximum 9999. Invalid input shows an inline error and blocks the action.
- **UNIT-6'** *(sprint 2, replaces UNIT-6)* Changing the Settings unit or an exercise's unit changes only how values are displayed and entered; no stored kg value is modified. A 24 kg set on an exercise switched to lb shows as `52.91 lb`.
- **UNIT-7** Round-trip stability: a value typed as `88` in lb MUST display as `88` after storage and reload (guaranteed by UNIT-4).
- **UNIT-8** Length measurements (waist, chest) are stored in centimetres and shown in cm when the weight unit is `kg`, inches when it is `lb`. **[assumption]**
- **UNIT-9** Volume of a set is `reps x weightKg`, computed in kg and converted for display. Sets without a weight contribute nothing to volume.
- **UNIT-10** *(sprint 2, N4)* An exercise has an optional **weight unit**: `kg`, `lb`, or `null` (follow the Settings unit; default). New exercise (wireframe 4) and Edit exercise (wireframe 26) have a "Weight unit" control with three options: "Settings (kg)" (label shows the current Settings unit), "kg", "lb". Not shown for cardio exercises.
- **UNIT-11** *(sprint 2)* An exercise's **effective unit** is its own unit, else the Settings unit. It is used for everything that shows or accepts that exercise's weights: Log steppers and typed input, set rows (Log, History, Edit session, Home cards, Unfinished sheet), the Exercises list top set, the Graph (axis and values, including Max weight and Volume), and the lines for that exercise in the share text.
- **UNIT-12** *(sprint 2)* **Totals across exercises** (Home "lifted" tile, total line in the share text, Calendar day card if it shows weights) use the **Settings unit**; each set is converted from kg. **Body weight** (Tools > Weight) follows the Settings unit. **[assumption]**
- UNIT-4 (display rounding) and UNIT-5 (input rules) apply in the effective unit.

## 3. Time

- **TIME-1** An instant (entry time, measurement time) is stored as UTC epoch milliseconds **plus** `utcOffsetMinutes`, the offset of the user's local zone at that moment.
- **TIME-2** Display wall-clock time is `instant + storedOffset`. Travelling or changing time zones later MUST NOT change how past entries read.
- **TIME-3** The **local date** of an entry is the date part of its stored wall-clock time. It is used for the calendar, "today"/"yesterday" labels and day filters.
- **TIME-4** When the user edits the date/time chips they pick a wall-clock time; the app converts it using the device's zone rules for that date to produce the instant and offset.
- **TIME-5** Future date-times cannot be chosen when logging.
- **TIME-6** All "now" comes from an injectable `Clock`.
- **TIME-7** Date and time formats follow the device locale (`intl`). The `dd/MM/yyyy` in the wireframes is only sample formatting.

## 4. Exercises and categories

- **EX-1** Creating an exercise requires a name (trimmed, 1 to 60 characters) and a type (default `repsWeight`). Category is optional.
- **EX-2** Exercise names are unique, case-insensitively, across **all** exercises including hidden ones. If the clash is with a hidden exercise, the error says so and points to Settings > Hidden items.
- **EX-3** An exercise's **type cannot change** after creation.
- **EX-4** The name and category can be edited at any time. Renaming applies everywhere (history, Home, calendar) because entries reference the exercise by id.
- **EX-5** **Hide** sets `hidden = true`. Hidden exercises are excluded from the Exercises list, search and every picker. Their entries remain in History, Calendar, Home and graphs under the exercise's name.
- **EX-6** **Restore** (Settings > Hidden items) sets `hidden = false`; the exercise reappears with all its history.
- **EX-7** There is **no delete** for exercises or categories.
- **EX-8** Exercises list: sorted by most recent finished entry (newest first); never-logged exercises come last, sorted by name. Each row shows: name; category name (omitted if none or if the category is hidden) and a relative "last completed" label; and the **top set** of the most recent finished entry (`reps x weight unit`; for `repsOnly` the highest reps, e.g. `12 reps`). Never logged: no top set. *(Sprint 2: the top set is shown in the exercise's effective unit, UNIT-11; cardio rows follow CARD-11.)*
- **EX-9** Filtering: a search box (case-insensitive substring on name) and category chips ("All" plus visible categories alphabetically). They combine with AND.
- **EX-10** Category names are unique case-insensitively (1 to 40 characters), across all categories including hidden.
- **EX-11** Hiding a category keeps each exercise's `categoryId`. While hidden, its exercises behave as having no category (not shown in chips; shown without a category label). Restoring the category re-links them automatically. **[assumption]**
- **EX-12** Hiding an exercise that has a draft is allowed; the draft is unaffected.
- **EX-13** Categories screen: a 2-column grid of visible categories with an exercise count (visible exercises only) and an edit button; a dashed "New category" tile at the end.
- **EX-14** *(sprint 2, N3)* An exercise has an optional **rest time** (seconds, 15 to 600). `null` means "use the Settings default". A new exercise starts with `null`.
  - Edit exercise (wireframe 26) has a **Rest time** row: current value (or "Default"), minus/plus (15 s steps) and a **"Use default rest time"** button, visible only when a custom value is set, which sets the value back to `null`. Not shown for cardio exercises (CARD-14).
  - Changing the Settings default affects every exercise that has no custom value.

## 5. Logging an exercise

The Log screen (tab "Log" of an exercise) is where entries are created.

- **LOG-1** The screen has date and time chips (default: `Clock.now`, editable with pickers), a reps stepper, a weight stepper (not shown for `repsOnly`), an "Add set" button, a "This session" list, a notes field, a rest timer bar and "Finish exercise".
- **LOG-2** Steppers change the value by **1**. The value can also be **typed directly**. Weight accepts up to 2 decimals (UNIT-5).
- **LOG-3'** *(sprint 2, N9, D39; replaces LOG-3 and D21)* When the user is about to add set number *k* of an exercise, the steppers are pre-filled as follows:
  1. if the **most recent finished session** of this exercise has a set number *k*: its reps and weight;
  2. else, if the current session already has sets: the values of the **set just added** (previous set);
  3. else: `0` and `0`.
  "Most recent finished session" excludes drafts.
- **LOG-3a** *(sprint 2)* *k* is always (number of sets already in the current draft) + 1. Changing the stepper values for set *k* affects only that set. For set *k+1* the pre-fill is again taken from the last session's set *k+1* (not from what the user just typed). **(Owner answer: "last session's set 3".)**
- **LOG-3b** *(sprint 2)* Resuming a draft follows the same rule from the draft's current set count.
- **LOG-3c** *(sprint 2)* Reps-only exercises pre-fill reps only; cardio exercises follow CARD-6.
- **LOG-4** "Add set" requires reps >= 1 (and a valid weight). It appends a set to this exercise's draft, creating the draft if none exists, and **persists immediately** (DRAFT-2). It also starts the rest timer (TIMER-1'; since sprint 2 only when the auto-start setting is on).
- **LOG-5** The "This session" list shows the sets stacked, one per row, with a numbered badge and text like `8 reps x 88 lb`. Each row has an X that removes that set immediately; remaining sets renumber.
- **LOG-6** "Finish exercise" is disabled while there are zero sets. Pressing it marks the draft **finished**, stores `finishedAt = now`, and navigates to Home. *(Sprint 2: it also resets the rest timer, TIMER-11; inside a routine run it goes to the next exercise to do instead of Home, ROUT-5.)*
- **LOG-7** Leaving the screen by any means never discards sets. The draft persists.
- **LOG-8** Opening the Log screen for an exercise that already has a draft loads that draft's sets, date/time and notes.
- **LOG-9** Sets are never held only in memory: if the app is killed after "Add set", the set is still there.
- **LOG-10** An entry with zero sets does not exist; removing the last set of a draft deletes the draft.

## 6. Drafts

- **DRAFT-1** At most **one draft per exercise**.
- **DRAFT-2** A draft is created on the first "Add set" and updated on every change to its sets, date/time or notes.
- **DRAFT-3** Drafts are excluded from every list and aggregate (Exercises "top set"/"last completed", History, Calendar, Home summary, graphs, export) except the draft banner/sheet and the Log screen.
- **DRAFT-4** **Expiry:** setting `draftRetentionDays` (1 to 14, default 3). A draft expires at `createdAt + retention`. Expired drafts (and their sets) are deleted on app launch, on resume from background, and whenever Home loads. No background job is needed.
- **DRAFT-5** **Banner on Home** (above the summary) when at least one draft exists. It shows the draft that expires soonest: "Unfinished: {exercise}", "{n} sets · expires in {x}", plus " · +{k} more" when other drafts exist. Tapping opens the Unfinished exercise sheet. **[assumption for multi-draft behaviour]**
- **DRAFT-6** The sheet shows the exercise, start time, the sets stacked, and the note "Unfinished exercises are removed automatically after N days. This one goes on {date}. Saving keeps its original date and time." Actions:
  - **Resume**: opens the Log screen with the draft loaded.
  - **Save as finished**: sets status to finished, keeping the original `performedAt`.
  - **Discard**: deletes the draft after a confirmation dialog.
- **DRAFT-7** "expires in {x}": `N days` (rounded up), `1 day`, or `today` when under 24 hours remain.
- Sprint 2: cardio drafts follow the same rules, with intervals instead of sets (CARD-7).

## 7. Rest timer

Sprint 2 (N2, N3, N7, N10, N11, N13; D36, D37): TIMER-1', TIMER-3' and TIMER-4' replace TIMER-1, TIMER-3 and TIMER-4; TIMER-9 to TIMER-12 are new and extend TIMER-5. TIMER-2, TIMER-5, TIMER-6, TIMER-7 and TIMER-8 stay.

- **TIMER-1'** *(sprint 2, replaces TIMER-1)* Adding a set starts the timer **if** the setting `autoStartRestTimer` is on (default **on**; N10). The timer starts with the **rest time of that exercise** (see EX-14). If the setting is off, Add set does not touch the timer; the user starts it with play.
- **TIMER-2** The timer bar on the Log screen has: reset, minus, `MM:SS`, plus, play/pause.
- **TIMER-3'** *(sprint 2, replaces TIMER-3)* Minus and plus change the time in 15 second steps (minimum 0:15, maximum 10:00):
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

## 8. History, editing and deleting entries

- **HIST-1** The exercise **History** tab lists that exercise's finished entries, newest first. Each card: date (weekday, day, month, year), time, summary `N sets · M reps`, the sets stacked, and an edit button.
- **HIST-2** The **Edit session** screen (from the edit button, here or in History (all)): exercise name, date/time chips, one row per set with editable reps and weight fields and an X, "+ Add set", "Save changes", and "Delete session".
- **HIST-3** Save validates like LOG-2/LOG-4. An entry cannot be saved with zero sets (the user deletes the session instead; show a message).
- **HIST-4** **Delete session** shows a confirmation dialog ("This permanently removes {exercise} from {date}, including its {n} sets. This can't be undone.") and then hard-deletes the entry and its sets.
- **HIST-5** Closing the edit screen with the close button discards changes; if there are unsaved changes, ask first.
- **HIST-6** Removing a single set uses the X on its row (no confirmation; the change only applies when saved).
- Sprint 2: cardio entries use the same History and Edit session structure with intervals (CARD-8).

## 9. Exercise graph

- **GRAPH-1** Metrics for `repsWeight` exercises: **Max weight** (highest set weight in the entry), **Volume** (sum of reps x weight), **Max reps** (highest reps in a set). For `repsOnly` exercises: **Max reps** and **Total reps**.
- **GRAPH-2** One point per finished entry whose local date is within `[from, to]` inclusive. Points are spaced evenly in chronological order; x labels are dates (thinned when crowded). The y axis auto-scales with about 5 nice ticks and does not have to start at zero.
- **GRAPH-3** Default range: the last 3 months ending today. Both dates are editable.
- **GRAPH-4** Stat tiles: **Best** (max of the metric over the range) and **Sessions** (number of points).
- **GRAPH-5** No points in range: show "No data" inside the empty chart (see wireframe) with the stats showing `–` and `0`.
- **GRAPH-6** Each point gets a slot of at least 16 dp (the 14 dp dot plus a gap), so dots never overlap. When the points don't fit, the chart widens and scrolls horizontally, opening at the newest end (owner decision D25; about 17 points on a 390 dp phone).
- **GRAPH-7** Chart values respect the unit setting. *(Sprint 2: the exercise's effective unit, UNIT-11. Cardio graphs: CARD-10. The metric and date range survive tab switches, NAV-2; dragging on a scrollable chart scrolls it, NAV-3.)*

## 10. Home and workout grouping

- **HOME-1** **Grouping:** take all finished entries sorted by `performedAt` (UTC instant). A new workout starts when the gap between two consecutive entries is **greater than 4 hours**. A gap of exactly 4 hours stays in the same workout. The constant lives in one place so it is easy to change.
- **HOME-2** Home shows the **latest** workout: eyebrow "YOU LAST WORKED OUT", a relative day label ("Today", "Yesterday", "3 days ago"...) and the full date, then stat tiles, then "DETAILS".
- **HOME-3** Stat tiles: **exercises** (number of entries in the workout), **sets**, **reps**, **lifted** (sum of volume, in the display unit, whole number, with thousands separators). *(Sprint 2: "lifted" uses the Settings unit, UNIT-12; cardio entries count as exercises only, CARD-12.)*
- **HOME-4** Details: one card per entry, newest first, with name, time and the sets stacked (`reps x weight unit`). *(Sprint 2: each card in its exercise's effective unit, UNIT-11; cardio cards show intervals, CARD-12.)*
- **HOME-5** The share button opens the system share sheet with a plain-text summary (date, the four stats, one line per exercise with its sets). *(Sprint 2: UNIT-11, UNIT-12, CARD-12.)*
- **HOME-6** *(removed in sprint 2, N1, D35)* Home has no "+" button. Logging starts from Exercises or the drawer. The first-run Home keeps its primary button (HOME-7 unchanged). Wireframe 1 is updated.
- **HOME-7** If there are no finished entries, show the first-run variant. Its primary button is "Add your first exercise" when no exercises exist, otherwise "Log an exercise". "Import a backup" opens the Import/Export modal.
- **HOME-8** Draft banner per DRAFT-5.
- **HOME-9** Entry totals are computed from finished entries only (DRAFT-3).
- Sprint 2: while a routine run is active, Home shows the "Routine in progress" card (ROUT-11).

## 11. Calendar

- **CAL-1** A horizontal list of month pills (from the month of the first finished entry, or the current month if none, through the current month + 3). The current month is selected by default.
- **CAL-2** The grid has weekday headers starting on the `weekStart` setting (Mon or Sun, default Mon). Days of adjacent months are shown dimmed. Today has an accent outline.
- **CAL-3** A day shows a small dumbbell marker if it has at least one finished entry (by local date, TIME-3), including dimmed adjacent-month days.
- **CAL-4** Tapping a day selects it. Below the legend, a card shows the selected day (default today): date, exercise names, `N exercises · M sets`. Tapping the card opens History (all) filtered to that day. A day with no entries shows a "No workouts" card without navigation.
- **CAL-5** With no finished entries at all, show the empty variant ("No workouts yet").
- Sprint 2: cardio entries get markers and count in the day card like any entry (CARD-12).

## 12. Weight and body measurements

- **BODY-1** The Weight screen (Tools) has tabs **Log**, **History**, **Graph**.
- **BODY-2** **Log:** date/time chips, a **Weight** stepper and a **Body fat (%)** stepper (steppers change by 1; typing allowed; up to 2 decimals), an "Add measurement" row of chips (Muscle mass, Water, Waist, Chest, Custom) that adds an extra field for this entry, a notes field and "Save entry". Weight is required; body fat and extras are optional (body fat shows `–` until set). **[assumption]** Initial weight and body fat: the latest saved values.
- **BODY-3** Extra measurements: Muscle mass (%), Water (%), Waist and Chest (length, UNIT-8), and Custom (user-supplied name and unit, stored as typed). **[assumption]**
- **BODY-4** **History:** newest first. Each card: date, time, and rows `Label  value  delta`. The delta is the change from the previous entry that has the same measurement (signed, 1 decimal; blank for the first).
- **BODY-5** **Graph:** metric chips (Weight, Body fat, plus any extra kind that has data). Needs at least two entries; otherwise show the "No data" message "A trend needs at least two entries." Stat tiles: **Latest** and **Change since first entry in range**.
- **BODY-6** *(Not wireframed.)* Tapping a history card opens the Log form in edit mode with a Delete action behind a confirmation dialog.
- **BODY-7** Weight values obey the unit rules (section 2).

## 13. Settings

All settings persist and apply immediately.

- **SET-1** Theme: Dark, Light, System. **Default: Dark.**
- **SET-2** Weight unit: lb or kg (UNIT-2'; since sprint 2 the **default** unit, which exercises can override, UNIT-10).
- **SET-3** Rest timer default: 0:15 to 10:00 in 15 s steps; default 1:45.
- **SET-4** Unfinished sets: keep for 1 to 14 days; default 3.
- **SET-5** Week starts on: Mon or Sun; default Mon.
- **SET-6** Import / Export: opens the modal (section 14).
- **SET-7** Hidden items: lists hidden exercises and categories with a Restore button each.
- **SET-8'** *(sprint 2, replaces SET-8)* The drawer lists Home, Exercises, **Routines** (now active, between Exercises and Categories), Categories, Tools, and Settings at the bottom. The "LATER" section and the "Soon" tag are gone.
- **SET-9** *(sprint 2, N10)* Settings > Training has a switch row "Start timer after each set" (on by default), below "Rest timer" (`autoStartRestTimer`, TIMER-1'). Wireframe 13 is updated.
- **Distance and speed** *(sprint 2)*: km (km and km/h) or mi (mi and mph); default km. See CARD-4. *Hidden until cardio arrives (next sprint, D45); the stored value is kept.*
- *Settings after sprint 2:* Theme; **Weight** (default unit); **Distance and speed** (new); Rest timer default; **Start timer after each set** (new); Unfinished sets (days); Week starts on; Import / Export; Hidden items. Wireframe 13 shows all of them.

## 14. Import and export

Format details are in `EXPORT_FORMAT.md`.

- **IO-1** Entry points: Tools > Import / Export, Settings > Import / Export, and Home first-run "Import a backup". All open the same **modal**.
- **IO-2** **Export:** writes one JSON file with all categories, exercises (including hidden), finished entries with their sets, and body measurements. **Drafts are excluded.** The user chooses where to save it (system "save as"), with share-sheet fallback. Suggested name: `workoutlog-backup-YYYYMMDD-HHmm.json`.
- **IO-3** **Import:** "Choose file..." leads to a **preview** (counts of what the file contains and how many are new vs already present). Nothing changes until the user taps Import.
- **IO-4** Import is **idempotent and non-destructive**: items are matched by `id`; existing ids are skipped, never overwritten. Importing the same file twice changes nothing the second time.
- **IO-5** Import is **atomic**: one transaction; any validation failure aborts with a clear message and no partial data.
- **IO-6** Name clashes with a different id (an exercise or category with the same name, case-insensitive) are **merged by name**: the imported item's entries (or exercises) are attached to the existing item and no duplicate is created (owner decision D23). Where a merge cannot be done safely (for example, two exercises of different types), Phase 7 brings the case to the owner before choosing.
- **IO-7** Files from a newer major `schemaVersion` than the app supports are refused with an explanatory message.
- Sprint 2 (D42): the backup format is **version 2**. The app exports version 2 and imports versions 1 and 2. Version 2 adds cardio exercises and intervals (CARD-15), per-exercise rest time and weight unit, and routines (ROUT-13). It also states the current name-merge rules (IO-6, D23, D31). Details are in `EXPORT_FORMAT.md`.

## 15. Formatting rules

- **FMT-1** Relative "last completed" labels: `today`; `yesterday`; `N days ago` up to 29 days; `N months ago` (1 to 11); `N years ago`. Singular forms for 1 ("1 month ago"). The same function drives Home's day label ("Today", "Yesterday", ...), capitalised.
- **FMT-2** Sets are written `N reps x W unit` (the multiplication sign in the UI), e.g. `8 reps x 88 lb`; compact chips elsewhere may use `8 x 88`.
- **FMT-3** Entry date headers: weekday, day, abbreviated month, year (locale-aware).
- **FMT-4** Numbers use mono styling per `DESIGN_TOKENS.md`.

## 16. Empty states

Every list-like screen has an empty state, designed in the wireframes (artboards 15 to 23; sprint 2 adds 32, Routines). They appear when there is no data, never as an error.

## 17. Layout and navigation (sprint 2)

### Bottom insets (N5, N6; D41)
- **LAYOUT-1** (new). Every screen respects the system bottom inset (3-button navigation bar, gesture bar, display cutouts):
  - a floating action button sits **28 dp above the bottom edge of the safe area**, never under system buttons;
  - the last item of every scrollable list can be scrolled fully into view, with the usual bottom padding, above the navigation bar;
  - bottom bars (Log screen, edit screens) sit above the inset and add it to their own padding.
- **LAYOUT-2** (new). The reserved empty slot for a future ad banner must not consume or hide the bottom inset. When it is empty it has zero height beyond the inset.
- Verification: test with a 48 dp bottom inset (3-button navigation) in widget tests, and once on a real phone with 3-button navigation.

### Tabs of an exercise (N8, N12; D40)
- **NAV-1** (new). The Log, History and Graph tabs of an exercise can be changed by **swiping horizontally** as well as by tapping the tab. Swiping on the first or last tab does nothing further.
- **NAV-2** (new). All three tabs **stay alive** side by side. Switching tabs never loses state: on Log, stepper values not yet added, typed text, the note and the date/time chips are preserved; on Graph, the metric and date range are preserved (this also fixes N12).
- **NAV-3** (new). On the Graph tab, a horizontal drag **on the chart** scrolls the chart when it is scrollable (GRAPH-6); a horizontal swipe **elsewhere** changes the tab.
- Swiping between the main drawer pages (Home, Tools, ...) is **not** part of this sprint.

## 18. Cardio (deferred to the next sprint, D45)

> **Deferred to the next sprint (D45, owner 2026-10-16).** The owner will re-specify cardio. The rules below are the first draft, kept for that planning; they are **not current requirements**, and nothing in this section is built in sprint 2. Other rules' "Sprint 2: cardio …" remarks fall under the same note.

- **CARD-1** A third exercise type, `cardio`, with reps and weight replaced by **duration plus optional metrics**. It is chosen in New exercise (Type: "Reps & weight", "Reps only", "Cardio"). The type cannot change later (EX-3).
- **CARD-2** **Metric catalog.** Duration is always logged. The user chooses which others a cardio exercise tracks, from:

  | Key | Label | Unit (display) | Stored as | Step |
  |---|---|---|---|---|
  | `distance` | Distance | km or mi | metres | 0.1 |
  | `speed` | Speed | km/h or mph | km/h | 0.5 |
  | `incline` | Incline | % | percent | 0.5 |
  | `level` | Level | none (machine level, e.g. 1 to 12) | number | 1 |
  | `heart` | Heart rate | bpm | integer | 1 |
  | `calories` | Calories | kcal | number | 10 |

  The chosen metrics are saved on the exercise in catalog order. They can be changed later in Edit exercise (wireframe 30); turning one off hides the field on the Log screen but **keeps already saved values** (CARD-9).
- **CARD-3** **Entry structure.** A cardio entry is made of one or more **intervals** (the cardio equivalent of sets). Each interval has a **duration** (seconds, at least 1) and a value for each tracked metric. A simple session is one interval; a session whose speed, incline or level changes is several. Metric values are optional per interval (empty is stored as `null`).
- **CARD-4** **Units.** Distance and speed follow a new setting **"Distance and speed"** (`km` shows km and km/h; `mi` shows mi and mph; default `km`). Settings wireframe 13 is updated. Stored values stay metric. **[assumption]**
- **CARD-5** **Input.** Duration is shown as `MM:SS` (or `H:MM:SS` from one hour) with minus/plus of **1 minute**, and can be typed (`mm:ss`, `h:mm:ss`, or plain minutes). Other fields use the steps in CARD-2 and can be typed: up to 2 decimals for distance, speed, incline and level; whole numbers for heart rate and calories. Invalid input shows an inline error.
- **CARD-6** **Log screen** (wireframe 29, tab Log): date/time chips; a compact **Duration** card; one stepper card per tracked metric (2 columns); **Add interval**; "THIS SESSION" with the intervals stacked, each row `{duration} · {metric} ...` with an X; notes; **Finish exercise**. There is **no rest timer bar** and Add interval does not start the timer. Pre-fill follows LOG-3' with "interval" instead of "set": interval *k* starts from the last session's interval *k* (duration and metrics), else from the interval just added, else duration `00:00` and metric fields empty. An empty metric field shows `–` and saves `null`. Add interval needs a duration of at least 1 second.
- **CARD-7** **Drafts** work as for sets (DRAFT-1 to DRAFT-7): one draft per exercise, persisted on every Add interval, expiry, banner and sheet (the sheet lists intervals; the banner says "{n} intervals" instead of "sets"). **Finish exercise** is disabled until there is at least one interval.
- **CARD-8** **History tab** (wireframe 29, tab History): cards with date, time, summary `{n} interval(s) · {total duration}` and intervals stacked, each with the edit button. **Edit session** for a cardio entry reuses wireframe 25's structure with duration and metric fields per interval (not wireframed; build minimally).
- **CARD-9** **Interval text format:** `{duration}` then each saved metric in catalog order separated by ` · `: `2.4 km`, `8.5 km/h`, `3 %`, `Level 6`, `142 bpm`, `210 kcal`. History and the Unfinished sheet show every saved value, including metrics that are currently turned off.
- **CARD-10** **Graph tab** (wireframe 29, tab Graph): metric chips: **Duration**, then each tracked metric. For additive metrics (duration, distance, calories) the plotted value of a session is the **total** across its intervals; for the others (speed, incline, level, heart rate) it is the **maximum**. Stat tiles: **Best** (maximum of the plotted values in the range) and **Sessions**. Date range, empty state, scrolling and axis rules as GRAPH-2 to GRAPH-7.
- **CARD-11** **Exercises list:** a cardio row shows category and relative time as usual; on the right it shows the **total duration of the last session** (`25:00`) with the caption "last session".
- **CARD-12** **Home, History (all), Calendar, share text:** a cardio entry counts as one exercise in Home's "exercises" tile, does not add to sets, reps or lifted, appears in the workout grouping (HOME-1), in History (all) and Calendar markers, and its Home card and share text lines show the intervals using CARD-9.
- **CARD-13** Routines may contain cardio exercises (ROUT-1).
- **CARD-14** Cardio exercises have **no weight unit** (UNIT-10) and **no rest time** (EX-14); those rows are not shown in New/Edit exercise.
- **CARD-15** Backup carries cardio exercises and intervals (see `EXPORT_FORMAT_V2.md`).
- Out of scope for sprint 2: importing the old app's 3 Stairmaster sessions (a small later addition to the conversion script).

## 19. Routines (sprint 2, D34, D44)

- **ROUT-1** A **routine** has a name (1 to 40 characters, unique case-insensitively among routines) and an **ordered list of exercises** (at least 1; each exercise at most once per routine; strength and cardio allowed; *cardio from the next sprint, D45*). It stores no targets (no sets, reps or weights).
- **ROUT-2** **Routines screen** (drawer item "Routines", now enabled; wireframe 31, empty state 32): a card per routine with name, "N exercises" (or "In progress · k of N done" for the routine with an active run), a text preview of its exercises, and a **Start** (or **Resume**) button; tapping a card opens the **Routine screen** (ROUT-14), except for the routine with the active run, whose card opens the run screen; a "+" button creates a routine.
- **ROUT-3** **Editor** (wireframe 33): name; ordered list with drag-to-reorder and remove; "+ Add exercises" opens a **multi-select picker** of visible exercises (not wireframed; same list style as Exercises with search and category chips; exercises already in the routine are excluded); **Save routine**; **Delete routine** with a confirmation dialog. Deleting a routine never deletes exercises or logged history. Routines are hard-deleted (they have no history). A hidden exercise stays in the routine, shown with a "Hidden" tag, and can be removed; it is left out when a run starts.
- **ROUT-4** **Starting:** Start creates a **run**, a copy of the routine's exercises in order. There is **at most one active run**. Starting another routine while a run is active asks (not wireframed): "Finish the current workout first?" with **Resume current** and **Finish it and start**.
- **ROUT-5** **Run screen** (wireframe 34): header with the routine name, progress text "{k} of {N} done" (plus " · {m} skipped"), a segmented progress bar, and one card per run item in routine order. Each item is in one of three states:
  - **Done**: a finished entry of that exercise exists with `finishedAt` at or after the run's start;
  - **To do**: otherwise (an exercise with a draft in progress shows "In progress · {n} sets" in its meta line);
  - **Skipped**: the user skipped it.
  The first To do item is highlighted **NEXT UP**. The order is **free**: tapping any card opens that exercise's Log screen. When Log was opened from the run, **Finish exercise goes straight to the next exercise to do** instead of Home (owner decision D44): the next To do item after the current one in run order, else the first earlier To do item. When no To do item is left (everything is Done or Skipped), it returns to the run screen, where Finish workout is the obvious next step. Finish exercise outside a run still goes to Home (LOG-6). The rest timer is reset by Finish as usual (TIMER-11), so the next exercise opens with its own idle rest time (TIMER-10).
- **ROUT-6** **Skip:** a To do item has a skip button; it becomes Skipped with an **Undo** button. Skipped items never block finishing.
- **ROUT-7** **Swap** (wireframe 35): a To do item has a swap button that opens a sheet "Swap {exercise}" ("For this workout only"), with search, a **same category** group first and **other exercises** below, single select, **Swap** / **Cancel**. The picker excludes exercises already in the run. After the swap the item's exercise is the substitute and the card shows "Instead of {original}". Swapping again replaces the substitute and keeps the original name. A Done item cannot be swapped.
- **ROUT-8** **Add exercise for today:** a dashed button at the end of the list opens the same picker; the chosen exercise is appended as a run-only item. To remove it, skip it.
- **ROUT-9** **Finish workout** ends the run and goes to Home. If the run differs from the routine (any skipped, **not-done**, swapped or added item) a dialog appears (wireframe 34): "Finish and update routine" / "Finish, keep routine as it was" / "Keep training". "Update" sets the routine's list to: the run's items in order, **without skipped or not-done ones**, with swaps applied (substitute in the original's position) and added items appended. If nothing differs, finishing needs no dialog. Entries already logged are unaffected either way.
- **ROUT-14** **Routine screen** (wireframe 37; modelled on the old app's routine screen): header with back arrow, the routine name and a pencil (opens the editor); a one-line hint; one card per exercise with its name and a meta line `{category} · last completed {relative time}` or `{category} · never logged` (FMT-1); a rounded-square **play** button (60 x 60, accent, 28 dp above the safe area) that **starts the run**. Tapping an exercise card starts the run **at that exercise** and opens its Log screen. A hidden exercise is shown with a "Hidden" tag and is left out of the run. The old app's overflow menu (three dots) is not carried over; Delete lives in the editor. **[assumption for the card tap]**
- **ROUT-15** **Previous and next** (wireframe 38; modelled on the old app's arrows): when a Log screen is opened from a routine or a run, a strip sits at the top of the bottom bar, above the rest timer: a **‹** button, the centre text `{routine} · {k} of {N}` with `Next: {name}` below it (tapping the centre opens the run screen), and a **›** button. ‹ and › move to the previous and next item of the run in run order (a swapped item counts as its substitute). ‹ is disabled on the first item and › on the last. Moving never marks anything Done or Skipped; an item left unfinished stays To do. At **Finish workout**, items still To do are treated like skipped ones for the update-routine question (ROUT-9).
- **ROUT-10** The run **persists** across app restarts. A run with no activity for **12 hours** (since its start or its last finished entry) is discarded silently on app launch; its entries stay.
- **ROUT-11** **Home:** while a run is active, Home shows a **"Routine in progress"** card above everything else (wireframe 36) with the routine name and "k of N done"; tapping it opens the run screen. It appears together with the draft banner when both exist.
- **ROUT-12** A run does not change how entries are recorded or grouped (HOME-1 is unchanged); a run is only a checklist on top of normal logging.
- **ROUT-13** **Backup:** routines are exported and imported (name and ordered exercise ids); runs are not (they are transient).

## 20. Out of scope

- **MVP (sprint 1):** cloud sync and accounts; ads and purchases; preset exercises and categories; iOS; localisation beyond English; backup reminders; widgets, wearables, social features. (Routines and cardio, also listed here for the MVP, are in sprint 2; the old-app conversion was done as a separate script.)
- **Sprint 2 (D32):** release readiness, preset exercises and categories, tutorials, Analysis and personal records. Also parked: routine targets (sets, reps, weights per exercise), swiping between main drawer pages, localised date pickers (see `DECISIONS.md` section 6).
