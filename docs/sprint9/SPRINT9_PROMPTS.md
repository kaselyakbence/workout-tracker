# Prompts for the sprint 9 agent session

Copy the prompt in section 1 into the session (in the project repo, with `CLAUDE.md`, `docs/`, `docs/sprint9/`, `docs/TEST_NOTES.md` and `docs/wireframes/` in place; unzip `wireframes-sprint9.zip` into the repo first so that `docs/wireframes/` has the sprint 9 boards). Use section 2 after each phase, and section 3 for review rounds.

The zip holds every board on the canvas, also ones the repo left out on purpose (`Categories`, `CategoriesEmpty`, `CategoryEdit`). The agent removes those again in Z0, as in earlier sprints. It does not contain `docs/wireframes/README.md`, so unzipping does not overwrite the repo's file.

**Upload 0.8.0 before Z1** if that has not happened yet.

## 1. Kickoff prompt

```
You are continuing the build of "Workout Tracker", a local-first Android workout tracker in Flutter. Sprints 1 to 8 are built (version 0.8.0). A closed test is running on Google Play. You are now doing SPRINT 9. Implement it phase by phase so that new and changed screens LOOK like the approved wireframes and behave exactly as documented.

SPRINT 9 SCOPE (owner decision S9-D1; nothing is cut)
- RATE A FINISHED ROUTINE (RATE-1 to RATE-13): after Finish workout a page with five stars and an optional note, always skippable. A Finished Routine page with everything about that run, opened from the Calendar and Home. Small stars on both. Never the note there.
- SEVERAL WORKOUTS ON ONE DAY (CAL-6 to CAL-10, HOME-14 to HOME-18): one Calendar card per routine run and one for the loose exercises. Home has one block per routine. Home still shows the latest workout, not the whole day.
- THE ORDER IN A RUNNING ROUTINE (finding 61, ROUT-18 to ROUT-22): Finish exercise opens the first exercise still to do. Finished ones go on top, skipped ones to the bottom, for today only.
- RUNNING ITEMS ON TOP (LIVE-1 to LIVE-6) of the Exercises, Cardio and Routines lists.
- STOPWATCH LEAD-IN (TIME-15 to TIME-20): a fixed 3 second countdown before a hold. No setting.
- WEIGHT (finding 62, BODY-8 to BODY-23): measurements as cards, only Weight compulsory, no estimated values, and a line graph with ranges.
- STATISTICS (findings 59 and 60): the filled switch, and chart dots centred on their value.
- OUT OF SCOPE: real ads, any ads SDK, the consent platform, AdMob IDs, the INTERNET and advertising ID permissions, the one-time purchase, Play billing and any billing code, an effort question, a "Do later" button, dragging in a running routine, a lead-in setting, rating statistics. Do NOT change the streak reminders. Item 40 (clumsy swipes) stays parked. Log requests in the parked list in docs/DECISIONS.md.

READ, IN THIS ORDER
1. docs/TEST_NOTES.md (the owner's findings; items 59 to 62 are added by docs/sprint9/TEST_NOTES_ADDITIONS.md)
2. docs/sprint9/SPRINT9_PLAN.md (phases Z0 to Z8, acceptance, coverage of every test note and rule)
3. docs/sprint9/SPEC_CHANGES.md (behaviour contract; wins over earlier specs where they conflict)
4. docs/sprint9/DATA_MODEL_V9.md (what must be stored and the schema plan you must propose in Phase Z0)
5. docs/sprint9/SCREENS_SPRINT9.md and docs/wireframes/README.md plus the *.dc.html files for every screen you touch (visual source of truth; exact values are in the markup, except colours: the palette roles win)
6. docs/sprint9/DECISIONS_SPRINT9.md and SAMPLE_DATA_SPRINT9.md (with weight_sample.csv)
7. CLAUDE.md, then docs/PRODUCT_SPEC.md, docs/DATA_MODEL.md, docs/SCREENS.md, docs/DESIGN_TOKENS.md, docs/DECISIONS.md, docs/WIREFRAME_SAMPLE_DATA.md and docs/sprint3/* to docs/sprint8/* (earlier documents; they stay valid except where sprint 9 files change them; do not edit the sprint 6, 7 and 8 documents)

Precedence: wireframes for how it looks (but the palette roles for colour values); docs/sprint9/SPEC_CHANGES.md, then the sprint 8 to 3 spec files, PRODUCT_SPEC.md, DATA_MODEL.md and the backup format for how it behaves; SCREENS_SPRINT9.md and DESIGN_TOKENS.md fill gaps. Never resolve a conflict silently; log it in docs/DECISIONS.md.

THE WIREFRAMES ARE THE VISUAL SOURCE OF TRUTH
- Read the matching docs/wireframes/*.dc.html for every screen you build or change and take sizes, radii, padding, font sizes and copy from it. Colours come from the named roles, never from hex values in feature code. Same design language, no default Material look leaking through, no redesign.
- The sprint 9 boards (170 to 195) are drawn in the Cobalt dark palette and must follow the tokens in all eight palettes. Board 180 is taller than a phone on purpose. The older boards 9, 20, 29 and 39 still draw chart dots with their top edge on the value: follow FIX-60 instead. Board 82 (the Remove ads purchase sheet) is a LATER design: do not build it.
- Some wireframe artboards are thin wrappers that import another file with a flag; read the imported file for the markup.

HOW TO WORK
- Follow docs/sprint9/SPRINT9_PLAN.md strictly in order. This session: do Phase Z0 only, then stop and report.
- Phase Z0 is documents and read-only code checks: for this sprint I authorise you to merge docs/sprint9/* into docs/PRODUCT_SPEC.md, docs/DATA_MODEL.md, docs/SCREENS.md, docs/DESIGN_TOKENS.md, docs/DECISIONS.md, docs/TEST_NOTES.md, docs/WIREFRAME_SAMPLE_DATA.md and docs/wireframes/README.md, and to update CLAUDE.md, exactly as the plan says. Keep the meaning identical; do not edit rules while merging. Answer the twelve code checks in the plan with a recommendation each, and propose the schema plan. After Z0, stop so I can read your list of changes, findings and schema plan before you start Z1. If a check changes the scope, ask me.
- SCHEMA: STOP and ask me before the migration. Never edit shipped schema definitions or fixtures. The backup stays additive.
- HOME, THE CALENDAR AND THE FINISHED ROUTINE PAGE use one shared pure function to decide which run a session belongs to (HOME-18). Do not build a second rule. The sprint 8 late-save fix must keep working.
- THE RUNNING ROUTINE: only the display order changes. Stored positions and the saved routine do not.
- THE STOPWATCH: the hold's start timestamp is the end of the countdown. Everything else derives from it. Timestamps from the injected Clock, never a counter.
- WEIGHT: never store a value the user did not enter. A card at "–" is not saved.
- THEMES: no hard-coded colour in feature code. Roles only. Marks and lines use primary when it has 3:1 on the background and primaryText otherwise (THEME-15). The contrast test covers all eight palettes.
- ADS RULES (still): the ads are MOCK. No ads SDK, no consent platform, no AdMob IDs, no network request, no new Android permission, no purchase or billing code. The stopwatch has no banner. Nothing animates in the ad strip.
- MOTION: the shared motion rules and reduced motion apply to the lead-in ring.
- Domain logic stays in domain/ and core/ with unit tests written first. All "now" values come from the injected Clock. Tokens only in feature code.
- Gestures: the sprint 3 gesture layer owns swipes. Do not change swipe thresholds (FIX-40 is parked). The Weight graph uses taps only.
- The application id does not change. Every upload needs a higher build number than the last one; I will tell you the number.
- If a document is ambiguous or silent, pick the smallest sensible option that is easy to change, log it in docs/DECISIONS.md and mention it in the report. If a decision would change documented behaviour, a spec rule or the look of a wireframe, stop and ask me. Items marked PROPOSED in the spec are suggestions: build them as written and list every one in the report.
- Check pub.dev for current package versions and APIs before using any package. Do not add a chart library: the app draws its own charts.
- Environment: C: is nearly full; set TMP and TEMP to D:\AndroidAVD\tmp\flutter for Flutter commands. Stop the Gradle daemon after builds. The emulator cannot show 3-button navigation and has no audio, so the lead-in sounds need my phone.
- Run `dart format .`, `flutter analyze` and `flutter test` before finishing. All must be clean. Commit "phase Z<N>: <summary>".

REPORT FORMAT
(1) What you built, (2) test results, (3) visual fidelity notes for anything UI-related (screen, wireframe compared, remaining differences), (4) decisions and deviations, (5) open questions and what you need from me (including any real-device test you need me to run), (6) the next phase. Also list which TEST_NOTES items are now fixed. Do not start the next phase until I say so.

Please run the emulator and all work strictly on D:
```

