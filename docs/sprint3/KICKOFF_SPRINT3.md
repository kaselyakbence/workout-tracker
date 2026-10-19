# Prompts for the sprint 3 agent session

Copy the prompt in section 1 into the session (in the project repo, with `CLAUDE.md`, `docs/`, `docs/sprint3/`, `docs/TEST_NOTES.md` and `docs/wireframes/` in place). Use section 2 after each phase, section 3 for review rounds.

Sprint 3 goal: the owner's phone-testing items (TEST_NOTES 14 to 24) and cardio, redesigned as its own area of the app. The sprint 2 phone checks all passed. Out of scope: backup safety, Analysis and personal records, presets, tutorials, release work.

## 1. Kickoff prompt

```
You are continuing the build of "Workout Tracker" (working title), a local-first Android workout tracker in Flutter. Sprints 1 and 2 are done and in the owner's hands. You are now doing SPRINT 3. Implement it phase by phase so that new and changed screens LOOK like the approved wireframes and behave exactly as documented.

SPRINT 3 SCOPE (owner decision D46)
- The owner's phone-testing items 14 to 24 (see docs/sprint3/TEST_NOTES_ADDITIONS.md). Items 1 to 13 were verified on the owner's phone: mark them `verified`. None of 14 to 24 may be dropped. Mark each `fixed` when done; never delete items.
- Cardio, redesigned: **its own area** (own menu item and list, not part of Exercises, no categories), preset plus custom fields, one set of values per session; it counts everywhere and can be in routines. The sprint 2 cardio draft is superseded.
- NEW: Statistics tool and streaks, a swipe convention for the whole app, routine completions and Discard workout, and a categories rework (the Categories page is removed: filter pill and sheet on Exercises, rename in New/Edit exercise, hide and show in Settings).
- OUT OF SCOPE: backup safety, Analysis and personal records, presets, tutorials, release readiness. Log requests in the parked list in docs/DECISIONS.md.

READ, IN THIS ORDER
1. docs/TEST_NOTES.md (the owner's findings)
2. docs/sprint3/SPRINT3_PLAN.md (phases, acceptance, coverage of every test note)
3. docs/sprint3/SPEC_CHANGES.md (behaviour contract; wins over PRODUCT_SPEC.md where they conflict)
4. docs/sprint3/DATA_MODEL_V3.md and docs/sprint3/EXPORT_FORMAT_V3.md (schema v3, backup v3)
5. docs/sprint3/SCREENS_SPRINT3.md and docs/wireframes/README.md plus the *.dc.html files for every screen you touch (visual source of truth; exact values are in the markup)
6. docs/sprint3/DECISIONS_SPRINT3.md (decisions, assumptions, open questions)
7. CLAUDE.md, then docs/PRODUCT_SPEC.md, docs/DATA_MODEL.md, docs/SCREENS.md, docs/DESIGN_TOKENS.md, docs/DECISIONS.md, docs/WIREFRAME_SAMPLE_DATA.md (earlier documents; they stay valid except where sprint 3 files change them)
8. docs/SPRINT2_REPORT.md and docs/SPRINT2_PRODUCT_SUMMARY.md if present (what sprint 2 built and learned)

Precedence: wireframes for how it looks; docs/sprint3/SPEC_CHANGES.md, then PRODUCT_SPEC.md, DATA_MODEL.md and the backup format for how it behaves; SCREENS_SPRINT3.md and DESIGN_TOKENS.md fill gaps. Never resolve a conflict silently; log it in docs/DECISIONS.md.

THE WIREFRAMES ARE THE VISUAL SOURCE OF TRUTH
- Read the matching docs/wireframes/*.dc.html for every screen you build or change and take hex values, sizes, radii, padding, font sizes and copy from it. Same design language, tokens only, no default Material look leaking through, no redesign. Both themes (dark was drawn; light is judged against docs/DESIGN_TOKENS.md).
- Changed screens: Home, Menu, Exercises, New exercise, Edit exercise, Tools, Log sets, Calendar, Settings, Hidden items, Routine in progress, Cardio activity (redesigned), Edit cardio activity. New screens: 39 to 53. Superseded screens 5, 17 and 27 (Categories, Categories empty, Edit category) must NOT be built; their files are not in the repo. SCREENS_SPRINT3.md lists everything and what is NOT wireframed (build those minimally and log them).
- Some wireframe artboards are thin wrappers that import another file with a flag (for example HomeStreak imports Main); read the imported file for the markup (docs/wireframes/README.md says which).

HOW TO WORK
- Follow docs/sprint3/SPRINT3_PLAN.md strictly in order. This session: do Phase T0 and Phase T1 only, then stop and report.
- Phase T0 is documents only: for this sprint the owner authorises you to merge docs/sprint3/* into docs/PRODUCT_SPEC.md, docs/DATA_MODEL.md, docs/SCREENS.md, docs/DECISIONS.md and docs/TEST_NOTES.md, to replace docs/EXPORT_FORMAT.md with docs/sprint3/EXPORT_FORMAT_V3.md, and to update CLAUDE.md, exactly as the plan says. Keep the meaning identical; do not edit rules while merging. After T0, stop so I can read your list of changes before you start T1.
- Phase T1 removes Home's share button and swaps the Finish workout dialog's emphasis (the sprint 2 phone checks all passed, so there is nothing to reopen unless I report a new problem).
- Domain logic stays in domain/ and core/ with unit tests written first (conversion, week and streak maths, statistics windows, completion matching, cardio fields and prefill). All "now" values come from the injected Clock. Tokens only in feature code.
- Gestures: one gesture layer implements the swipe convention (NAV-10 to NAV-18). Every page declares its type; do not add per-page gesture code. Anything touching the edge swipe or system gestures needs a check on my phone (3-button navigation); tell me exactly what to test.
- Database: schema v3 is the app's second migration. Never edit shipped v1 or v2 definitions. Add a migration step with migration tests (DATA_MODEL_V3.md section 9). Before any build that migrates my data, remind me to export a backup first.
- If a document is ambiguous or silent, pick the smallest sensible option that is easy to change, log it in docs/DECISIONS.md and mention it in the report. If a decision would change documented behaviour, a spec rule or the look of a wireframe, stop and ask me.
- Check pub.dev for current package versions and APIs before using any package. No network calls, analytics, ads, billing or new permissions beyond what the spec says.
- Environment: C: is nearly full; set TMP and TEMP to D:\AndroidAVD\tmp\flutter for Flutter commands. Stop the Gradle daemon after builds. The emulator cannot show 3-button navigation and has no audio.
- Run `dart format .`, `flutter analyze` and `flutter test` before finishing. All must be clean. Commit "phase T<N>: <summary>".

REPORT FORMAT
(1) What you built, (2) test results, (3) visual fidelity notes for anything UI-related (screen, wireframe compared, remaining differences), (4) decisions and deviations, (5) open questions and what you need from me (including any real-device test you need me to run), (6) the next phase. Also list which TEST_NOTES items are now fixed. Do not start the next phase until I say so.

```

