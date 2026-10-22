# Sprint 3 product summary: what changed, what was decided, what's next

For the design agent, before planning sprint 4. It covers look and function, not technology; the technical side is in `SPRINT3_REPORT.md`. The app before this sprint is described in `SPRINT1_PRODUCT_SUMMARY.md` and `SPRINT2_PRODUCT_SUMMARY.md`; this document covers only what sprint 3 changed. Where the built screens differ from the wireframes, or were built without one, see the companion `SPRINT3_DESIGN_NOTES.md`.

Decision numbers (D…), assumptions (A…) and questions (Q…) refer to `DECISIONS.md`. Wireframe numbers are those in `docs/wireframes/README.md`. The owner's findings are in `TEST_NOTES.md`.

**Sprint 3's goal** (D46): the owner's findings 14 to 24 from testing sprint 2 on their phone, and **cardio, redesigned as its own area**. Statistics and streaks, the swipe convention, routine completions, Discard workout and the categories rework came with those findings. Backup safety, Analysis and personal records, presets, tutorials and release work were out of scope.

**Status:** everything planned was built; nothing was deferred. Every new and changed screen was compared with its wireframe and matches it, apart from the accepted differences in the design notes. **The owner has not yet tested sprint 3 on their phone** (section 5).

## 1. What changed for the user

### 1.1 The owner's findings 14 to 24: all fixed

| # | Finding | What the app does now |
|---|---|---|
| 14 | Home's share button wasn't used | Removed. Home's app bar has only the menu button and the title. |
| 15 | Date and time chips crowded the Log screen | The chips are gone. "Add set" is narrower and shares its row with a square **date/time button** that opens a **Date and time** dialog (Date, Time, Reset to now, Cancel, Done). A changed time shows an accent dot on the button and the header reads `THIS SESSION · 12/10 18:30`. Six sets now fit above the bottom bar on a 390 × 844 screen. Edit session keeps its chips. |
| 16 | More swipes | One swipe convention for the whole app (section 2.2). |
| 17 | Show that a routine was done | Finishing a routine is recorded. Home shows a text line "▸ Routine **Push day**" above the last workout's cards, **in place of the "DETAILS" label**. The Calendar's day card shows the same line under the date. |
| 18 | Finish workout dialog: buttons the wrong way round | "Finish, keep routine as it was" is now the filled primary button; "Finish and update routine" is outlined below it; then "Keep training". |
| 19 | Switch kg/lb while logging | The Weight card has a small **`kg \| lb` switch** in its header. Choosing a unit converts the number shown (88 lb becomes 39.92 kg) and sets that exercise's own unit, so History and Graph follow. Stored weights and the Settings unit don't change. |
| 20 | Streaks | A streak is consecutive weeks with at least one workout. The current week can't break a streak until it ends. Shown in Statistics and as a floating banner on Home (section 1.4). |
| 21 | A Statistics tool | Tools > Statistics (section 1.4). |
| 22 | Discard a routine started by mistake | While nothing in the workout is done or in progress, the run screen's bottom button is **Discard workout** (danger outline, with a note). It asks first, deletes the workout only and returns to Routines. As soon as a set is added, it turns into Finish workout by itself. |
| 23 | The Categories page was overkill; the chips needed horizontal scrolling | No Categories page or menu item. Exercises has one **filter pill** ("Category: All ▾", accent-filled "Chest ▾" when filtered) that opens a sheet with a radio list; any category is two taps away. Categories are created ("+ New") and renamed (a **Rename** mode) in New/Edit exercise, and hidden or shown in **Settings > Categories**. |
| 24 | Cardio should be its own menu item | Built (section 1.2). |

### 1.2 Cardio: its own area (new)

Cardio replaces sprint 2's unbuilt cardio draft completely (D56, D59).