## 2. Continue prompt (use for each phase; replace N)

```
Continue with Phase Z<N> of docs/sprint9/SPRINT9_PLAN.md. Re-read CLAUDE.md, docs/TEST_NOTES.md, docs/DECISIONS.md (I may have answered open questions there or below) and the parts of docs/PRODUCT_SPEC.md, docs/DATA_MODEL.md, docs/SCREENS.md, docs/DESIGN_TOKENS.md and docs/sprint9/*.md that the phase references. First run `git status`, `dart format .`, `flutter analyze` and `flutter test` and confirm the repo is clean and green; if it is not, fix that first and tell me.

My answers and feedback since your last report: [answers, corrections, newly found test notes (add them to docs/TEST_NOTES.md from #63 on, with new numbers), the next build number, the decision on the schema plan, or "none"].

VISUAL FIDELITY PROTOCOL (mandatory for any phase that builds or changes UI)
1. Before coding, open the wireframe markup for each screen you will touch (file map in docs/wireframes/README.md, new screens in docs/sprint9/SCREENS_SPRINT9.md). Write a short list of the exact sizes, radii, spacing, font sizes and copy you will use, and the colour roles.
2. Build the screen from shared components and tokens. Match layout and proportions at 390 dp width.
3. Run the app with the fixed Clock and the debug seeder profile for the screen (docs/WIREFRAME_SAMPLE_DATA.md, including its sprint 9 appendix). Screenshot every screen state: default, empty variant, sheets, dialogs, and every state the wireframe shows, in **each of the eight palettes** where the phase touches colours, and with ads on and off.
4. Compare each screenshot with the wireframe, element by element: header, page bar, pill, cards, spacing, radii, colours (against the palette roles), font family/weight/size, icons, chips, buttons, dialogs, the gap above the ad, copy text. List every difference.
5. Fix every difference you can. Repeat 3 to 5 until a side-by-side comparison shows no visible difference. Then run robustness checks: 360 dp and 412 dp widths, font scale 1.3, a 48 dp bottom inset (3-button navigation), the 90 dp banner case, and each palette.
6. In your report, include the per-screen comparison result and anything you could not match, with the reason.

BEHAVIOUR AND SAFETY
- Domain logic only in domain/ and core/ with unit tests written first; all "now" through Clock; decisions logged; no scope creep; gestures only through the gesture layer; items marked PROPOSED built as written and listed.
- Ratings: per run, never 0, always skippable, asked once. Grouping: one shared function. Running routine: display order only. Lead-in: timestamps, no setting. Weight: nothing stored that was not entered.
- Ads: mock only (no SDK, no network, no new permission). Anything that touches the system (insets, edge swipes, notifications, sounds, keeping the screen awake, haptics) needs a real-device check on my phone: list exactly what I should test and how, at the end of your report.
- Schema or backup work: keep the old fixtures and tests; never edit shipped schemas; ask before any migration.

Finish with format, analyze, tests, a commit "phase Z<N>: <summary>", update the statuses in docs/TEST_NOTES.md for anything fixed, and the six-part report. Do not start the next phase until I say so.

Please run the emulator and all work strictly on D:
```

