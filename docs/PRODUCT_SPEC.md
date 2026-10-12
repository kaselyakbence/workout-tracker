# Product spec

This document defines **what the app does**. Every rule has an ID so tests, commits and `DECISIONS.md` can reference it. "MUST" is mandatory; "SHOULD" is the default unless there is a good reason; items marked **[assumption]** were chosen by the spec author and need the owner's confirmation (they are also listed in `DECISIONS.md`).

Visuals are defined by the wireframes and `DESIGN_TOKENS.md`. Screens and states are listed in `SCREENS.md`.

## 1. Glossary

| Term | Meaning |
|---|---|
| **Exercise** | A user-defined movement, e.g. "Bench Press". Has a name, a **type** (`repsWeight` or `repsOnly`), an optional **category**, and a `hidden` flag. |
| **Category** | A user-defined label for filtering exercises, e.g. "Chest". Optional per exercise. Has a `hidden` flag. |
| **Entry** | One exercise performed once, on a date and time, made of one or more **sets**. The UI calls it a **session** on exercise screens. |
| **Set** | One row of an entry: reps, and weight for `repsWeight` exercises. |
| **Workout** | A **derived** group of finished entries close together in time (section 10). Never stored. |
| **Draft** | An entry that has sets but has not been finished yet. |
| **Finished** | An entry the user completed with "Finish exercise" (or "Save as finished" from a draft). |
| **Body measurement** | A dated record of body weight, body fat % and optional extras (section 12). |

## 2. Units

- **UNIT-1** Weights are stored as kilograms (`double`) everywhere, always.
- **UNIT-2** Setting `weightUnit` is `kg` or `lb`. Default is `kg` (owner decision D18).
- **UNIT-3** Conversion uses exactly `1 lb = 0.45359237 kg`.
- **UNIT-4** Display rounding: round to 2 decimals (half up) and strip trailing zeros, e.g. `88`, `112.5`, `63.55`. Totals (such as "lb lifted") are rounded to a whole number and use locale thousands separators.
- **UNIT-5** Input: the user can type decimals with `.` or `,`, at most 2 decimal places; reps are integers; negatives are rejected; weight MAY be `0` (bodyweight); sanity maximum 9999. Invalid input shows an inline error and blocks the action.
- **UNIT-6** Changing the unit changes only how values are displayed and entered. No stored value is modified.
- **UNIT-7** Round-trip stability: a value typed as `88` in lb MUST display as `88` after storage and reload (guaranteed by UNIT-4).
- **UNIT-8** Length measurements (waist, chest) are stored in centimetres and shown in cm when the weight unit is `kg`, inches when it is `lb`. **[assumption]**
- **UNIT-9** Volume of a set is `reps x weightKg`, computed in kg and converted for display. Sets without a weight contribute nothing to volume.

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
- **EX-8** Exercises list: sorted by most recent finished entry (newest first); never-logged exercises come last, sorted by name. Each row shows: name; category name (omitted if none or if the category is hidden) and a relative "last completed" label; and the **top set** of the most recent finished entry (`reps x weight unit`; for `repsOnly` the highest reps, e.g. `12 reps`). Never logged: no top set.
- **EX-9** Filtering: a search box (case-insensitive substring on name) and category chips ("All" plus visible categories alphabetically). They combine with AND.
- **EX-10** Category names are unique case-insensitively (1 to 40 characters), across all categories including hidden.
- **EX-11** Hiding a category keeps each exercise's `categoryId`. While hidden, its exercises behave as having no category (not shown in chips; shown without a category label). Restoring the category re-links them automatically. **[assumption]**
- **EX-12** Hiding an exercise that has a draft is allowed; the draft is unaffected.
- **EX-13** Categories screen: a 2-column grid of visible categories with an exercise count (visible exercises only) and an edit button; a dashed "New category" tile at the end.

## 5. Logging an exercise

The Log screen (tab "Log" of an exercise) is where entries are created.

- **LOG-1** The screen has date and time chips (default: `Clock.now`, editable with pickers), a reps stepper, a weight stepper (not shown for `repsOnly`), an "Add set" button, a "This session" list, a notes field, a rest timer bar and "Finish exercise".
- **LOG-2** Steppers change the value by **1**. The value can also be **typed directly**. Weight accepts up to 2 decimals (UNIT-5).
- **LOG-3** Initial stepper values: the last set of this exercise's most recent finished entry, else `0`. After "Add set" the values stay, so similar sets are quick to add. **[assumption]**
- **LOG-4** "Add set" requires reps >= 1 (and a valid weight). It appends a set to this exercise's draft, creating the draft if none exists, and **persists immediately** (DRAFT-2). It also starts the rest timer (TIMER-1).
- **LOG-5** The "This session" list shows the sets stacked, one per row, with a numbered badge and text like `8 reps x 88 lb`. Each row has an X that removes that set immediately; remaining sets renumber.
- **LOG-6** "Finish exercise" is disabled while there are zero sets. Pressing it marks the draft **finished**, stores `finishedAt = now`, and navigates to Home.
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

