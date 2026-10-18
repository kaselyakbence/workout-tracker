# Sprint 3 decisions, assumptions and open questions

Entries are ready to paste into `docs/DECISIONS.md`. Numbering continues from sprint 2: decisions from **D46**, assumptions from **A40**, questions from **Q18**. If the numbers already in `DECISIONS.md` differ, the agent renumbers on paste and keeps the references in the other sprint 3 documents consistent.

## 1. Decided by the owner

| # | Decision |
|---|---|
| D46 | **Sprint 3 scope:** the owner's phone-testing items (TEST_NOTES 14 to 24) and **cardio, redesigned**. Backup safety (reminder or "last backup") and Analysis / personal records stay parked. The **Statistics tool** (TEST_NOTES 21) is in scope; it is not the parked "personal records". The sprint 2 phone checks all passed (2026-10-18). |
| D47 | **Home's share button is removed.** |
| D48 | **Date and time on the Log screen move into a modal** opened from a button beside Add set. |
| D49 | **Swipe convention** (NAV-10 to NAV-18): hard right = edge swipe (menu on main pages, back on detail pages), soft left/right = neighbouring page, tab or period. Applies to future pages too. Hard right from an exercise opened via a routine behaves like the back arrow. Statistics soft swipes shift its window by its own length. Main-page order: Home, Exercises, Cardio, Routines, Tools, Settings. |
| D50 | **A finished routine is recorded** and its name shown on Home's last workout and in the Calendar day card, as a **plain text line** (not a badge). Home shows the "DETAILS" label only when there is no routine line. "Done" = Finish workout with at least one exercise done, even if others were skipped. |
| D51 | **Finish workout dialog:** "Finish, keep routine as it was" is primary; "Finish and update routine" secondary. |
| D52 | **A `kg \| lb` switch on the Weight card** converts the number and **sets the exercise's own unit** (the owner described the problem; this solution was proposed by the agent and confirmed). |
| D53 | **Streaks = consecutive weeks with at least 1 workout** (one constant). Shown in Statistics and as a **floating banner at the bottom of Home that disappears by itself after 5 seconds**. |
| D54 | **Statistics tool:** totals (workouts, sets, reps, volume), workouts per week and month as a chart, most trained exercises and categories, and the streak. |
| D55 | **Discard workout** is available only while nothing in the run is done or in progress. |
| D56 | **Cardio v2:** fields are a **preset list plus the owner's own custom fields**; a session is **one set of values** (no intervals). |
| D57 | **Database schema v3** and **backup format v3** (reads v1, v2 and v3). `EXPORT_FORMAT.md` is replaced by `EXPORT_FORMAT_V3.md`. |
| D58 | **Categories: no page, a filter.** The Categories page, menu item, empty state and Edit category sheet are removed. Exercises gets a **category filter pill and sheet**; categories are **created and renamed in New/Edit exercise**; **hide and show moves to Settings > Categories**. Renaming and hiding are rare for the owner. |
| D59 | **Cardio is its own area**: its own menu item and list, **not part of Exercises**, **no categories**; cardio sessions **count everywhere** (Home, History, Calendar, Statistics, streaks); **routines can include cardio activities**. |

## 2. Assumptions made by the spec author (please confirm)

| # | Assumption | Rule |
|---|---|---|
| A40 | The **streak banner** appears only when the streak (including this week) is at least 2 weeks, once per week, when finishing an exercise makes the week qualify. | STREAK-4 |
| A41 | A workout belongs to the week of its **last entry's local date**. | STREAK-1 |
| A42 | **Statistics** defaults to **3 months**; windows are whole weeks, months or years ending with the current one; chart buckets are weeks (4 weeks, 3 months), months (12 months), years (All time). | STATS-2, 3, 5 |
| A43 | The **ranking counts finished sessions**, includes hidden exercises and categories and cardio activities (Exercises tab only), and leaves entries without a category out of the Categories ranking. | STATS-6 |
| A44 | A workout **belongs to a routine completion** when its latest entry's finish time falls inside the completion's window; the most recent completion wins. | HOME-2' |
| A45 | **History (all) swipes move both dates by 7 days**, keep the range length and never go past today. | NAV-14 |
| A46 | After a **Calendar swipe** the selected day is today (current month) or the 1st. | NAV-14 |
| A47 | The **category filter** is a single choice, applies and closes on tap, lists categories alphabetically (zero-count ones too, hidden ones not) and **resets to All** each time the Exercises screen is opened. | CAT-2 |
| A48 | A **newly created category** (from "+ New") is selected for the exercise being edited. | CAT-3 |
| A49 | **Rename mode** in the category chips hides "+ New" and shows pencils on the categories; "None" cannot be renamed. | CAT-4 |
| A50 | **Hidden items** lists hidden **exercises only**; categories are shown or hidden with the switches in Settings > Categories. | CAT-5 |
| A51 | A **custom cardio field** has a name of 1 to 30 characters (unique per activity), an optional unit of up to 12 characters, a step of 0.1, 1, 5 or 10, numeric values only, no unit conversion. | CARDIO-3 |
| A52 | A **cardio draft** exists once the duration is at least 1 second; Finish is disabled until then. | CARDIO-7 |
| A53 | Cardio **prefill** comes from the most recent finished session (duration and all visible fields). | CARDIO-6 |
| A54 | **No stopwatch** for cardio (the user enters the duration); can be added later. | CARDIO-5 |
| A55 | **Hiding a cardio field** keeps its values and they still show in History. A hidden cardio activity is restored from Hidden items. | CARDIO-4, 13 |
| A56 | **Names are unique across exercises and cardio activities** together. | CARDIO-13 |
| A57 | Switching the unit with the **`kg \| lb` switch** also converts a value being typed; Edit exercise's "Settings (...)" option undoes it. | UNIT-13 |
| A58 | Date and time **"changed" marker**: a draft counts as changed when `performedAt` differs from `createdAt` by at least a minute. | LOG-12 |
| A59 | The sprint 2 `cardio_intervals` table (never populated) is dropped; the `cardio_metrics` column stays unused to avoid a table rebuild. | DATA_MODEL_V3 |
| A60 | The routine picker (and swap sheet) lists **exercises and cardio activities in two groups**. | CARDIO-12 |

## 3. Not wireframed (to be built minimally, logged by the agent)

See `SCREENS_SPRINT3.md`, "Not wireframed".

## 4. Open questions for the owner

| # | Question | Needed by |
|---|---|---|
| Q18 | *(answered 2026-10-18: all sprint 2 phone checks pass.)* | closed |
| Q19 | **Old Stairmaster sessions** (3, duration only): import them later through the conversion script once cardio exists? | after cardio |
| Q20 | What did the old routine screen's three-dot menu contain (only relevant if you used it, for example duplicating a routine)? Not carried over. | when relevant |
| Q21 | Sprint 1 and 2 open items remain out of scope but not forgotten: Q1 (name, package id, icon), Q3, Q4, Q6 (backup reminders), Q12. | later |

## 5. Deviations and findings log (agent fills this in)

| Date | Phase | Rule / doc | What changed and why |
|---|---|---|---|
| | | | |

## 6. Parked for after sprint 3

Backup safety (a "last backup" indicator or reminder, Q6); Analysis and personal records; routine targets and history; routine duplication and creating an exercise from the picker; multi-select category filter; remembering the filter; a streak minimum setting (N is a constant); per-exercise streaks; a cardio stopwatch; preset exercises; tutorials; release readiness; iOS.