## 3. Review prompt (after Phases Z3 and Z8)

```
Do a visual fidelity and behaviour review of sprint 9 so far, no new features.
(1) For every new or changed screen implemented so far, compare the running app (all eight palettes, 390 dp, seeder profiles, ads on and off, no ad on the stopwatch) with its wireframe markup in docs/wireframes/. Produce a table: screen, element, wireframe value, app value, status.
(2) Check every TEST_NOTES item marked fixed against its rule in docs/sprint9/SPEC_CHANGES.md and prove it with a test or a described manual check. List any item that is only partly fixed.
(3) Re-check behaviour for the areas touched so far:
- The rating: when the page appears and every case where it must not, Skip and Save, note only, asked once, the backup round trip and older backups.
- The Finished Routine page: times, totals, a late-saved exercise, a completion without a link, Clear rating, deleted sessions.
- Calendar and Home: they agree on every session, the order of cards and blocks, start times only with two or more routines, "Exercises" and "Other exercises", an active run, a day with nothing, a workout without a routine unchanged, the sprint 8 late-save data.
- The running routine: Finish always opens NEXT UP, the three groups, the pencil, Undo, supersets, the saved routine unchanged.
- Running items on top: the text, yesterday's draft, the filters, a running stopwatch without a set.
- The lead-in: the start timestamp, sounds, Cancel, Start now, minimized, background, no goal, the superset member, the notification.
- Weight: which cards open, "–" never saved, "Last", removing Body fat, Edit entry, the graph's ranges, averages, scale, change and tap.
- Statistics and the other graphs: the switch, centred dots, nothing cut off.
- No ads SDK, no billing code and no new permission exists, and the streak reminders are unchanged.
(4) Look for logic inside widgets that belongs in domain/, a second grouping rule, per-page gesture code outside the gesture layer, hard-coded colours or sizes, default Material styling leaking through, DateTime.now() outside Clock, animations that run while hidden or block input, missing semantics labels on new controls (the stars, the routine lines and cards, the lead-in, the card ×, "Last", the graph ranges), touch targets under 44 dp, and lists that ignore the bottom inset or the ad slot.
Report findings first, then fix, then re-run format, analyze and tests.
```