- **Menu:** Cardio sits between Exercises and Routines. Cardio activities **never appear in Exercises** and have **no categories**.
- **Cardio list (45, empty 46):** a card per activity with its name, when it was last done ("Yesterday", "No sessions yet") and the last session's duration on the right. A "+" button opens **New cardio activity** (47).
- **Fields to log:** Duration is always logged. Each activity also logs any of six **presets** (Distance, Speed, Incline, Level, Heart rate, Calories) and any number of the user's own **custom fields** (name, optional unit, step 0.1, 1, 5 or 10). Fields are toggle chips; custom ones have a pencil that opens the **Custom field** sheet (44). A field can be hidden; its saved values stay in History.
- **A session is one set of values:** a duration and one number per field. No intervals, no sets, no rest timer, no stopwatch.
- **The activity page (29)** has the same three swipeable tabs as an exercise:
  - **Log:** a Duration card (`25:00`, or `1:05:00` from an hour; −/+ change it by a minute; tapping lets the user type `mm:ss`, `h:mm:ss` or plain minutes), one stepper card per field in two columns, a notes field, and a bottom bar with **Finish exercise** and the date/time button. It starts from the last finished session's values.
  - **History:** a card per session with stacked "Label  value" rows.
  - **Graph:** chips for Duration and each field, one point per session.
- **Unfinished sessions:** values are kept as an unfinished session as soon as the duration is at least 1 second; Finish is disabled until then. Setting the duration back to 00:00 removes it. Home's unfinished banner and sheet show cardio as "Stairmaster · 25:00" with its values.
- **Edit cardio activity (30):** name, the Fields to log group, Save changes, Hide activity. No category, unit or rest-time rows.
- **Cardio counts everywhere:** as one exercise on Home, in History (all), on the Calendar, in Statistics (workouts and the ranking) and in streaks. It adds nothing to sets, reps or weight lifted.
- **Routines can include cardio:** the routine picker lists Exercises and Cardio in two groups, and a run moves through cardio activities like any exercise.
- **Units:** the Settings row "Distance and speed" (km or mi) is back; it applies to the Distance and Speed presets. Custom units are never converted.
- **Hidden cardio activities** are restored from Settings > Hidden items, listed with the exercises and tagged "Cardio".

### 1.3 Swipes everywhere (new)

See section 2.2 for the map. Every swipe has a visible alternative (menu, back arrow, tabs, month pills, the Statistics earlier/later buttons, the History date fields).

### 1.4 Statistics and streaks (new)

- **Tools** has a fifth tile, **Statistics** ("Totals and trends"), after Weight.
- **Statistics (39)** is one scrolling page:
  - range chips 4 weeks, 3 months (default), 12 months, All time;
  - a period line with earlier/later buttons (swipes do the same);
  - the **streak card**: current streak, "at least 1 workout a week", best streak; it ignores the range;
  - four **totals** tiles: workouts, sets, reps, lifted (in the Settings unit);
  - a **workouts chart** in the app's lollipop style: per week, month or year depending on the range;
  - **Most trained** with an Exercises | Categories switch: the top five by number of finished sessions, with proportional bars.
- **Streak banner (40):** when finishing an exercise makes the week count for the first time and the streak is 2 weeks or more, a floating card appears at the bottom of Home: a flame, "4-week streak", "You've trained at least once a week for 4 weeks." It fades out by itself after 5 seconds, or on a tap. It has no close button and shows at most once a week.

### 1.5 Smaller changes

- **Calendar month pills** now select a day the way a swipe does: today in the current month, otherwise the 1st. Before, the day card could show a date outside the visible month.
- **Hidden items** lists exercises and cardio activities only; categories moved to Settings > Categories.
- **New exercise** offers only "Reps & weight" and "Reps only", and now has a "None" category chip, as wireframe 4 draws it.

### 1.6 Under the hood, visible only as safety

- **The database was upgraded a second time** on first launch. The upgrade only adds; it was tested against exact copies of the sprint 1 and sprint 2 structures.
- **Backups are now version 3** and still import version 1 and 2 files. They include cardio activities, fields and sessions, and routine completions. The import preview gained "Cardio sessions" and "Routine completions" rows, shown only when the file has any.

## 2. The app after sprint 3

### 2.1 Structure

