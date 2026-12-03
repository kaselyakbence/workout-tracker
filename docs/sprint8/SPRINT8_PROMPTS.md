# Prompts for the sprint 8 agent session

Copy the prompt in section 1 into the session (in the project repo, with `CLAUDE.md`, `docs/`, `docs/sprint8/`, `docs/TEST_NOTES.md` and `docs/wireframes/` in place; unzip `wireframes-sprint8.zip` into the repo first so that `docs/wireframes/` has the sprint 8 boards). Use section 2 after each phase, section 3 for the Home bug, section 4 for review rounds.

Sprint 8 goal: fix the Home "last workout" bug (investigate first), and add unusual-value warnings, timed exercises with a stopwatch, a shared typed-time pop-up, cardio with intervals and supersets. The ads stay MOCK. This sprint is features and fixes only. Out of scope: real ads, consent, ad IDs, the one-time purchase, Play billing (a later sprint, see docs/sprint8/GO_LIVE.md), weekly-schedule reminders, milestone badges, the Undo message after Finish, store graphics, translated presets, and the owner's Play Console tasks.

## 1. Kickoff prompt

```
You are continuing the build of "Workout Tracker", a local-first Android workout tracker in Flutter. Sprints 1 to 7 are built (version 0.7.0). A closed test is running on Google Play. You are now doing SPRINT 8. Implement it phase by phase so that new and changed screens LOOK like the approved wireframes and behave exactly as documented.

SPRINT 8 SCOPE (owner decision S8-D1; nothing is cut)
- FINDING 58 (see docs/sprint8/TEST_NOTES_ADDITIONS.md): Home's "last workout" shows only an exercise that was saved late from a draft, while History and the Calendar show the whole routine workout. FIRST INVESTIGATE AND REPORT, then wait. Do not fix anything until I approve (Phase Y1, then Phase Y2). Item 40 (swipes feel clumsy sometimes) stays parked and I recheck it.
- UNUSUAL VALUES (WARN-1 to WARN-10): an always-on inline warning for values that look like a typo, never blocking: the button becomes "Add anyway", "Finish anyway" or "Save anyway" and is outlined. A muted coral colour, the same in every theme.
- TYPED-TIME POP-UP (POP-1 to POP-5): one shared pop-up (min and sec, Cancel outlined, Save filled, 54 dp, radius 16) for the Time goal, the rest timer number, the cardio Duration and the Edit exercise Rest time.
- TIMED EXERCISES (TIME-1 to TIME-14, PR-15 to PR-17, PRE-18, PRE-19): an exercise has Count (Reps or Time, fixed when created) and Use weight (free anytime). A Time card, a full-screen stopwatch with a ring, sounds, a result view (Add goal or Add held), an ongoing notification, a Longest hold record, and Plank and Dead Hang in the Bodyweight pack.
- CARDIO INTERVALS (INT-1 to INT-12): a cardio session is a list of intervals with an Add interval button, a whole-session totals sheet after Finish, field scopes, interval rows in History and in Edit session.
- SUPERSETS (SSET-1 to SSET-10): routines only, groups of 2 to 4 linked by an icon, a group block in the running routine, a combined Log with a switcher and rounds, the rest timer after each round, Finish superset.
- OUT OF SCOPE: real ads, any ads SDK, the consent platform, AdMob IDs, the INTERNET and advertising ID permissions, the one-time purchase, the Remove ads purchase sheet, Restore purchase, Play billing and any billing code, weekly-schedule reminders, milestone badges, the Undo message after Finish, store graphics, translated presets. Log requests in the parked list in docs/DECISIONS.md.

READ, IN THIS ORDER
1. docs/TEST_NOTES.md (the owner's findings; item 58 is added by docs/sprint8/TEST_NOTES_ADDITIONS.md)
2. docs/sprint8/SPRINT8_PLAN.md (phases Y0 to Y8, acceptance, coverage of every test note and rule)
3. docs/sprint8/SPEC_CHANGES.md (behaviour contract; wins over earlier specs where they conflict)
4. docs/sprint8/HOME_LAST_WORKOUT_INVESTIGATION.md (the Home bug: the instruction block, the reproduction data and the report format)
5. docs/sprint8/DATA_MODEL_V8.md (what must be stored, the schema plan you must propose in Phase Y0; the backup stays additive)
6. docs/sprint8/SCREENS_SPRINT8.md and docs/wireframes/README.md plus the *.dc.html files for every screen you touch (visual source of truth; exact values are in the markup, except colours: the palette roles win, and WARN-3 for the coral)
7. docs/sprint8/DECISIONS_SPRINT8.md, SAMPLE_DATA_SPRINT8.md and GO_LIVE.md (what changes when real ads arrive later; read it so the mock stays easy to swap), and the privacy policy files
8. CLAUDE.md, then docs/PRODUCT_SPEC.md, docs/DATA_MODEL.md, docs/SCREENS.md, docs/DESIGN_TOKENS.md, docs/DECISIONS.md, docs/WIREFRAME_SAMPLE_DATA.md and docs/sprint3/* to docs/sprint7/* (earlier documents; they stay valid except where sprint 8 files change them; do not edit the sprint 6 and sprint 7 documents)
9. docs/SPRINT7_PRODUCT_SUMMARY.md and docs/SPRINT7_DESIGN_NOTES.md if present (what sprint 7 built and where it differs from the wireframes)

Precedence: wireframes for how it looks (but the palette roles for colour values); docs/sprint8/SPEC_CHANGES.md, then the sprint 7 to 3 spec files, PRODUCT_SPEC.md, DATA_MODEL.md and the backup format for how it behaves; SCREENS_SPRINT8.md and DESIGN_TOKENS.md fill gaps. Never resolve a conflict silently; log it in docs/DECISIONS.md.

THE WIREFRAMES ARE THE VISUAL SOURCE OF TRUTH
- Read the matching docs/wireframes/*.dc.html for every screen you build or change and take sizes, radii, padding, font sizes and copy from it. Colours come from the named roles, never from hex values in feature code. Same design language, no default Material look leaking through, no redesign.
- The sprint 8 boards (114 to 169) are drawn in the Cobalt dark palette and must follow the tokens in all eight palettes. The boards 120 to 127 only show the warning coral in each palette. Screen 138 is a reference, not an app screen. Boards 117 and 153 show Distance as a card on the cardio Log: follow INT-6 instead (Distance is a whole-session field). Boards 62, 63, 64 and 73 still show a Bodyweight pack of 7: the app has 9 (PRE-18). Board 82 (the Remove ads purchase sheet) is a LATER design: do not build it.
- Some wireframe artboards are thin wrappers that import another file with a flag; read the imported file for the markup.

HOW TO WORK
- Follow docs/sprint8/SPRINT8_PLAN.md strictly in order. This session: do Phase Y0 only, then stop and report.
- Phase Y0 is documents and read-only code checks: for this sprint I authorise you to merge docs/sprint8/* into docs/PRODUCT_SPEC.md, docs/DATA_MODEL.md, docs/SCREENS.md, docs/DESIGN_TOKENS.md (add the warning and warningTint roles), docs/DECISIONS.md, docs/TEST_NOTES.md, docs/WIREFRAME_SAMPLE_DATA.md and docs/wireframes/README.md, to keep the privacy policy files, and to replace GO_LIVE.md and update CLAUDE.md, exactly as the plan says. Keep the meaning identical; do not edit rules while merging. Answer the twelve code checks in the plan with a recommendation each, and propose the schema plan. After Y0, stop so I can read your list of changes, findings and schema plan before you start Y1. If a check changes the scope, ask me.
- THE HOME BUG (Phase Y1) is an INVESTIGATION. Do not fix anything. Report in the 8-point format and stop. Do not start Phase Y2 until I have read the report and told you so.
- THEMES: no hard-coded colour in feature code. Roles only (bg, surface, border, border2, divider, track, text, muted, tint, primary, onPrimary, primaryText, and the new warning and warningTint). Marks and lines use primary when it has 3:1 on the background and primaryText otherwise (THEME-15). The contrast test covers all eight palettes and the coral.
- UNUSUAL VALUES: a pure check function in domain/, tests first: the reference is the median of the heaviest set of the last 5 finished sessions, at least 3 sessions, compared in kg; the thresholds are in one place. No setting. Never block.
- TIMED EXERCISES: Count is fixed at creation, Use weight is free. Old sets are never rewritten. The stopwatch works on start and end timestamps from the injected Clock. Report what the app already does for notifications and permissions before adding anything (PRIV-8), and ask me before adding a permission.
- CARDIO INTERVALS and SUPERSETS: follow the field scopes (INT-6) and the rest timer rules (SSET-6, TIMER-1). History, the Graph, records and the Calendar stay unchanged for supersets.
- SCHEMA: sprint 8 probably needs a schema change. STOP and ask me before any migration. Never edit shipped schema definitions. Keep the old fixtures and tests. The backup stays additive.
- ADS RULES (still): the ads are MOCK. No ads SDK, no consent platform, no AdMob IDs, no network request for ads, no new Android permission (except what the stopwatch notification strictly needs, if anything, and ask me first). The stopwatch overlay has no banner. No purchase or billing code.
- MOTION: the shared motion rules and reduced motion apply to the ring and the overtime arc. Nothing animates in the ad strip.
- Domain logic stays in domain/ and core/ with unit tests written first. All "now" values come from the injected Clock. Tokens only in feature code.
- Gestures: the sprint 3 gesture layer owns swipes. Do not change swipe thresholds this sprint (FIX-40 is parked).
- The application id does not change. Every upload needs a higher build number than the last one; I will tell you the number.
- If a document is ambiguous or silent, pick the smallest sensible option that is easy to change, log it in docs/DECISIONS.md and mention it in the report. If a decision would change documented behaviour, a spec rule or the look of a wireframe, stop and ask me. Items marked PROPOSED in the spec are suggestions: build them as written and list every one in the report.
- Check pub.dev for current package versions and APIs before using any package. No network calls, analytics or new permissions beyond what is said above.
- Environment: C: is nearly full; set TMP and TEMP to D:\AndroidAVD\tmp\flutter for Flutter commands. Stop the Gradle daemon after builds. The emulator cannot show 3-button navigation and has no audio, so the stopwatch sounds need my phone.
- Run `dart format .`, `flutter analyze` and `flutter test` before finishing. All must be clean. Commit "phase Y<N>: <summary>".

REPORT FORMAT
(1) What you built, (2) test results, (3) visual fidelity notes for anything UI-related (screen, wireframe compared, remaining differences), (4) decisions and deviations, (5) open questions and what you need from me (including any real-device test you need me to run), (6) the next phase. Also list which TEST_NOTES items are now fixed. Do not start the next phase until I say so.

Please run the emulator and all work strictly on D:
```