## 4. Tips for whoever runs the sessions

- One phase per session, two small ones at most. Z1, Z3, Z4 and Z7 each deserve their own session.
- **Upload 0.8.0 first.** Otherwise testers get two sprints at once, and a bug is harder to place.
- **Decide the schema after Z0.** It is one small change, but Z1 waits for it. **Export a backup before you install the first sprint 9 build.**
- **Upload three builds to the closed test:** after Z3, Z5 and Z8, each with a higher build number. Tell the agent the number.
- **The lead-in needs your phone (Z5).** The emulator has no audio.
- Add every new finding to `docs/TEST_NOTES.md` as it happens (from #63, same format) and paste it into the continue prompt.
- Read the report's "decisions and deviations" first. That is where drift starts.

What to check by hand before approving each phase:

| Phase | Check by hand |
| ----- | ------------- |
| Z0 | Read the merge list, the twelve findings and the schema plan. Look at what happens to a rating when a backup is imported over existing data |
| Z1 | Finish a routine: the animation, Finish workout, then the rating page. Skip once, rate once with a note. "Finish it and start" must not ask |
| Z2 | Nothing by hand. Look at the screenshots of boards 172 to 174 |
| Z3 | Your own Calendar: a day with a routine and extra exercises, and a day without a routine. Open an old routine and rate it. Home without a routine looks as before |
| Z4 | Start with the second exercise: the first one comes next. Skip one and undo it. Leave an exercise unfinished and find it on top of the list, with "yesterday" the next day |
| Z5 | Three short beeps and a longer one. Cancel, Start now, silent mode. In Statistics the blue fills its half, and 5 workouts sits at 5 |
| Z6 | A new entry opens with your usual cards at "–". Leave one untouched: it must not appear in History. Add a custom one |
| Z7 | Your own weight in every range. No scrolling, no cut-off dates. Tap a few points |
| Z8 | Side by side with the wireframes in each palette, large font size, and TalkBack on the stars, the cards and the graph ranges |
