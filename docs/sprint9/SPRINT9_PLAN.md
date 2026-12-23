# Sprint 9 plan

Phases are named Z0 to Z8 (the letter after sprint 8's Y). Do them **in order**, one per session (two small ones at most). Every phase ends with `dart format .`, `flutter analyze` and `flutter test` clean, a commit "phase Z<N>: <summary>", updated statuses in `docs/TEST_NOTES.md`, and the six-part report.

**Before Z1:** version 0.8.0 (sprint 8) was not uploaded when these documents were written (last commit seen: 15 December 2026). Upload it first, so testers use sprint 8 while sprint 9 is being built. Findings from it become test notes from #63.

**Goal.** Rate a finished routine and look back at it, show several workouts of one day clearly, let a running routine follow the order you really train in, put running items on top, give 3 seconds before a hold, and rework the Weight page. The ads stay mock. **Out of scope (a later sprint):** real ads, the one-time purchase, Play billing, the legal and tax steps. Do not change the streak reminders. Log requests in the parked list in `docs/DECISIONS.md`.

| Phase | Title | Rules | TEST_NOTES |
|---|---|---|---|
| Z0 | Documents and code checks (no code) | all | all (added) |
| Z1 | The rating: schema, backup and the rating page | RATE-1 to RATE-6, BKP-8, REL-18 | |
| Z2 | The Finished Routine page | RATE-7 to RATE-12 | |
| Z3 | Calendar and Home by routine (first upload) | RATE-13, CAL-6 to CAL-10, HOME-14 to HOME-18, REL-19 | |
| Z4 | The routine order and running items on top | FIX-61, ROUT-18 to ROUT-22, LIVE-1 to LIVE-6 | 61 |
| Z5 | The stopwatch lead-in and the Statistics fixes (second upload) | TIME-15 to TIME-20, FIX-59, FIX-60 | 59, 60 |
| Z6 | Weight: measurements as cards | FIX-62, BODY-8 to BODY-14 | 62 |
| Z7 | Weight: the new graph | BODY-15 to BODY-23 | |
| Z8 | Polish, retest and final review (last upload) | LOOK-8, LIGHT-6, FIX-40 (owner recheck) | 40 |

**Dependencies.** Z2 needs the stored rating from Z1. Z3 needs the page from Z2, because its cards open it. Z4 to Z7 do not depend on the others, except that Z7 follows Z6 on the same page. **No phase is cut.** If a phase overruns, say so in the report and continue.

**Upload rhythm.** Upload to the closed test after Z3, Z5 and Z8, each with a higher build number than the last one (REL-19).

**Schema work.** One small additive change (`DATA_MODEL_V9.md`): two nullable columns on the routine completion. The agent **stops and asks before the migration**, at the end of Z0.

## Z0. Documents and code checks (no code changes)

**Work**
1. Merge `docs/sprint9/*` into `docs/PRODUCT_SPEC.md`, `docs/DATA_MODEL.md`, `docs/SCREENS.md`, `docs/DESIGN_TOKENS.md` (the new line chart, star sizes), `docs/DECISIONS.md` (sprint 9 decisions get the next free `D` numbers), `docs/TEST_NOTES.md` (items 59 to 62), `docs/WIREFRAME_SAMPLE_DATA.md` (the sprint 9 appendix) and `docs/wireframes/README.md` (screens 170 to 195 and the changed screens). Update `CLAUDE.md`. Keep the meaning identical. Do **not** edit the sprint 6, 7 and 8 documents. `EXPORT_FORMAT.md` changes only after the owner agrees to the schema plan. Where a sprint 9 rule replaces an older one (D44, CAL-4 and CAL-4', the Body fat prefill in BODY-2, the graph in BODY-5, the dot position), mark the old one with a pointer to the new one.
2. Answer these read-only code checks, each with a recommendation. The notes in brackets are what was seen in the repo on 15 December. Confirm them.
   1. Where do the rating and the note go? (`routine_completions`; `RunRepository.finish` already returns the completion.) What does the migration look like, and what changes in the backup? (RATE-5, BKP-8)
   2. Which paths end a run, and which of them record a completion: Finish workout, "Finish it and start", expiry, a deleted routine? (`run_flow.dart`, `drift_run_repository.dart`) Which must open the rating page? (RATE-1)
   3. Can the new-record sheet or the celebration still be showing when Finish workout is tapped? (RATE-1)
   4. Which completions still have no run link after the sprint 8 migration, including runs from an imported older backup? Is the time window enough for them? (RATE-12)
   5. What do Home and the Calendar use today to find the routine: one completion on Home (`forWorkout`), names per finish date in the Calendar (`CalendarRules.daySummary`)? What must change for several runs? (CAL-7, HOME-15, HOME-18)
   6. How does a session look whose run is still active or has no completion? (CAL-10)
   7. Who reads the run order today: `RunRules.nextUp`, `nextToDoAfter`, `neighbours`, the progress bar, the superset blocks? Where does the finish time per exercise come from (`ActiveRun.done` is only a set of ids)? (ROUT-18 to ROUT-22)
   8. What does the Exercises and Cardio list query read, and what does it cost to add drafts and the running hold? Which draft time says when it was started? (LIVE-2, LIVE-3)
   9. Can a hold simply start in the future (`Hold.startedAtMillis`)? What do the elapsed time, `HoldRules.nextSound`, the goal schedule, the ongoing notification, the stored hold and the back button do before the start? What happens when the app goes to the background within the 3 seconds? (TIME-15 to TIME-20)
   10. Which screens use the shared lollipop chart, and what limits the dot at the top and the baseline, also when it scrolls? (FIX-60)
   11. How are extra measurements stored and stepped, and can the Body fat stepper card be reused for all of them? (BODY-8, BODY-12)
   12. What is the limit of the notes field? (RATE-5)
3. List anything ambiguous or contradictory in the sprint 9 documents.
4. Propose the **schema plan** and stop for the owner's decision.

**Acceptance:** a list of changes per file, the check findings, the schema plan, and no code diff. Stop so the owner can read it. If a check changes the scope, ask first.

## Z1. The rating: schema, backup and the rating page

**Work:** RATE-1 to RATE-6, BKP-8, REL-18.

**Acceptance**
- The migration follows the owner's decision, changes no shipped step, and has tests from every older version. Old completions are unrated.
- A backup round trip keeps the score and the note. Every older fixture still imports.
- Finish workout opens the rating page (boards 170, 171) with and without the Finish dialog. A widget test covers each case where it must **not** appear (RATE-1).
- Skip alone when nothing is entered, Save and Skip otherwise. Both go to Home. Note only, score only, both, and neither are tested.
- The stars are operable with TalkBack and have 48 dp targets. The page works with the keyboard open and at font scale 1.3.
- The version is 0.9.0.

**Device check (owner):** finish a routine. The order is: finish animation, a record sheet if there is one, Finish workout, then the rating page. Rate it with a note. Finish another one and skip.

## Z2. The Finished Routine page

**Work:** RATE-7 to RATE-12.

**Acceptance**
- Boards 172, 173 and 174: the header lines, the rating card, the stat cards, the exercises with RECORD marks, the unrated state and the edit state.
- In the sample the four cards read 3, 15, 181 and 4,370 kg.
- Tests: a session saved late appears on the page and changes neither the times nor the rating; a completion without a link uses its time window; a deleted session disappears; Clear rating keeps the note.
- Tapping an exercise opens its History. Until Z3 the page is reachable through a debug route or the seeder.

**Device check (owner):** none before Z3.

## Z3. Calendar and Home by routine (first upload)

**Work:** RATE-13, CAL-6 to CAL-10, HOME-14 to HOME-18, REL-19.

**Acceptance**
- One pure function in `domain/`, tests first, groups sessions by run. Home, the Calendar and the page use it (HOME-18).
- Boards 175 to 180: the date heading, one card per run (earliest first), the loose exercises last, the start time only with two or more routines, "Exercises" on a day without a routine.
- Home: one line per run (newest first), Other exercises last, stars, no chevron, a 44 dp tappable line. A workout without a routine is pixel-identical to today.
- In the mixed sample Home shows 7 exercises, 28 sets, 301 reps and 7,622 kg.
- Tests: two runs of the same routine on one day; two routines more than 4 hours apart (two cards in the Calendar, one block on Home); cardio inside a routine and cardio alone; a run with sessions on two days; an active run; a deleted routine; the sprint 8 late-save data still gives 7 exercises and 24 sets.

**Device check (owner):** look at days with a routine and extra exercises in your own Calendar. Open an old routine from there and rate it. Upload the build.

## Z4. The routine order and running items on top

**Work:** FIX-61, ROUT-18 to ROUT-22, LIVE-1 to LIVE-6.

**Acceptance**
- Pure functions, tests first: the display order and the next exercise, always the same as NEXT UP.
- With the sample routine: finishing Horizontal Seated Leg Press first opens **Ab Machine**, and the page looks like board 194. The later state looks like board 195.
- Tests: skip and Undo, the pencil and finishing again, a swapped exercise, an exercise added for today, a superset with one member done, with one skipped and with one never logged, a draft that is still to do.
- The saved routine keeps its order after both Finish choices, and a different order alone does not open the Finish dialog.
- Boards 184 to 186: running items on top with their text. Search and the category filter still apply. The lists update when a draft starts, is finished, discarded or expires.

**Device check (owner):** start a routine with the second exercise and see what comes next. Leave an exercise unfinished and look at the Exercises list, also the next day.

## Z5. The stopwatch lead-in and the Statistics fixes (second upload)

**Work:** TIME-15 to TIME-20, FIX-59, FIX-60.

**Acceptance**
- Boards 181, 182 and 183. The hold's start timestamp is the end of the countdown, and every derived time follows from it (unit tests with the fake Clock).
- Start now, Cancel (nothing saved, no result view), minimize, and the app in the background during the countdown are tested. The notification appears only at the real start.
- It works for Time only, Time and weight, no goal, and a timed member of a superset. The rest timer and cardio are unchanged.
- The Statistics switch looks like board 193 for both options. The dots are centred in Statistics, the exercise graph and the cardio graph, including a value on the top line, a value of 0 and a scrolling chart.

**Device check (owner):** start a Dead Hang and listen for three short beeps and one longer one. Try Cancel, Start now, silent mode, and locking the phone during the countdown. The emulator has no audio. Upload the build.

## Z6. Weight: measurements as cards

**Work:** FIX-62, BODY-8 to BODY-14.

**Acceptance**
- Boards 187, 188, 189 and 192, and Edit entry with the same cards.
- Pure functions, tests first: which cards a new entry opens with (the last 3 entries), their order, and the "Last" value.
- Tests: an entry with only a weight; a card left at "–" is not saved; "Last" fills in; removing Body fat; 2, 3, 4 and 5 cards; custom ones with the same name and another unit; an untouched value keeps its stored number in Edit entry; WARN-6 still works.
- No measurement is stored that the user did not enter.

**Device check (owner):** save an entry with Muscle mass, then open a new one: the card is there at "–". Save without touching it and check in History that it was not stored.

## Z7. Weight: the new graph

**Work:** BODY-15 to BODY-23.

**Acceptance**
- Pure functions, tests first: the range, the 7-day average, the weekly and monthly points, the scale and the change. Use `weight_sample.csv`.
- Boards 190 and 191. With the sample: 3M shows +3.2 kg, and 1Y shows "Since 24 Feb" and +11.1 kg.
- It never scrolls sideways, no date label is cut off, and a tap shows the nearest point. The tab swipe still works when it starts on the chart.
- Tests: no entry in the range, one entry, two entries on one day, the two week gap in August, more than 2 years, lb, and every kind of measurement.

**Device check (owner):** look at your own weight in each range, and tap a few points.

## Z8. Polish, retest and final review (last upload)

**Work:** a fidelity pass over every new and changed screen, a retest of findings 59 to 62, and new findings from #63. FIX-40 gets no code change: the owner reports whether the clumsy swipes recur.

**Acceptance**
- Findings 59 to 62 are marked `fixed` with proof.
- All sprint 9 screens match their wireframes in each of the eight palettes (roles, not hex values), with ads on and off (except the stopwatch), at 360 and 412 dp, at font scale 1.3, above a 48 dp bottom inset, and with TalkBack on the new controls (the stars, the routine lines and cards, the lead-in, the card ×, "Last", the graph ranges).
- The final report lists every PROPOSED item that was built and where the app differs from the boards.

## Coverage

Every TEST_NOTES item 40 and 59 to 62, and every rule ID in `SPEC_CHANGES.md`, appears in a phase above.