## 2. Continue prompt (use for each following phase; replace N)

```
Continue with Phase T<N> of docs/sprint3/SPRINT3_PLAN.md. Re-read CLAUDE.md, docs/TEST_NOTES.md, docs/DECISIONS.md (I may have answered open questions there or below) and the parts of docs/PRODUCT_SPEC.md, docs/DATA_MODEL.md, docs/SCREENS.md and docs/sprint3/*.md that the phase references. First run `git status`, `dart format .`, `flutter analyze` and `flutter test` and confirm the repo is clean and green; if it is not, fix that first and tell me.

My answers and feedback since your last report: [answers, corrections, newly found test notes (add them to docs/TEST_NOTES.md with new numbers), or "none"].

VISUAL FIDELITY PROTOCOL (mandatory for any phase that builds or changes UI)
1. Before coding, open the wireframe markup for each screen you will touch (file map in docs/wireframes/README.md, new screens in docs/sprint3/SCREENS_SPRINT3.md; screenshots in docs/wireframes/screenshots/ if present). Write a short list of the exact values you will use (colors, sizes, radii, spacing, font sizes, copy).
2. Build the screen from shared components and tokens. Match layout and proportions at 390 dp width. The expected result is a pixel-faithful reproduction of the wireframe, within normal Flutter rendering differences.
3. Run the app with the fixed Clock (Mon 12 Oct 2026, 17:00), theme dark, and the debug seeder profile for the screen (docs/WIREFRAME_SAMPLE_DATA.md, including its sprint 2 and sprint 3 appendices). Screenshot every screen state: default, empty variant, sheets, dialogs and modals, tab states, and every state the wireframe shows through its interactive controls (for example the Statistics range chips, the unit switch, the Discard dialog).
4. Compare each screenshot with the wireframe, element by element: app bar, cards, spacing, radii, colors, font family/weight/size, icons, chips, buttons, switches, dialogs, copy text. List every difference.
5. Fix every difference you can. Repeat 3 to 5 until a side-by-side comparison shows no visible difference. Then run robustness checks, which are not fidelity targets: 360 dp and 412 dp widths, font scale 1.3, a 48 dp bottom inset (3-button navigation), and the same screen in light mode.
6. In your report, include the per-screen comparison result and anything you could not match, with the reason.

BEHAVIOUR AND SAFETY
- Domain logic only in domain/ and core/ with unit tests written first; all "now" through Clock; decisions logged; no scope creep; gestures only through the gesture layer.
- Anything that touches the system (insets, edge swipes, notifications, sound, files, background work) needs a real-device check on my phone: list exactly what I should test and how, at the end of your report.
- Schema or backup work: keep the v1 and v2 fixtures and tests; never edit shipped v1 or v2 schemas.

Finish with format, analyze, tests, a commit "phase T<N>: <summary>", update the statuses in docs/TEST_NOTES.md for anything fixed, and the six-part report. Do not start the next phase until I say so.


Please run the emulator and all work strictly on D:
```