- **Menu:** Home, Exercises, Cardio, Routines, Tools; Settings at the bottom.
- **Tools:** History, Calendar, Weight, Statistics, Import / Export.
- **Settings:** Theme; Weight; Distance and speed; Rest timer default; Start timer after each set; Unfinished sets; Week starts on; and the DATA card: Import / Export, Categories, Hidden items.
- **Removed screens** (do not bring back): Categories (5), Categories empty (17), Edit category sheet (27).

### 2.2 The swipe convention (NAV-10 to NAV-18, D49)

"Hard right" is an edge swipe from the left edge; "soft" is a normal horizontal swipe in the content. Right always means earlier, left later. **Every future page must declare which type it is** and follows this table.

| Page type | Hard right | Soft left / right |
|---|---|---|
| Main page (Home, Exercises, Cardio, Routines, Tools, Settings) | opens the menu | neighbouring main page, in menu order, no wrap |
| Detail page (anything with a back arrow or X) | back, the same as the arrow or X | nothing |
| Tabbed (exercise, cardio activity, Weight) | back | previous / next tab |
| History (all) | back to Tools | earlier / later week |
| Calendar | back to Tools | previous / next month |
| Statistics | back to Tools | earlier / later window |

- Scrollable things win: a drag on a scrollable chart, the month pills or the range chips scrolls them.
- Nothing swipes while the menu, a dialog or a sheet is open.
- On phones with gesture navigation the system's own edge swipe is Back, and the app doesn't add a second one.
- **Feedback:** main pages and tabs slide; period swipes (week, month, window) have no slide: the content just updates. No wireframe covers swipe feedback.

## 3. Decisions made during the sprint

### 3.1 Scope and behaviour (owner)

- **Sprint 3 = findings 14 to 24 plus cardio** (D46). Statistics is in scope; it is not the parked "personal records".
- **Cardio is its own area** (D59), with preset plus custom fields and one set of values per session (D56).
- **Categories: no page, a filter** (D58). Renaming and hiding are rare for the owner, so they live in New/Edit exercise and Settings.
- **The routine line is plain text, not a badge** (D50), and replaces "DETAILS". A routine counts as done when Finish workout is pressed with at least one exercise done, even if others were skipped.
- **Streaks:** weeks with at least 1 workout (one fixed number), shown in Statistics and as the 5-second Home banner (D53).
- **The `kg | lb` switch sets the exercise's own unit** (D52). The owner described the problem; the agent proposed this and the owner confirmed it.
- **Discard workout** only while nothing is done or in progress (D55).

### 3.2 Assumptions from the sprint 3 spec (built as written, A40 to A60)

The owner has not explicitly confirmed these; they are easy to change:

- The banner needs a streak of at least 2 weeks and shows once a week.
- A workout belongs to the week of its last exercise.
- Statistics defaults to 3 months. The Most trained ranking counts finished sessions and includes hidden exercises and cardio activities.
- The category filter is a single choice, applies on tap and resets to All each time Exercises is opened.
- A new category from "+ New" is selected for the exercise being edited.
- Names are unique across exercises and cardio activities together.
- Cardio has no stopwatch; the user types or steps the duration.

### 3.3 Calls the agent made where the documents were unclear (reported in each phase; the owner raised no objection)

- **Reset to now on a resumed unfinished exercise** goes back to when its first set was added, not to the current time, so the changed dot disappears (Q22 asks whether to keep this).
- **Statistics, All time** runs from the first logged exercise to the current month, and the earlier button stops at the first logged exercise instead of paging back through empty windows.
- **Statistics axis:** five y ticks with rounded steps; x labels thin out when crowded; the newest label is always drawn.
- **History (all) swipes** move both dates by 7 days and never go past today. **Calendar swipes** select today in the current month, else the 1st.
- **Cardio inputs:** "+" on an empty field starts at one step, "−" is disabled while it's empty, and Heart rate takes whole numbers only. A session can't exceed 24 hours.
- **Edit cardio activity** changes nothing until Save changes; Close discards without asking, like Edit exercise (Q23).
- **The Calendar shows a routine line on the day the workout was finished.** A run finished after midnight therefore lands on the next day (Q25).
- **Dialogs stay vertically centred**, as in sprints 1 and 2.