## 2. Continue prompt (use for each phase after Y1; replace N)

```
Continue with Phase Y<N> of docs/sprint8/SPRINT8_PLAN.md. Re-read CLAUDE.md, docs/TEST_NOTES.md, docs/DECISIONS.md (I may have answered open questions there or below) and the parts of docs/PRODUCT_SPEC.md, docs/DATA_MODEL.md, docs/SCREENS.md, docs/DESIGN_TOKENS.md and docs/sprint8/*.md that the phase references. First run `git status`, `dart format .`, `flutter analyze` and `flutter test` and confirm the repo is clean and green; if it is not, fix that first and tell me.

My answers and feedback since your last report: [answers, corrections, newly found test notes (add them to docs/TEST_NOTES.md from #59 on, with new numbers), the next build number, the decision on the schema plan, or "none"].

VISUAL FIDELITY PROTOCOL (mandatory for any phase that builds or changes UI)
1. Before coding, open the wireframe markup for each screen you will touch (file map in docs/wireframes/README.md, new screens in docs/sprint8/SCREENS_SPRINT8.md; screenshots in docs/wireframes/screenshots/ if present). Write a short list of the exact sizes, radii, spacing, font sizes and copy you will use, and the colour roles.
2. Build the screen from shared components and tokens. Match layout and proportions at 390 dp width.
3. Run the app with the fixed Clock and the debug seeder profile for the screen (docs/WIREFRAME_SAMPLE_DATA.md, including its sprint 2 to sprint 8 appendices). Screenshot every screen state: default, empty variant, sheets, dialogs, and every state the wireframe shows, in **each of the eight palettes** where the phase touches colours, and for every screen with a with-ads board, with ads on and off.
4. Compare each screenshot with the wireframe, element by element: header, page bar, pill, cards, spacing, radii, colours (against the palette roles), font family/weight/size, icons, chips, buttons, dialogs, the gap and line above the ad, copy text. List every difference.
5. Fix every difference you can. Repeat 3 to 5 until a side-by-side comparison shows no visible difference. Then run robustness checks: 360 dp and 412 dp widths, font scale 1.3, a 48 dp bottom inset (3-button navigation), the 90 dp banner case, and each palette.
6. In your report, include the per-screen comparison result and anything you could not match, with the reason.

BEHAVIOUR AND SAFETY
- Domain logic only in domain/ and core/ with unit tests written first; all "now" through Clock; decisions logged; no scope creep; gestures only through the gesture layer; items marked PROPOSED built as written and listed.
- Themes: roles only, primaryText for small text and for marks where primary lacks 3:1, and the contrast test over all palettes and the coral. Warnings: inline, never blocking, no setting. Stopwatch: timestamps through the Clock, no banner, one Stop, no silent rounding. Pop-up: one shared component. Intervals: the field scopes of INT-6. Supersets: the rest timer after each round.
- Ads: mock only (no SDK, no network, no new permission), ads on by default, one banner height per session, no purchase or billing code. Anything that touches the system (insets, edge swipes, notifications and their permission, sounds, keeping the screen awake, files, haptics) needs a real-device check on my phone: list exactly what I should test and how, at the end of your report.
- Schema or backup work: keep the old fixtures and tests; never edit shipped schemas; ask before any migration.

Finish with format, analyze, tests, a commit "phase Y<N>: <summary>", update the statuses in docs/TEST_NOTES.md for anything fixed, and the six-part report. Do not start the next phase until I say so.

Please run the emulator and all work strictly on D:
```

