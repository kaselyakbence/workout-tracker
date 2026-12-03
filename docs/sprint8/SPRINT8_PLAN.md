# Sprint 8 plan

Phases are named Y0 to Y8 (the letter after sprint 7's X). Do them **in order**, one per session (two small ones at most). Every phase ends with `dart format .`, `flutter analyze` and `flutter test` clean, a commit "phase Y<N>: <summary>", updated statuses in `docs/TEST_NOTES.md`, and the six-part report. **Y1 is different: it is an investigation, it changes no production code, and it ends with a report and a full stop.**

**Goal.** Fix the Home "last workout" bug, warn about unusual values, add **timed exercises** with a stopwatch, a shared **typed-time pop-up**, **cardio intervals** and **supersets**. The ads stay mock. **Out of scope (a later sprint and `GO_LIVE.md`):** real ads, the one-time purchase, Play billing, the legal and tax steps, weekly-schedule reminders, milestone badges. This sprint is features and fixes only. Log requests in the parked list in `docs/DECISIONS.md`.

| Phase | Title | Rules | TEST_NOTES |
|---|---|---|---|
| Y0 | Documents, code checks and owed items (no code) | all | all (added) |
| Y1 | Home bug: investigate and report (no fix, then stop) | FIX-58 | 58 |
| Y2 | Home fix (only after the owner approves) and the typed-time pop-up | HOME-1 to HOME-5, POP-1 to POP-5 | 58 |
| Y3 | Unusual-value warnings (first upload) | WARN-1 to WARN-10, REL-16, REL-17 | |
| Y4 | Timed exercises: the model, the Time card, records and presets | TIME-1 to TIME-4, TIME-14, PR-15 to PR-17, PRE-18, PRE-19 | |
| Y5 | The stopwatch, the sounds and the notifications (second upload) | TIME-5 to TIME-13, PRIV-8 | |
| Y6 | Cardio with intervals | INT-1 to INT-12 | |
| Y7 | Supersets (third upload) | SSET-1 to SSET-10 | |
| Y8 | Polish, retest and final review (last upload) | LOOK-7, LIGHT-5, FIX-40 (owner recheck) | 40 |

FIX-40 is parked: no code change, and the owner rechecks it during Y8. **Dependencies.** Y1 comes first because its answer may change how drafts and routine runs are modelled, which Y6 and Y7 build on. Y2 needs the owner's approval of the Y1 report and builds the pop-up that Y4, Y5 and Y6 reuse. Y3 is independent of the timed work but needs the pop-up only for the cardio duration (a value typed there is checked). Y4 needs Y2. Y5 needs Y4 and Y2. Y6 needs Y2 and Y3 (the totals sheet carries a warning). Y7 needs Y4 (a timed member) and the rest timer from Y2. **No phase is cut.** If a phase overruns, say so in the report and continue.

**Upload rhythm.** Upload a separate build to the closed test after Y3, after Y5, after Y7 and after Y8. Every upload needs a higher build number than the last one (REL-17).

**Schema work.** This sprint will probably need a schema change (`DATA_MODEL_V8.md`). The agent **stops and asks before any migration**, as in earlier sprints. The decision is taken at the end of Y0, because it touches Y4, Y6 and Y7.

## Y0. Documents, code checks and owed items (no code changes)

**Work**
1. Merge `docs/sprint8/*` into `docs/PRODUCT_SPEC.md`, `docs/DATA_MODEL.md`, `docs/SCREENS.md`, `docs/DESIGN_TOKENS.md` (add the `warning` and `warningTint` roles), `docs/DECISIONS.md` (sprint 8 decisions get the next free `D` numbers), `docs/TEST_NOTES.md` (item 58 from `TEST_NOTES_ADDITIONS.md`), `docs/WIREFRAME_SAMPLE_DATA.md` (the sprint 8 appendix from `SAMPLE_DATA_SPRINT8.md`) and `docs/wireframes/README.md` (screens 114 to 169 and the changed screens). Update `CLAUDE.md`. Keep the meaning identical. Do **not** edit the sprint 6 and sprint 7 documents. `EXPORT_FORMAT.md` changes only as `DATA_MODEL_V8.md` says, after the owner agrees. Keep `PRIVACY_POLICY.md`, `PRIVACY_POLICY_LIVE.md`, `PALETTES.md` and `GO_LIVE.md` from sprint 7, and replace `GO_LIVE.md` by the sprint 8 version (the text now says "a later sprint").
2. Answer these read-only code checks, each with a recommendation:
   1. How are sets and sessions stored today (columns for reps, weight, the bodyweight flag)? What would a time set need (a duration, a count mode), and does it need a schema change? (TIME-1 to TIME-4, TIME-14)
   2. What is the current schema version and the backup version? Which of the changes in `DATA_MODEL_V8.md` need a migration, and can the backup stay additive (older files still import)? (all)
   3. How does the app post notifications today (rest timer): the package, the channel, the sound and vibration, and does it use a foreground service, a chronometer or a keep-awake call? What would an ongoing stopwatch notification with a Stop action need, and which permission? (TIME-6, TIME-7, TIME-12, PRIV-8)
   4. How does Home pick the "last workout", and how do Calendar and History group a day? (FIX-58, HOME-1 to HOME-5) This is only a pointer: the full answer is Y1.
   5. How is the rest timer started and who owns its state? Is its display read-only today? (POP-4, TIME-11, SSET-6)
   6. How is a draft stored (exercise and cardio), and how does a routine run hold its exercises? (INT-10, SSET-9, HOME-1)
   7. How are cardio activities and their fields stored (presets and custom)? Where would a scope per field go, and how is a saved session's value stored? (INT-1, INT-6, INT-12)
   8. How does the Graph choose its metric, and how are the volume totals ("kg lifted") computed? (TIME-14, PR-17)
   9. What does the Bodyweight pack contain today, and how does the loader treat a name that already exists? (PRE-18, PRE-19)
   10. Is there a shared dialog component and a shared number-field component? Which dialogs have the look in board 137 (Cancel outlined, Save filled, 54 dp, radius 16)? (POP-1)
   11. How is a routine's exercise list stored, and can an item carry a link to its neighbour? How are routine items reordered (drag)? (SSET-1, SSET-2)
   12. What does the Log do after Finish exercise (animation, records sheet), and can it finish several exercises at once? (SSET-7)
3. List anything ambiguous or contradictory in the sprint 8 documents.
4. Propose the **schema plan** (the smallest set of changes) in one list, with the migration for each, and stop for the owner's decision.

**Acceptance:** a list of changes per file, the check findings, the schema plan, and no code diff. Stop so the owner can read it. If a check changes the scope, ask first.

## Y1. Home bug: investigate and report (no fix, then stop)

**Work:** follow `HOME_LAST_WORKOUT_INVESTIGATION.md`. Find why Home shows only the late-saved exercise, using the reproduction data in that file and in `SAMPLE_DATA_SPRINT8.md`. You may add a **local, uncommitted test** that reproduces it.

**Acceptance**
- A report in the **8-point format** of the brief, with facts (file, line, data) separated from guesses.
- **No fix proposal, no production code change, no merge.** Stop and wait for the owner's answer.

**Device check (owner):** none. The owner reads the report and decides on the fix.

## Y2. Home fix (only after the owner approves) and the typed-time pop-up

**Work:** HOME-1 to HOME-5 as the owner approved them after the Y1 report (the owner may change them), and POP-1 to POP-5.

**Acceptance**
- With the reproduction data, Home shows 7 exercises and 24 sets, all seven entries in the same order as History, and Home, Calendar and History agree. A late save from a draft does not reopen a workout, start another one or change the streak. Entries with no routine behave as before. Tests cover the routine and no-routine cases.
- One shared pop-up (screen 137, 151 to 154) is used by the rest timer number (44 dp tap area; sets the exercise's rest time, and the time left when running; 0:00 means no rest), the Edit exercise Rest time row, and the cardio Duration card (minutes above 59). Cancel is outlined, Save is filled, both 54 dp with radius 16.
- The pop-up is built to be reused by the Time card (Y4).

**Device check (owner):** type a rest time while the timer runs; type a cardio duration over an hour; open the pop-up with the keyboard and a banner showing. Check Home after the fix against your own late-saved exercise if it is still in your history.

## Y3. Unusual-value warnings (first upload)

**Work:** WARN-1 to WARN-10, and the version (REL-16, REL-17).

**Acceptance**
- The pure check function (in `domain/`, tests first) uses the reference and thresholds of WARN-4 to WARN-6, in kg, with at least 3 sessions, for weight, reps (Reps only), time sets, cardio total duration and body weight. Unit tests cover too high, too low, fewer than 3 sessions, drafts ignored, unit changes, and each exercise kind.
- Screens 114 to 119: the coral outline, the warning line above the button, the label change (Add anyway, Finish anyway, Save anyway) and the outlined button. No setting, no block, no check on other measurements.
- The cardio check runs once on the total duration (screens 117 and 159). Edit session and Edit cardio session warn (119, 162, after Y6).
- The coral exists as tokens in all eight palettes (screens 120 to 127) and the contrast test covers it.
- The version is 0.8.0 with a higher build number.

**Device check (owner):** type 620 as a weight and see the warning and the Add anyway button; clear it; check a 3-session history gives no warning for a new exercise. Upload the build.

## Y4. Timed exercises: the model, the Time card, records and presets

**Work:** TIME-1 to TIME-4, TIME-14, PR-15 to PR-17, PRE-18, PRE-19.

**Acceptance**
- New exercise and Edit exercise have Count (Reps or Time, locked on Edit with the lock icon) and the Use weight switch, with the hints of screens 145 to 150. Existing exercises map as TIME-2 says and no old set is rewritten.
- Turning weight on or off follows TIME-3: hides only, earlier sets read as 0 when on, History keeps "8 reps", the Graph shows early sessions at 0.
- The Time card (screens 133, 134, 136) has the value, −/+ in 5 s steps and the typed-time pop-up, 0:00 means no target, and Add set saves a time set that reads "0:45" or "0:45 × 10 kg" (the stopwatch comes in Y5).
- Records: Longest hold, weight-0 sets are no weight record, volume skips time sets. Unit tests first.
- The Bodyweight pack has Plank and Dead Hang (9 exercises), and loading it again adds the two missing ones.
- If a schema change is needed, it follows the owner's decision from Y0 and keeps the old fixtures and tests.

**Device check (owner):** create Plank (Time) and Dead Hang; add weight to an old Reps exercise and look at History and the Graph; load the Bodyweight pack again.

## Y5. The stopwatch, the sounds and the notifications (second upload)

**Work:** TIME-5 to TIME-13, PRIV-8.

**Acceptance**
- The play button on the Time card opens the full-screen stopwatch (screens 135, 139, 140, 144): the ring, "of 1:00", "Last set", one Stop, the minimize chevron, no banner, the screen stays awake, and the overtime arc and "Goal reached · +0:02".
- The sounds: a beep each second in the last 3 s, the goal sound at once with the rest timer's channel, sound and vibration, no grace period.
- The result view (screens 141 to 143): "YOU HELD", the filled button follows the thresholds (2 s, 3 s, 5 s by goal), no silent rounding, Discard, only "Add 0:28" for an early stop. With no goal: no sound, no choice. Add saves the set, starts the rest timer, closes the overlay; starting a hold cancels a running rest timer.
- The ongoing notification with the chronometer and Stop, and the goal notification (screen 138). The timer uses start and end timestamps through the Clock, and survives the screen locking and the app going to the background.
- The privacy text and the Data safety answer are checked and corrected if a permission or service is added (PRIV-8). Ask the owner before any new permission.

**Device check (owner):** hold a 20 s goal with the screen locked; listen for the three beeps and the goal sound; check the notification and its Stop action; stop early and past the goal; start a hold while the rest timer runs. Report the phone and its battery settings. The emulator has no audio.

## Y6. Cardio with intervals

**Work:** INT-1 to INT-12.

**Acceptance**
- The cardio Log has the per-interval cards, Add interval, the list with pencil and ×, the prefill from the last interval, and "Save interval N" while editing (screens 155 to 157).
- Finish with an empty list saves the card values as one interval; with a list the unadded values are ignored. The whole-session sheet (screens 158, 159) has the whole-session fields, is optional, and is skipped if the activity has none. The unusual total warns once (WARN-7).
- Field scopes follow INT-6: the presets, and the custom field choice "Per interval | Whole session" (screen 163).
- History shows one card per session with totals and "avg", and an Intervals row (44 dp) for sessions with more than one interval (screens 160, 161). The Graph matches. Edit cardio session works with interval rows (screen 162). Old sessions read as one interval and nothing is rewritten. Unfinished sessions are drafts. No rest timer.

**Device check (owner):** log the Stairmaster example (1 min at 6, 2 at 8, 10 at 10) and finish it with calories and floors; open it in History; edit it; look at an old cardio session.

## Y7. Supersets (third upload)

**Work:** SSET-1 to SSET-10.

**Acceptance**
- Edit routine has the link icon between neighbours, quiet when unlinked and filled when linked, with a 44 dp tap area, groups of 2 to 4, cardio can't be linked, dragging out breaks the link (screens 164, 169).
- The routine in progress shows the group as one block with SUPERSET · NEXT UP and the exercises' own Swap and Skip (screen 165).
- The combined Log (screens 166, 167): the switcher in place of the tabs, "Round N", auto-advance after Add set, the list grouped by round, the rest timer after the last exercise of a round with the longest rest time (TIMER-1 still applies), uneven rounds, a timed member with a finished hold counting as a set, and Finish superset finishing all members once.
- History cards show "Superset with Pull-Up"; History, the Graph, records and the Calendar are unchanged otherwise (screen 168). Drafts and the unusual-value check work per member.

**Device check (owner):** link Bench Press and Pull-Up in a routine, do three rounds with the timer, finish, and look at History and the records.

## Y8. Polish, retest and final review (last upload)

**Work:** a fidelity pass over every new and changed screen, retest of finding 58, and new findings from #59. FIX-40 gets no code change: the owner reports whether the clumsy swipes recur.

**Acceptance**
- Finding 58 is marked `fixed` with proof. Any new finding is listed.
- All sprint 8 screens match their wireframes in each of the eight palettes, with ads on and off (except the stopwatch overlay), at 360 and 412 dp, at font scale 1.3, above a 48 dp bottom inset, and with TalkBack on the new controls (the play button, the Add goal and Add held buttons, the link icons, the interval rows, the switcher, the warning lines).
- The final report lists every PROPOSED item that was built and where the app differs from the boards.

## Coverage

Every TEST_NOTES item 40 and 58, and every rule ID in `SPEC_CHANGES.md`, appears in a phase above.