## 4. Open questions for the owner

Mostly small behaviour questions; a few touch the look.

| # | Question | Design impact |
|---|---|---|
| Q22 | Reset to now on a resumed unfinished exercise: back to its start (built) or literally now? | the changed dot |
| Q23 | Should Edit exercise, Edit routine, Edit weight entry and Edit cardio activity ask "Discard changes?" when closed with changes, like Edit session does? Today an X or edge swipe closes them silently. | one more dialog on four screens |
| Q24 | A routine deleted mid-workout: the run continues as "Workout" and records no routine line. OK? | Home and Calendar line |
| Q25 | A routine finished after midnight: show its line on the finish day (built) or on the workout's day? | Calendar day card |
| Q26 | Statistics chart: "0" sits below the baseline as wireframe 39 draws it. Should the labels sit on their grid lines like the exercise graph? | chart axis |
| Q27 | Old hand-made sprint 2 cardio rows (the owner has none). | none |
| Q28 | A routine run with finished exercises that expires after 12 hours records no completion, so Home shows "DETAILS" instead of the routine line. Record one? | Home line |
| Q19 | Import the owner's 3 old Stairmaster sessions through the conversion script, now that cardio exists? | none |
| Q1, Q3, Q4, Q6, Q12 | Release items: final name, package id and icon; privacy policy URL; Play testing; backup reminders; Android cloud backup. | name, icon, store assets |

## 5. Owner testing still owed

Everything was tested automatically and on an emulator, but the emulator can't show 3-button navigation and has no sound. The owner's phone checks (also in `KNOWN_ISSUES.md`):

1. Swipes: every row of the table in 2.2, with 3-button navigation.
2. Log screen: six or more sets at their font size; the date/time dialog and the dot; kg/lb on Bench Press.
3. Category filter, rename and hide.
4. Discard and Finish workout; the routine line on Home and the Calendar.
5. The streak banner at a week boundary.
6. A full cardio walkthrough (create, log, kill the app, resume, finish, edit, routine).
7. Export and import across a reinstall.

New findings will start at number 25 in `TEST_NOTES.md`.

## 6. Ideas for later

### 6.1 Parked by the owner (D46)

- **Backup safety:** a "last backup" indicator or a reminder (Q6).
- **Analysis and personal records.**
- **Routines:** targets (sets, reps, weights per exercise), routine history, duplicating a routine, creating an exercise from the picker.
- **Categories:** a multi-select filter; remembering the filter.
- **Streaks:** a setting for the weekly minimum; per-exercise streaks.
- **A cardio stopwatch.**
- **Content and release:** preset exercises and tutorials; release readiness (store listing, icon, name); iOS.

### 6.2 Gaps noticed during the sprint

- **No light-mode wireframes exist.** Light was judged against the colour tokens, which led to several fixes (see the design notes).
- **Statistics' range chips don't fit at 390 dp** ("All time" is cut off; the row scrolls).
- **Edit screens differ in how they close:** Edit session asks before discarding changes, the other edit screens don't (Q23). The edge swipe makes this easier to hit.
- **Unfinished-session wording** mixes "exercise" and "session" for cardio (the button reads "Finish exercise" on a cardio activity, as drawn).
- **Backup** remains the only way to move to a new phone, and the file is not encrypted. It now also holds cardio data and routine completions.

## 7. Planning advice for sprint 4 (suggestions, not decisions)

- Start with the owner's phone results (section 5).
- Decide Q23: it is small, and the edge swipe now closes edit screens silently.
- Backup safety is the largest remaining risk for a local-only app; the export already exists, so a reminder or a "last backup" line is cheap to design.
- Consider a pass over the wireframes to absorb the accepted differences and the screens built without a wireframe (`SPRINT3_DESIGN_NOTES.md`), and to add light-mode artboards for at least the busiest screens.
