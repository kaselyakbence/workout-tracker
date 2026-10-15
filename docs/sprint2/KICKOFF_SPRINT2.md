# Prompts for the sprint 2 agent session

Copy the prompt in section 1 into the session (in the project repo, with `CLAUDE.md`, `docs/`, `docs/sprint2/`, `docs/TEST_NOTES.md` and `docs/wireframes/` in place). Use section 2 after each phase, section 3 for review rounds.

Sprint 2 goal: the app has every function the owner personally uses. Scope: all 13 findings in `docs/TEST_NOTES.md`, cardio logging and routines. Out of scope: release readiness, preset exercises, tutorials, Analysis and records.

## 1. Kickoff prompt

```
You are continuing the build of "Workout Tracker" (working title), a local-first Android workout tracker in Flutter. Sprint 1 (the MVP) is done and in the owner's hands. You are now doing SPRINT 2. Your job is to implement it phase by phase so that new and changed screens LOOK like the approved wireframes and behave exactly as documented.

SPRINT 2 SCOPE (owner decision D32)
- Fix or implement ALL 13 items in docs/TEST_NOTES.md. They are the most important input; none may be dropped. Mark each `fixed` in that file when done (never delete items).
- Add cardio logging and flexible routines, as specified in docs/sprint2/SPEC_CHANGES.md.
- OUT OF SCOPE: release readiness, preset exercises, tutorials, Analysis and personal records. Log such requests in the parked list in docs/DECISIONS.md.

READ, IN THIS ORDER
1. docs/TEST_NOTES.md (the owner's findings)
2. docs/sprint2/SPRINT2_PLAN.md (phases, acceptance, coverage of every test note)
3. docs/sprint2/SPEC_CHANGES.md (behaviour contract; wins over PRODUCT_SPEC.md where they conflict)
4. docs/sprint2/DATA_MODEL_V2.md and docs/sprint2/EXPORT_FORMAT_V2.md (schema v2, backup v2)
5. docs/sprint2/SCREENS_SPRINT2.md and docs/wireframes/README.md plus the *.dc.html files for every screen you touch (visual source of truth, exact values are in the markup)
6. docs/sprint2/DECISIONS_SPRINT2.md (decisions, assumptions, open questions)
7. CLAUDE.md, then docs/PRODUCT_SPEC.md, docs/DATA_MODEL.md, docs/SCREENS.md, docs/DESIGN_TOKENS.md, docs/DECISIONS.md, docs/WIREFRAME_SAMPLE_DATA.md (sprint 1 documents; they stay valid except where sprint 2 files change them)
8. docs/SPRINT1_REPORT.md and docs/SPRINT1_PRODUCT_SUMMARY.md if present (what sprint 1 built and learned)
docs/OLD_APP_MIGRATION.md is context only.

Precedence: wireframes for how it looks; docs/sprint2/SPEC_CHANGES.md, then PRODUCT_SPEC.md, DATA_MODEL.md and the backup format for how it behaves; SCREENS_SPRINT2.md and DESIGN_TOKENS.md fill gaps. Never resolve a conflict silently; log it in docs/DECISIONS.md.

THE WIREFRAMES ARE THE VISUAL SOURCE OF TRUTH
- Exactly as in sprint 1: read the matching docs/wireframes/*.dc.html for every screen you build or change and take hex values, sizes, radii, padding, font sizes and copy from it. Same design language, tokens only, no default Material look leaking through, no redesign. Both themes (dark was drawn; light is judged against docs/DESIGN_TOKENS.md).
- Changed screens: Home, Menu, Exercises, New exercise, Settings, Edit exercise. New screens: 29 to 36 (cardio, routines). See SCREENS_SPRINT2.md for the list and for what is NOT wireframed (build those minimally and log them).

HOW TO WORK
- Follow docs/sprint2/SPRINT2_PLAN.md strictly in order. This session: do Phase S0 and Phase S1 only, then stop and report.
- Phase S0 is documents only: for this sprint the owner authorises you to merge docs/sprint2/* into docs/PRODUCT_SPEC.md, docs/DATA_MODEL.md, docs/SCREENS.md and docs/DECISIONS.md, and to replace docs/EXPORT_FORMAT.md with docs/sprint2/EXPORT_FORMAT_V2.md, exactly as described in the plan, and to update CLAUDE.md. Keep the meaning identical; do not edit rules while merging. After S0, stop and let me read your list of changes before you start S1.
- Phase S1 fixes the bottom-inset bugs and removes Home's "+" button. These need a phone with 3-button navigation: ask me to test on mine, or use a second lighter emulator with 3-button navigation. The tests must reproduce the bug first (the skipped test navigation_bar_insets_test.dart is the starting point).
- Domain logic stays in domain/ and core/ with unit tests written first (timer state, prefill, cardio metrics, routine run states). All "now" values come from the injected Clock. Tokens only in feature code.
- Database: schema v2 is the app's first migration. Never edit the shipped v1 definition. Add a migration step with migration tests (see DATA_MODEL_V2.md section 8). Before any build that migrates my data, remind me to export a backup first.
- If a document is ambiguous or silent, pick the smallest sensible option that is easy to change, log it in docs/DECISIONS.md and mention it in the report. If a decision would change documented behaviour, a spec rule or the look of a wireframe, stop and ask me.
- Check pub.dev for current package versions and APIs before using any package. No network calls, analytics, ads, billing or new permissions beyond what the spec says.
- Environment: C: is nearly full; set TMP and TEMP to D:\AndroidAVD\tmp\flutter for Flutter commands. Stop the Gradle daemon after builds. The existing emulator cannot show 3-button navigation.
- Run `dart format .`, `flutter analyze` and `flutter test` before finishing. All must be clean. Commit "phase S<N>: <summary>".

REPORT FORMAT
(1) What you built, (2) test results, (3) visual fidelity notes for anything UI-related (screen, wireframe compared, remaining differences), (4) decisions and deviations, (5) open questions and what you need from me (including any real-device test you need me to run), (6) the next phase. Also list which TEST_NOTES items are now fixed. Do not start the next phase until I say so.
```