## 7. Rest timer

- **TIMER-1** "Add set" **starts the timer automatically** with the current timer duration (initially the setting `restSeconds`, default 105 = 01:45).
- **TIMER-2** The timer bar on the Log screen has: reset, minus, `MM:SS`, plus, play/pause.
- **TIMER-3** Minus/plus change by 15 seconds (minimum 15 s, maximum 10:00). If running they change the remaining time; if idle they change the duration used for the next start. They never change the Settings default.
- **TIMER-4** Reset stops the timer and restores the duration to the Settings default.
- **TIMER-5** The timer is **app-global**: it keeps running when the user leaves the Log screen **and when the app is in the background**. State is `endsAt`; remaining time is derived from it, not decremented by a ticker.
- **TIMER-6** When it reaches zero it plays a **sound**. If the app is in the background it also shows a local notification (with sound) scheduled at start and rescheduled or cancelled on adjust/reset/pause.
- **TIMER-7** Permissions (notifications, and exact alarms if used) are requested lazily when the first timer starts. Denial MUST NOT break the timer: it still works in the foreground with sound, and an unobtrusive hint explains that background alerts are off.
- **TIMER-8** The sound asset must be license-clean (own or CC0).
- **TIMER-9** Approach for background reliability is chosen in a spike (`MVP_PLAN.md`, Phase 7). Check current Android and Google Play policy on exact alarms and foreground services before choosing.

## 8. History, editing and deleting entries

- **HIST-1** The exercise **History** tab lists that exercise's finished entries, newest first. Each card: date (weekday, day, month, year), time, summary `N sets · M reps`, the sets stacked, and an edit button.
- **HIST-2** The **Edit session** screen (from the edit button, here or in History (all)): exercise name, date/time chips, one row per set with editable reps and weight fields and an X, "+ Add set", "Save changes", and "Delete session".
- **HIST-3** Save validates like LOG-2/LOG-4. An entry cannot be saved with zero sets (the user deletes the session instead; show a message).
- **HIST-4** **Delete session** shows a confirmation dialog ("This permanently removes {exercise} from {date}, including its {n} sets. This can't be undone.") and then hard-deletes the entry and its sets.
- **HIST-5** Closing the edit screen with the close button discards changes; if there are unsaved changes, ask first.
- **HIST-6** Removing a single set uses the X on its row (no confirmation; the change only applies when saved).

## 9. Exercise graph

- **GRAPH-1** Metrics for `repsWeight` exercises: **Max weight** (highest set weight in the entry), **Volume** (sum of reps x weight), **Max reps** (highest reps in a set). For `repsOnly` exercises: **Max reps** and **Total reps**.
- **GRAPH-2** One point per finished entry whose local date is within `[from, to]` inclusive. Points are spaced evenly in chronological order; x labels are dates (thinned when crowded). The y axis auto-scales with about 5 nice ticks and does not have to start at zero.
- **GRAPH-3** Default range: the last 3 months ending today. Both dates are editable.
- **GRAPH-4** Stat tiles: **Best** (max of the metric over the range) and **Sessions** (number of points).
- **GRAPH-5** No points in range: show "No data" inside the empty chart (see wireframe) with the stats showing `–` and `0`.
- **GRAPH-6** Each point gets a slot of at least 16 dp (the 14 dp dot plus a gap), so dots never overlap. When the points don't fit, the chart widens and scrolls horizontally, opening at the newest end (owner decision D25; about 17 points on a 390 dp phone).
- **GRAPH-7** Chart values respect the unit setting.

## 10. Home and workout grouping