## 3. The Home bug (Phase Y1, then Phase Y2)

**Phase Y1** uses its own prompt. It is an investigation, so there is no visual fidelity protocol. Paste the whole instruction block from `docs/sprint8/HOME_LAST_WORKOUT_INVESTIGATION.md` (the section "INSTRUCTION TO THE CODING AGENT") together with this:

```
Do Phase Y1 of docs/sprint8/SPRINT8_PLAN.md: the Home "last workout" investigation (finding 58, FIX-58). Read docs/sprint8/HOME_LAST_WORKOUT_INVESTIGATION.md first and follow it exactly. This is an investigation only: do not fix anything, do not change production code, do not open a pull request, and do not propose a fix. Report in the 8-point format of that file, separating facts (with file and line) from guesses. Set the status of item 58 in docs/TEST_NOTES.md to "investigating". Then STOP and wait for my answer. Do not start Phase Y2.
```

**Phase Y2** starts only after the owner has read the report. Use the continue prompt (section 2), and put the owner's decision about the fix in "My answers and feedback", for example "Approved: build HOME-1 to HOME-5 as written" or the changes the owner wants.

## 4. Review prompt (after Phases Y5 and Y8)

```
Do a visual fidelity and behaviour review of sprint 8 so far, no new features.
(1) For every new or changed screen implemented so far, compare the running app (all eight palettes, 390 dp, seeder profiles, with ads on and off where a with-ads board exists, no ad on the stopwatch overlay) with its wireframe markup in docs/wireframes/. Produce a table: screen, element, wireframe value, app value, status.
(2) Check every TEST_NOTES item marked fixed against its rule in docs/sprint8/SPEC_CHANGES.md and prove it with a test or a described manual check. List any item that is only partly fixed.
(3) Re-check behaviour for the areas touched: Home, Calendar and History agreeing on a routine workout, and a late-saved draft not reopening anything or changing the streak; the unusual-value warning (always on, inline, never blocking, the label change and outlined button, at least 3 sessions, the median of the heaviest set, 2 times and 0.2 times, kg comparison, cardio once on the total, the body weight check, Edit session, no check on other measurements, the coral in all eight palettes with the contrast test); the typed-time pop-up (one component, 54 dp, radius 16, Cancel outlined and Save filled, the rest timer number with a 44 dp tap area, the time left while running, 0:00 meaning no rest, cardio minutes above 59); timed exercises (Count fixed with the lock, Use weight free, old sets never rewritten, hide and show of weights, History keeping "8 reps", the Graph starting at 0, the Time card with 5 second steps and 0:00 meaning no target, the stopwatch overlay with the ring, no banner, the screen awake, the beeps in the last 3 seconds, the goal sound at once, the overtime arc, the result view thresholds of 2, 3 and 5 seconds, no silent rounding, only "Add" for an early stop, no choice with no goal, Add starting the rest timer, a hold cancelling a running rest timer, the notifications, timestamps, Longest hold, weight 0 not a record, volume skipping time sets, Plank and Dead Hang in the pack and loading again); cardio intervals (Add interval, the list with pencil and ×, the prefill, Save interval N, Finish with an empty list or a list, the whole-session sheet and its warning, the scopes, History totals and "avg", the Intervals row, the Graph, Edit cardio session, drafts, no rest timer, old sessions as one interval); supersets (the link icons, groups of 2 to 4, cardio excluded, dragging out, the group block, the combined Log, auto-advance, Round N, the rest timer after the last exercise of a round with the longest rest, uneven rounds, Finish superset, the History tag, unchanged History, Graph, records and Calendar); the privacy text; and that no ads SDK, no billing code and no unexpected permission exists.
(4) Look for logic inside widgets that belongs in domain/, per-page gesture code outside the gesture layer, hard-coded colours or sizes, default Material styling leaking through, DateTime.now() outside Clock, animations that run while hidden or block input, anything animating in the ad strip, an ad network ID or ads SDK in the repo, missing semantics labels on new controls (the play button, Add goal and Add held, the link icons, the interval rows, the switcher, the warning lines), touch targets under 44 dp, and lists that ignore the bottom inset or the ad slot.
Report findings first, then fix, then re-run format, analyze and tests.
```