## 2. Continue prompt (use for each following phase; replace N)

```
Continue with Phase S<N> of docs/sprint2/SPRINT2_PLAN.md. Re-read CLAUDE.md, docs/TEST_NOTES.md, docs/DECISIONS.md (I may have answered open questions there or below) and the parts of docs/PRODUCT_SPEC.md, docs/DATA_MODEL.md, docs/SCREENS.md and docs/sprint2/*.md that the phase references. First run `git status`, `dart format .`, `flutter analyze` and `flutter test` and confirm the repo is clean and green; if it is not, fix that first and tell me.

My answers and feedback since your last report: [answers, corrections, newly found test notes (add them to docs/TEST_NOTES.md with new numbers), or "none"].

VISUAL FIDELITY PROTOCOL (mandatory for any phase that builds or changes UI)
1. Before coding, open the wireframe markup for each screen you will touch (file map in docs/wireframes/README.md, new screens in docs/sprint2/SCREENS_SPRINT2.md; screenshots in docs/wireframes/screenshots/ if present). Write a short list of the exact values you will use (colors, sizes, radii, spacing, font sizes, copy).
2. Build the screen from shared components and tokens. Match layout and proportions at 390 dp width. The expected result is a pixel-faithful reproduction of the wireframe, within normal Flutter rendering differences.
3. Run the app with the fixed Clock (Mon 12 Oct 2026, 17:00), theme dark, and the debug seeder profile for the screen (docs/WIREFRAME_SAMPLE_DATA.md, including its sprint 2 appendix). Screenshot every screen state: default, empty variant, sheets and dialogs, tab states, and any state the wireframe shows through its interactive controls (for example the Weight tabs, the routine run dialog, the Settings switch).
4. Compare each screenshot with the wireframe, element by element: app bar, cards, spacing, radii, colors, font family/weight/size, icons, chips, buttons, switches, dialogs, copy text. List every difference.
5. Fix every difference you can. Repeat 3 to 5 until a side-by-side comparison shows no visible difference. Then run robustness checks, which are not fidelity targets: 360 dp and 412 dp widths, font scale 1.3, the bottom inset of 3-button navigation (48 dp), and the same screen in light mode.
6. In your report, include the per-screen comparison result and anything you could not match, with the reason.

BEHAVIOUR AND SAFETY
- Domain logic only in domain/ and core/ with unit tests written first; all "now" through Clock; decisions logged; no scope creep.
- Anything that touches the system (insets, notifications, sound, files, background work) needs a real-device check on my phone: list exactly what I should test and how, at the end of your report.
- Schema or backup work: keep the v1 fixtures and tests; never edit the shipped v1 schema.

Finish with format, analyze, tests, a commit "phase S<N>: <summary>", update the statuses in docs/TEST_NOTES.md for anything fixed, and the six-part report. Do not start the next phase until I say so.
```