- **HOME-1** **Grouping:** take all finished entries sorted by `performedAt` (UTC instant). A new workout starts when the gap between two consecutive entries is **greater than 4 hours**. A gap of exactly 4 hours stays in the same workout. The constant lives in one place so it is easy to change.
- **HOME-2** Home shows the **latest** workout: eyebrow "YOU LAST WORKED OUT", a relative day label ("Today", "Yesterday", "3 days ago"...) and the full date, then stat tiles, then "DETAILS".
- **HOME-3** Stat tiles: **exercises** (number of entries in the workout), **sets**, **reps**, **lifted** (sum of volume, in the display unit, whole number, with thousands separators).
- **HOME-4** Details: one card per entry, newest first, with name, time and the sets stacked (`reps x weight unit`).
- **HOME-5** The share button opens the system share sheet with a plain-text summary (date, the four stats, one line per exercise with its sets).
- **HOME-6** The "+" button opens the Exercises list (to log an exercise).
- **HOME-7** If there are no finished entries, show the first-run variant. Its primary button is "Add your first exercise" when no exercises exist, otherwise "Log an exercise". "Import a backup" opens the Import/Export modal.
- **HOME-8** Draft banner per DRAFT-5.
- **HOME-9** Entry totals are computed from finished entries only (DRAFT-3).

## 11. Calendar

- **CAL-1** A horizontal list of month pills (from the month of the first finished entry, or the current month if none, through the current month + 3). The current month is selected by default.
- **CAL-2** The grid has weekday headers starting on the `weekStart` setting (Mon or Sun, default Mon). Days of adjacent months are shown dimmed. Today has an accent outline.
- **CAL-3** A day shows a small dumbbell marker if it has at least one finished entry (by local date, TIME-3), including dimmed adjacent-month days.
- **CAL-4** Tapping a day selects it. Below the legend, a card shows the selected day (default today): date, exercise names, `N exercises · M sets`. Tapping the card opens History (all) filtered to that day. A day with no entries shows a "No workouts" card without navigation.
- **CAL-5** With no finished entries at all, show the empty variant ("No workouts yet").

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
- **SET-2** Weight unit: lb or kg (UNIT-2).
- **SET-3** Rest timer default: 0:15 to 10:00 in 15 s steps; default 1:45.
- **SET-4** Unfinished sets: keep for 1 to 14 days; default 3.
- **SET-5** Week starts on: Mon or Sun; default Mon.
- **SET-6** Import / Export: opens the modal (section 14).
- **SET-7** Hidden items: lists hidden exercises and categories with a Restore button each.
- **SET-8** The drawer lists Home, Exercises, Categories, Tools, "Routines" (disabled, marked "Soon") and Settings.

## 14. Import and export

Format details are in `EXPORT_FORMAT.md`.

- **IO-1** Entry points: Tools > Import / Export, Settings > Import / Export, and Home first-run "Import a backup". All open the same **modal**.
- **IO-2** **Export:** writes one JSON file with all categories, exercises (including hidden), finished entries with their sets, and body measurements. **Drafts are excluded.** The user chooses where to save it (system "save as"), with share-sheet fallback. Suggested name: `workoutlog-backup-YYYYMMDD-HHmm.json`.
- **IO-3** **Import:** "Choose file..." leads to a **preview** (counts of what the file contains and how many are new vs already present). Nothing changes until the user taps Import.
- **IO-4** Import is **idempotent and non-destructive**: items are matched by `id`; existing ids are skipped, never overwritten. Importing the same file twice changes nothing the second time.
- **IO-5** Import is **atomic**: one transaction; any validation failure aborts with a clear message and no partial data.
- **IO-6** Name clashes with a different id (an exercise or category with the same name, case-insensitive) are **merged by name**: the imported item's entries (or exercises) are attached to the existing item and no duplicate is created (owner decision D23). Where a merge cannot be done safely (for example, two exercises of different types), Phase 7 brings the case to the owner before choosing.
- **IO-7** Files from a newer major `schemaVersion` than the app supports are refused with an explanatory message.

## 15. Formatting rules

- **FMT-1** Relative "last completed" labels: `today`; `yesterday`; `N days ago` up to 29 days; `N months ago` (1 to 11); `N years ago`. Singular forms for 1 ("1 month ago"). The same function drives Home's day label ("Today", "Yesterday", ...), capitalised.
- **FMT-2** Sets are written `N reps x W unit` (the multiplication sign in the UI), e.g. `8 reps x 88 lb`; compact chips elsewhere may use `8 x 88`.
- **FMT-3** Entry date headers: weekday, day, abbreviated month, year (locale-aware).
- **FMT-4** Numbers use mono styling per `DESIGN_TOKENS.md`.

## 16. Empty states

Every list-like screen has an empty state, designed in the wireframes (artboards 15 to 23). They appear when there is no data, never as an error.

## 17. Out of scope for the MVP

Cloud sync and accounts; ads and purchases; routines; cardio/time/distance exercise types; preset exercises and categories; iOS; localisation beyond English; backup reminders; the old-app migration script; widgets, wearables, social features.
