# Sprint 2 decisions, assumptions and open questions

Entries are ready to paste into `docs/DECISIONS.md` (numbering continues from sprint 1: decisions D32 on, assumptions A15 on, questions Q13 on). In phase S0 the agent pastes them in and keeps the rest of `DECISIONS.md` as is.

## 1. Decided by the owner

| # | Decision |
|---|---|
| D32 | **Sprint 2 goal:** the app has every function the owner personally uses. **Out of scope:** release readiness, preset exercises and categories, tutorials, and Analysis / personal records (all deferred). The old-app import is already done and only has to keep working (version 1 backups must import). |
| D33 | **Cardio logging is in.** The owner wants it to work "like exercises, but with changing fields, always with duration". Model: a cardio exercise chooses its fields from a catalog; a session is one or more intervals (CARD-1 to CARD-15). The agent's proposal was accepted. |
| D34 | **Routines are in, and flexible.** Like the old app (a set of exercises one after another), plus: exercises can be skipped, swapped for a substitute and added on the fly during a workout, and the routine can optionally be updated afterwards (ROUT-1 to ROUT-13). The owner's old routine screens (a routine screen with its exercise list, "last completed" and a play button; an exercise screen with previous/next arrows) were reviewed on 2026-10-15 and are reflected in ROUT-14 and ROUT-15 and wireframes 37 and 38. |
| D35 | **Home "+" button removed** (N1). |
| D36 | **Rest timer:** returns to idle at zero; Finish exercise resets it; Add set auto-start can be switched off in Settings; an ongoing countdown notification while it runs, swipe-away accepted on Android 14+ (N2, N10, N11, N13, N7). |
| D37 | **Rest time per exercise** (N3). Saved when minus/plus is used while the timer is idle; running adjustments are one-off. The way back to the Settings default is a **"Use default rest time" button in Edit exercise**. |
| D38 | **Weight unit per exercise** (N4): Settings unit by default, or kg or lb per exercise. Changing it later is allowed and is display only. **Body weight follows Settings.** Totals stay in the Settings unit. |
| D39 | **Set-by-set prefill** (N9): set *k* starts from the last session's set *k*, and set *k+1* again from the last session's set *k+1* even if the owner changed set *k*. |
| D40 | **Exercise tabs:** swipe between Log, History, Graph, all alive at once (N8, N12). Swiping between main drawer pages stays out of scope. |
| D41 | **Bottom inset bugs** fixed in `AppScaffold` (N5, N6). |
| D42 | **Backup format becomes version 2**, importing versions 1 and 2. `EXPORT_FORMAT.md` is replaced by `EXPORT_FORMAT_V2.md` (also fixes the stale name-merge rule). |
| D43 | **Database schema version 2**, additive, with migration tests. |
| D44 | **Inside a routine run, Finish exercise goes straight to the next exercise to do** (the old app's sequential flow); the run screen is shown only when nothing is left to do. Previous and next arrows (ROUT-15) move without finishing. |

## 2. Assumptions made by the spec author (please confirm)

| # | Assumption | Rule |
|---|---|---|
| A15 | One global **"Distance and speed"** setting (km and km/h, or mi and mph) rather than per exercise, default km. Per-exercise distance units can come later if needed. | CARD-4 |
| A16 | Metric values are **optional per interval**; an untouched field saves nothing. Only duration is required. | CARD-3, CARD-6 |
| A17 | **Finish exercise** resets the rest timer; **Save as finished** from the Home sheet does not. | TIMER-11 |
| A18 | The ongoing notification's title is "Rest · {exercise}". | TIMER-12 |
| A19 | **One active routine run** at a time; starting another asks first. Hidden exercises are left out when a run starts. | ROUT-4 |
| A20 | A run with no activity for **12 hours** is discarded silently (its entries stay). | ROUT-10 |
| A21 | "Update routine" = the run's items in order, without skipped ones, swaps applied, added items appended. A one-off skip is only removed if the owner chooses "Finish and update routine". | ROUT-9 |
| A22 | The swap/add picker **excludes exercises already in the run**; an exercise appears at most once per routine. | ROUT-5, ROUT-7 |
| A23 | **Cardio exercises have no rest timer** and no weight unit. | CARD-6, CARD-14 |
| A24 | History shows saved values even for a metric that has since been turned off. | CARD-9 |
| A25 | A cardio entry counts as one exercise in Home's "exercises" tile, adds nothing to sets, reps or lifted, and groups into workouts like any entry. | CARD-12 |
| A26 | Routines are hard-deleted (confirmation dialog); they carry no history. | ROUT-3 |
| A27 | Cardio graph: additive metrics (duration, distance, calories) plot the session **total**, the others the session **maximum**. | CARD-10 |
| A28 | *(replaced by D44)* Finish exercise inside a run goes to the next exercise to do; when none is left it returns to the run screen. Outside a run it goes to Home. | ROUT-5 |
| A29 | Tapping an exercise card on the Routine screen starts the run **at that exercise**; the play button starts at the first. | ROUT-14 |
| A30 | The ‹ and › buttons only move; they never mark an item Skipped or Done. Items still To do at Finish workout count like skipped ones for the "update routine" question. | ROUT-15, ROUT-9 |
| A31 | The old routine screen's overflow menu (three dots) is not carried over; Delete is in the editor. | ROUT-14 |

## 3. Not wireframed (to be built minimally, logged by the agent)

See `SCREENS_SPRINT2.md`, "Not wireframed".

## 4. Open questions for the owner

| # | Question | Needed by |
|---|---|---|
| Q13 | *(answered 2026-10-15: old routine screens received and reflected in ROUT-14, ROUT-15.)* What did the old routine screen's three-dot menu contain? Only relevant if it held something you used. | Phase S8 start |
| Q14 | Do you want the **3 old Stairmaster sessions** imported later? It needs a small addition to the conversion script (duration only). | after S7 |
| Q15 | Is a **level** field enough for the stair machine, or do you also log something else (floors, steps)? The catalog is: distance, speed, incline, level, heart rate, calories. | Phase S7 start |
| Q16 | Sprint 1's open items remain: Q1 (app name, package id, icon), Q3, Q4, Q6, Q12. They are out of scope for sprint 2 (release readiness) but not forgotten. | later |

## 5. Deviations and findings log (agent fills this in)

| Date | Phase | Rule / doc | What changed and why |
|---|---|---|---|
| | | | |

## 6. Parked for after sprint 2

Analysis and personal records (owner: skip for now); release readiness (store listing, privacy URL, icon, package id); preset exercise and category library; tutorials; routine targets (sets, reps, weights per exercise); routine history or showing the routine name on Home's last workout; backup reminders; ads and the remove-ads purchase; swiping between main pages; localised date pickers; iOS.