## 3. Review prompt (after phases S3, S7 and S9)

```
Do a visual fidelity and behaviour review of sprint 2 so far, no new features.
(1) For every new or changed screen implemented so far, compare the running app (dark and light, 390 dp, seeder profiles) with its wireframe markup in docs/wireframes/. Produce a table: screen, element, wireframe value, app value, status.
(2) Check every TEST_NOTES item marked fixed against its rule in docs/sprint2/SPEC_CHANGES.md and prove it with a test or a described manual check. List any item that is only partly fixed.
(3) Re-check behaviour for the areas touched: timer state machine (idle after zero, auto-start off, per-exercise rest time, Finish resets), prefill set by set (changed value does not carry, beyond the last session follows the previous set), effective weight unit in every place listed in UNIT-11 and totals in the Settings unit, cardio totals vs maxima, routine run states and update-routine result, version 1 backup import, migration from a v1 database. Add missing tests.
(4) Look for logic inside widgets that belongs in domain/, hard-coded colors or sizes, default Material styling leaking through, DateTime.now() outside Clock, missing semantics labels and actions on new controls (switch, chips, drag handle, swap, skip), touch targets under 44 dp, and lists that are not lazy or ignore the bottom inset.
Report findings first, then fix, then re-run format, analyze and tests.
```

## 4. Tips for whoever runs the sessions
- One phase per session, two small ones at most. S4 (migration), S6 (notification), S7 (cardio) and S8 (routines) each deserve their own session.
- **Export your data before installing a build that includes the schema migration (S4 and later).** Settings > Import / Export > Export backup, and keep that file somewhere safe. Never put it in the repo.
- Add every new finding to `docs/TEST_NOTES.md` as it happens (next number, same format) and paste it into the continue prompt.
- Real-device checks only you can do (the agent will tell you exactly what): 3-button navigation on every screen with a "+" or a long list (S1), rest timer with the screen off and the notification (S2, S6), swipe on the graph (S3), a cardio and a routine walkthrough (S7, S8), export and import across a reinstall (S4, S9).
- Wireframe screenshots: if you can, save a PNG per artboard as `docs/wireframes/screenshots/NN-title.png` so the agent can compare images as well as markup. After changing any wireframe, re-copy the files into the repo.
- Read the report's "decisions and deviations" first. That is where drift starts.

What to check by hand before approving each phase:

| Phase | Check by hand |
|---|---|
| S0 | Read the merge list; spot-check two rules in `PRODUCT_SPEC.md` against `SPEC_CHANGES.md` |
| S1 | On your phone: "+" buttons and the end of every long list are fully visible above the buttons; Home has no "+" |
| S2 | Timer returns to the rest time after it ends, on any exercise; auto-start switch works; Finish exercise stops the timer |
| S3 | Raise reps, open History, come back: still raised. Swipe between tabs. Start a new session: sets follow last session's sets |
| S4 | Back up first. Install over your data: nothing lost. Import an old export: works |
| S5 | Set an exercise to lb: lb everywhere for it, Home total stays in the Settings unit. Custom rest time sticks; "Use default rest time" resets it |
| S6 | Start the timer, leave the app: countdown in the shade; it disappears on pause, reset, finish and at zero |
| S7 | Create Stairmaster (Level, Calories), log 2 intervals, finish; see it on Home, History, Calendar, Graph; export and import it |
| S8 | Build a routine, start it, skip one, swap one, add one, finish and update; kill the app mid-run and resume |
| S9 | Side by side with the wireframes in dark and light; large font size; TalkBack on the new controls |
