# Sprint 4 spec changes (behaviour contract)

Wins over `PRODUCT_SPEC.md` where they conflict. Rule IDs continue the sprint 3 scheme (NAV, CAT, CARDIO, ...). `TEST_NOTES` numbers 25 to 34 map to `FIX-25` to `FIX-34`. Sizes are dp at 390 dp wide and come from the wireframe markup. Screen numbers are in `SCREENS_SPRINT4.md`.

Marks: **decided** is the default. **CHECK** means the answer depends on the code (see `SPRINT4_PLAN.md`, phase U0). **PROPOSED** means a suggestion that is not yet agreed: build it as written and list it in the design notes.

## A. Decisions on the sprint 3 open questions

### Discard changes (Q23)
- **DISC-1.** Edit exercise, Edit routine, Edit weight entry and Edit cardio activity ask "Discard changes?" before closing when something changed. Reuse the Edit session dialog (title "Discard changes?", buttons Keep editing and Discard).
- **DISC-2.** It applies to the X, the back button and the edge swipe. With no change, the screen closes silently as before.

### Routine completions (Q22, Q24, Q25, Q28)
- **RC-1 (Q28).** A routine run that expires (12 h) with at least one finished exercise records a routine completion. Home and Calendar then show the routine line as for a finished run.
- **RC-2 (Q28).** That completion is dated the **day of the last finished exercise**, not the expiry time.
- **RC-3 (Q25).** Unchanged: a completion made with Finish workout is shown on the day Finish workout was pressed.
- **RC-4 (Q24).** Unchanged: a routine deleted mid-workout lets the run continue as "Workout".

### Date and time dialog (Q22)
- **DT-1.** Behaviour unchanged: Reset goes back to when the unfinished exercise's first set was added.
- **DT-2.** The label is "Reset to start" when the exercise already has sets, and "Reset to now" otherwise. It still appears only when the time was changed.

### Statistics (Q26)
- **STAT-10.** The y-axis labels sit on their grid lines, like the exercise graph. Update screen 39 to match.

### Closed
- Q19: no import of old Stairmaster sessions. Q27: closed.

## B. Phone-note fixes

### FIX-25 Default category on New exercise
- Opening New exercise (screen 4) while the Exercises filter pill is set to a category preselects that category. From All it stays None (screen 58).
- If that category was hidden or deleted in the meantime, fall back to None.

### FIX-26 Settings out of the swipe loop
- Settings is reached from the menu only and is not a swipe page (NAV-19, NAV-26).

### FIX-27 Showing that swiping exists
- The page bar in the header (NAV-23) is the indicator. RUN-5 and HINT-4 teach the gesture.

### FIX-28 kg and lb rounding
- **FIX-28a.** A conversion between kg and lb is shown rounded to **one decimal**. 8 kg shows as 17.6 lb. This also applies to a number being typed when the unit is switched.
- **FIX-28b.** The stored value is not changed by display rounding. Switching back shows the original value (8), not a rounded round trip (7.98).
- **FIX-28c.** Screen 7 shows 88 lb as 39.9 kg.

### FIX-29 Suggestion from the last record's original measurement
- **FIX-29a.** The steppers are prefilled from the last record's **original number and unit**, converted to the unit currently shown and rounded as in FIX-28a. Example: 8 kg logged earlier, exercise now shown in lb, suggestion 17.6 lb.
- **FIX-29b. CHECK:** whether the original number and unit are recoverable from what is stored (stored kg value). If they are not exact, ask the owner before adding columns (see `DATA_MODEL_V4.md`).

### FIX-30 Cardio in the add-to-routine picker
- **FIX-30a.** The picker (screens 55, 56) has a built-in **Cardio chip** after All, with a pulse icon.
- **FIX-30b.** Choosing Cardio shows only cardio activities. Choosing a category chip hides cardio. All shows the group labels EXERCISES and CARDIO (only when both exist).
- **FIX-30c.** The Cardio chip is not a user category: it cannot be renamed, hidden or deleted.
- **FIX-30d.** A user category cannot be named "Cardio" (case-insensitive). The error shows inline under the Name field, like a duplicate name. **CHECK:** existing categories already named Cardio.
- **FIX-30e.** Chips are 44 dp tall and the row scrolls horizontally.

### FIX-31 Streak badge
- See section D.

### FIX-32 Tools order
- Calendar, Weight, Statistics, History, Import / Export (screen 6).