## 5. Tips for whoever runs the sessions

- One phase per session, two small ones at most. Y1 (the investigation), Y4 (timed exercises), Y5 (the stopwatch), Y6 (cardio intervals) and Y7 (supersets) each deserve their own session. Y5 needs the most real-device testing.
- **Y1 stops.** The agent writes a report and does nothing else. Read it, decide, then start Y2.
- **Decide the schema early.** The Y0 report contains the schema plan. Answer it before Y4, because Y4, Y6 and Y7 need it.
- **Upload four builds to the closed test:** after Y3, after Y5, after Y7 and after Y8, each with a higher build number. Tell the agent the number. Tell testers what changed (the warnings, timed exercises and the stopwatch notification, intervals, supersets, the Home fix).
- **The stopwatch on a real phone (Y5).** Hold a 20 second goal with the screen locked. Listen for three beeps and the goal sound. Check the ongoing notification and its Stop action, and the second notification at the goal. Report the phone and its battery settings. The emulator has no audio.
- **The privacy page.** If the stopwatch notification needs a new permission or a service (PRIV-8), update the hosted page with the corrected text and keep the placeholders filled.
- **Real ads wait for a later sprint.** Settle the legal side in the meantime (`GO_LIVE.md`, section 1).
- Add every new finding to `docs/TEST_NOTES.md` as it happens (from #59, same format) and paste it into the continue prompt. When the clumsy swipe happens again, note the page, the direction and what the finger was doing.
- Read the report's "decisions and deviations" first. That is where drift starts.

What to check by hand before approving each phase:

| Phase | Check by hand |
| ----- | ------------- |
| Y0 | Read the merge list, the twelve code check findings and the schema plan, especially the notification permission for the stopwatch, how a draft is stored, and how old cardio sessions would read as one interval |
| Y1 | Read the report against your own case: does it explain why Home shows only Incline walking, what a late-saved draft gets as timestamp and routine link, and what Calendar and History use? There must be no fix in it |
| Y2 | Home shows the whole Pull workout, 7 exercises and 24 sets, and a late save changes nothing else. Type a rest time while the timer runs, and a cardio duration over an hour. The pop-up has Cancel outlined and Save filled |
| Y3 | Type 620 as a weight: the coral card, the warning line, "Add anyway" outlined. A new exercise never warns. Cardio warns once at Finish. Body weight and Edit session warn |
| Y4 | Create Plank (Time) and Dead Hang. Count is locked when editing. Turn weight on for an old Reps exercise: History keeps "8 reps", the Graph starts at 0. The Bodyweight pack has 9 and loading again adds only two |
| Y5 | The stopwatch full screen with the ring, the beeps, the goal sound at once, overtime. Result view: 1:02 fills the goal, 1:07 fills the held time, an early stop offers only the held time. The notification with Stop. A hold cancels a running rest timer |
| Y6 | The Stairmaster example: three intervals, the totals sheet with calories and floors, History with totals and "avg", the Intervals row, Edit session, and an old session that shows no Intervals row |
| Y7 | Link Bench Press and Pull-Up: the quiet icon when unlinked, the group block, the combined Log with the switcher, Round N, the timer after the last exercise of a round, Finish superset, the History tag |
| Y8 | Finding 58 works on your own data. Side by side with the wireframes in each palette, large font size, TalkBack on the play button, Add goal and Add held, the link icons, the interval rows and the switcher |