## 3. Review prompt (after phases T4, T7 and T9)

```
Do a visual fidelity and behaviour review of sprint 3 so far, no new features.
(1) For every new or changed screen implemented so far, compare the running app (dark and light, 390 dp, seeder profiles) with its wireframe markup in docs/wireframes/. Produce a table: screen, element, wireframe value, app value, status.
(2) Check every TEST_NOTES item marked fixed against its rule in docs/sprint3/SPEC_CHANGES.md and prove it with a test or a described manual check. List any item that is only partly fixed.
(3) Re-check behaviour for the areas touched: the swipe table in SPEC_CHANGES A3 for every page type (including a page added after the convention), weekly streak maths (grace rule for the current week, week start Mon and Sun), statistics windows and buckets, routine completion matching and Discard conditions, the unit switch (converts, persists per exercise, stored kg unchanged), the date/time modal (no future, changed marker), the category filter (single choice, resets to All, hidden categories absent), rename and hide, the Home routine line and "DETAILS" label rule, the 5-second streak banner, cardio as its own area (never in Exercises, no category), cardio fields (hide keeps values, prefill, history rows, graph), migration from a v2 database, backup import of v1, v2 and v3 files. Add missing tests.
(4) Look for logic inside widgets that belongs in domain/, per-page gesture code outside the gesture layer, hard-coded colors or sizes, default Material styling leaking through, DateTime.now() outside Clock, missing semantics labels and actions on new controls, touch targets under 44 dp, and lists that ignore the bottom inset or are not lazy.
Report findings first, then fix, then re-run format, analyze and tests.
```

## 4. Tips for whoever runs the sessions

- One phase per session, two small ones at most. T3 (categories), T4 (swipes), T5 (migration), T7 (statistics) and T8 (cardio) each deserve their own session.
- **Export your data before installing a build with the schema migration (T5 and later).** Settings > Import / Export > Export backup. Keep that file safe and never put it in the repo.
- Add every new finding to `docs/TEST_NOTES.md` as it happens (next number, same format) and paste it into the continue prompt.
- Real-device checks only you can do: the Log screen with many sets and the unit switch (T2), the category filter (T3), the swipes on every page type (T4), Discard and Finish (T6), a streak across a week boundary and the 5-second banner (T7), a cardio walkthrough (T8), export and import across a reinstall (T5, T9).
- Wireframe screenshots: save a PNG per artboard as `docs/wireframes/screenshots/NN-title.png` if you can, so the agent can compare images as well as markup. After changing any wireframe, re-copy the files into the repo.
- Read the report's "decisions and deviations" first. That is where drift starts.

What to check by hand before approving each phase:

| Phase | Check by hand                                                                                                                                                                                              |
| ----- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| T0    | Read the merge list; spot-check two rules in `PRODUCT_SPEC.md` against `SPEC_CHANGES.md`                                                                                                                   |
| T1    | Home has no share button; the Finish dialog's top button is "Finish, keep routine as it was"                                                                                                               |
| T2    | Add five sets: they fit. Change the time via the modal: dot and header appear. Switch kg to lb: the number converts and History shows lb                                                                   |
| T3    | The menu has no Categories. The category pill on Exercises opens a sheet; pick any category in two taps. Rename a category in New exercise; hide and show one in Settings > Categories                     |
| T4    | Each swipe in the table on your phone: main pages, back from an exercise, History week, Calendar month, Weight tabs; nothing fights the graph or the drawer                                                |
| T5    | Back up first. Install over your data: nothing lost. Import an old export: works                                                                                                                           |
| T6    | Finish a routine with a skip: Home and Calendar show its name as a text line, and Home has no "Details" label. Start a routine, change your mind: Discard works; log one exercise: it becomes Finish       |
| T7    | Streak number matches your own count; Statistics totals match History; swipes move the window; the banner floats at the bottom, vanishes after 5 seconds and appears once                                  |
| T8    | Cardio has its own menu item and list; create Stairmaster with Level, Calories and Floors; log, finish, see it everywhere; it is not in Exercises; add it to a routine; hide Floors: old values still show |
| T9    | Side by side with the wireframes in dark and light; large font size; TalkBack on the new controls                                                                                                          |