### FIX-33 Edit a set before finishing the exercise (screen 57)
- **FIX-33a.** Each set of the unfinished exercise on Log has a pencil icon (44 dp target) beside the delete X.
- **FIX-33b.** Tapping it loads that set's reps and weight into the steppers and highlights the row with a 1.5 dp accent border and radius 12.
- **FIX-33c.** While editing, "Add set" reads "Save set N" and a Cancel button (104 dp wide) replaces the date button.
- **FIX-33d.** Editing does not change the exercise's date and time.
- **FIX-33e.** Leaving the screen mid-edit drops the edit, with no dialog.
- **FIX-33f.** Finished sets are still edited through Edit session (screen 25).

### FIX-34 Static header and + button
- See section C.

## C. Navigation and header (continues NAV-10 to NAV-18)

- **NAV-19.** The swipe loop is **Home, Exercises, Cardio, Routines, Tools**, in the menu order. In the main-pages row of the swipe table, Settings is removed.
- **NAV-20.** Sub-screens (Log, History, Edit screens, Settings and so on) are outside the loop. They keep their own back-arrow header and show no page bar and no streak pill.
- **NAV-21.** On the five pages the header (64 dp) holds the menu button (44 dp), the title (24 dp, 700) and the streak pill. It does **not** move while swiping.
- **NAV-22.** During a swipe the title text cross-fades and the body slides (screen 54). **CHECK:** how the pager is built today so the header and + can sit outside the page view.
- **NAV-23. Page bar.** Directly under the header: five segments, row height 10 dp, side padding 20 dp, gap 4 dp, each segment 4 dp tall with radius 2. The current page's segment is the accent, the others `#2A2F36`. During a swipe the two segments involved are half-lit.
- **NAV-24. + button.** Exercises, Cardio and Routines share one + button (60 dp, 20 dp from the right, 28 dp from the bottom). It does not slide. It fades out on Home and Tools. Its accessibility label follows the page ("New exercise", "New cardio activity", "New routine").
- **NAV-25.** The first-run empty states (screens 15, 16, 32, 46) show the page bar and no pill, because the streak is 0.
- **NAV-26.** Settings is opened from the menu and closes with the back button, as today.

## D. Streak

- **STREAK-10. Pill.** Text "N week streak" with the flame icon in the accent colour (not an emoji). 36 dp tall inside a 44 dp touch target, background `#17191C`, border 1 dp `#2A2F36`, text 14 dp 700. It sits at the right end of the header on the five pages. Hidden when the streak is 0. It is a button with the label "N week streak. Show details".
- **STREAK-11. Sheet (screen 40).** Tapping the pill opens a compact bottom sheet (padding 10 / 20 / 22, top radius 24, handle 40 x 4). Top row: flame block (44 dp), the streak in mono 24 dp ("4 weeks"), the caption "Current streak · at least 1 workout a week", and "Best" with the best streak on the right.
- **STREAK-12. Last 12 weeks.** Below a hairline: the label "LAST 12 WEEKS", a counter such as "8 of 12", then **12 dots** (22 dp circles, spread across the width), oldest on the left and this week on the right. A week with at least one finished workout is an accent-filled dot, a week without is gray `#2A2F36`. **This week is an outline dot** (2 dp accent border) until it has a finished workout, then it fills. Captions "12 weeks ago" and "This week".
- **STREAK-13.** The dots are static and not tappable. The best streak may be older than the 12 weeks shown.
- **STREAK-14. Definitions.** Weeks start on the day chosen in settings (Monday, Sunday or Saturday; *Saturday cut by the owner, D84 in `DECISIONS.md`*). The window is this week plus the 11 before it. The counter counts weeks with a finished workout in that window, including this week if it already has one. The streak does not break while this week is still open and last week had a workout (keep the sprint 3 grace rule).
- **STREAK-15. CHECK:** whether Settings already has a week-start setting. If it only knows Monday and Sunday, add Saturday and expose "Week starts on" in Settings. See `DATA_MODEL_V4.md`.
- **STREAK-16.** The streak card is removed from Statistics. The 5-second streak banner on Home is removed.

## E. First-run flow

- **RUN-1.** Shown on the first launch of a fresh install (screens 59, 60, 61). Every step has a back button. Nothing in the flow is a hint (HINT-1).
- **RUN-2. Welcome (59).** App name (placeholder "Workout Log"), one line, three facts including "Everything stays on this phone. No account, no cloud." Button "Get started". "Skip" top right goes to Home with the defaults.
- **RUN-3. Units (60).** Three segmented choices: Weight kg or lb, Distance and speed km or mi, Week starts on Monday, Sunday or Saturday. Helper under the week choice: "Your streak counts whole weeks." Values are written to the same settings Settings uses. "Skip" goes to Home with the preselected values.
- **RUN-4.** The choices are preselected from the phone's region. **PROPOSED:** lb and Sunday for regions that use them, otherwise kg, km and Monday.
- **RUN-5. Start (61).** Two cards: "Load presets" (opens screen 62) and "Start empty" (goes to Home). Start empty is the same as skipping.
- **RUN-6.** A three-segment progress bar shows the step. The flow ends on Home (screen 15 if nothing was loaded, otherwise screen 1).
- **RUN-7.** Ending or skipping the flow sets `firstRunDone`. The flow is not shown again.
- **RUN-8. Replay tutorial.** Settings (screen 13) has a Help card with "Replay tutorial" and the note "Shows the setup and hints again. Kept for testing." It reopens the flow and resets every hint's seen flag. It never deletes data and never reloads presets silently. The entry may be removed after testing.

## F. Presets

Data is in `PRESETS.md` and `presets.json`.

- **PRE-1. Packs.** Gym basics (24 exercises in 7 categories), Bodyweight (8 exercises), Cardio machines (6 activities), Routines (4 routines).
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

## G. Hints

- **HINT-1.** Hints are small cards or callouts inside the screens, not overlays. Each shows **once**, has a "Got it" button, and keeps a persistent seen flag. None shows during the first-run flow.
- **HINT-2. PROPOSED:** at most one hint per screen visit. If two are due, the one earlier in the list below goes first and the other waits for the next visit.
- **HINT-3.** Style: tinted card `#14180B`, 1 dp accent border, radius 16 to 18, body 13 dp `#9BA1AA`, "Got it" in the accent (44 dp target). Callouts have a 12 dp arrow pointing at the control.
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

## H. Backup reminders and "Last exported"

- **BKP-1.** The app is local-only. The reminder gives the privacy reason and says that a lost or reset phone loses the data.
- **BKP-2. First version (screen 70).** Title "Back up your data". Appears after **10 finished exercises** or **14 days** after first launch, whichever comes first, if the user has never exported.
- **BKP-3. Repeat version (screen 71).** Title "Your last backup is N weeks old" (real age). Appears whenever the last export is more than **12 weeks (84 days)** old.
- **BKP-4. Body.** "Your data stays private on this phone, with no account and no cloud copy. If the phone is lost or reset, it is gone. Export a backup in Tools > Import / Export."
- **BKP-5.** The card has the link "Open Import / Export" (opens screen 24) and "Got it". "Got it" snoozes the card for **4 weeks (28 days)**; the seen flag is not permanent for this hint. A completed export clears the card and resets the age. An import does not count as an export.
- **BKP-6. Tools tile (screen 6).** The subtitle reads "Last exported 3 weeks ago", or "Never exported". **PROPOSED:** under 1 day "Last exported today", 1 to 6 days "N days ago", 7 days or more "N weeks ago" (rounded down).
- **BKP-7. Import / Export dialog (screen 24).** A row under the Export text: label "Last exported", value "21 Sep 2026 · 3 weeks ago" in the app's date format, or "Never".

## I. Clean-ups (wireframe and spec conflicts)

- **CLN-1.** The Edit cardio activity screen (30) has **no Type row**. Edit exercise (26) keeps it for strength exercises.
- **CLN-2.** All chips are 44 dp tall (screens 4, 26, 30, 47): "+ New", the custom field chips, the Duration chip and "+ Custom field" match the preset chips.
- **CLN-3.** The cardio Log button (screen 29) reads "Finish session". The Settings hint reads "Used by cardio activities."
- **CLN-4. Open (owner has not decided):** the position of the Categories row in Settings. The wireframe has Import / Export, Categories, Hidden items, then Load presets. Old rule CAT-5 said Categories at the top of the Data card. **PROPOSED:** build the wireframe order and update CAT-5.

## J. Light mode

- **LIGHT-1.** No light wireframes exist. Follow D26: lime is only for fills with dark text on them. Any accent line or mark on a light background uses `accentText` (`#4D6B00`). This covers the pill's flame, the streak dots (filled and outline), hint borders and links, the lit page-bar segment, and the Cardio chip when selected.
