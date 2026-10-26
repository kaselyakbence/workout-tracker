# Prompts for the sprint 4 agent session

Copy the prompt in section 1 into the session (in the project repo, with `CLAUDE.md`, `docs/`, `docs/sprint4/`, `docs/TEST_NOTES.md` and `docs/wireframes/` in place; unzip `wireframes-sprint4.zip` into the repo first so that `docs/wireframes/` has the sprint 4 boards). Use section 2 after each phase, section 3 for review rounds.

Sprint 4 goal: an app a stranger can pick up. The owner's phone-note fixes (TEST_NOTES 25 to 34), a static header with a page bar and a streak pill, a first-run flow with loadable presets, six one-time hints and a backup reminder. Sprint 3 is built but has not been tested on the owner's phone yet. Out of scope: ads, billing, consent, release readiness, translated presets, personal records and Analysis.

## 1. Kickoff prompt

```
You are continuing the build of "Workout Tracker" (working title), a local-first Android workout tracker in Flutter. Sprints 1, 2 and 3 are built. You are now doing SPRINT 4. Implement it phase by phase so that new and changed screens LOOK like the approved wireframes and behave exactly as documented.

SPRINT 4 SCOPE (owner decision S4-D1)
- The owner's items 25 to 34 (see docs/sprint4/TEST_NOTES_ADDITIONS.md): default category on New exercise, Settings out of the swipe loop, a swipe indicator, kg/lb rounding, the suggestion from the original measurement, a Cardio chip in the add-to-routine picker, the streak as a header badge, the Tools order, editing a set before finishing the exercise, and a static header and + button. None may be dropped. Mark each `fixed` when done; never delete items.
- The decisions on the sprint 3 open questions (docs/sprint4/SPEC_CHANGES.md section A): Discard changes dialogs, expired routine runs record a completion, the Reset label, Statistics chart labels.
- NEW: a static header with a five-segment page bar and a streak pill that opens a sheet with the last 12 weeks; a first-run flow (Welcome, Units, Start); loadable presets (packs of exercises, cardio activities and routines); six one-time hints; a backup reminder with "Last exported" lines.
- The sprint 3 findings from the owner's phone testing may arrive during the sprint; they continue from TEST_NOTES #35.
- OUT OF SCOPE: ads, rewarded ads, billing, consent message, a Remove ads entry, release readiness (final name, package id, icon, privacy policy URL, Play listing), translated presets, personal records and Analysis, tappable streak dots. Log requests in the parked list in docs/DECISIONS.md.

READ, IN THIS ORDER
1. docs/TEST_NOTES.md (the owner's findings; items 25 to 34 are added by docs/sprint4/TEST_NOTES_ADDITIONS.md)
2. docs/sprint4/SPRINT4_PLAN.md (phases, acceptance, coverage of every test note and rule)
3. docs/sprint4/SPEC_CHANGES.md (behaviour contract; wins over PRODUCT_SPEC.md where they conflict)
4. docs/sprint4/DATA_MODEL_V4.md (per-install state, the preset loader, conditional migration; the backup stays v3)
5. docs/sprint4/SCREENS_SPRINT4.md and docs/wireframes/README.md plus the *.dc.html files for every screen you touch (visual source of truth; exact values are in the markup)
6. docs/sprint4/DECISIONS_SPRINT4.md (decisions, assumptions, open questions)
7. docs/sprint4/PRESETS.md and docs/sprint4/presets.json (draft preset data) and docs/sprint4/SAMPLE_DATA_SPRINT4.md (seeder profiles)
8. CLAUDE.md, then docs/PRODUCT_SPEC.md, docs/DATA_MODEL.md, docs/SCREENS.md, docs/DESIGN_TOKENS.md, docs/DECISIONS.md, docs/WIREFRAME_SAMPLE_DATA.md, docs/sprint3/* (earlier documents; they stay valid except where sprint 4 files change them)
9. docs/SPRINT3_PRODUCT_SUMMARY.md and docs/SPRINT3_DESIGN_NOTES.md (what sprint 3 built and where it differs from the wireframes)

Precedence: wireframes for how it looks; docs/sprint4/SPEC_CHANGES.md, then docs/sprint3/SPEC_CHANGES.md, PRODUCT_SPEC.md, DATA_MODEL.md and the backup format for how it behaves; SCREENS_SPRINT4.md and DESIGN_TOKENS.md fill gaps. Never resolve a conflict silently; log it in docs/DECISIONS.md.

THE WIREFRAMES ARE THE VISUAL SOURCE OF TRUTH
- Read the matching docs/wireframes/*.dc.html for every screen you build or change and take hex values, sizes, radii, padding, font sizes and copy from it. Same design language, tokens only, no default Material look leaking through, no redesign. Both themes (dark was drawn; light is judged against docs/DESIGN_TOKENS.md and rule D26, see LIGHT-1).
- Changed screens: Home, Exercises, Cardio, Routines, Tools (new header, pill and page bar; Home also loses the streak banner), New exercise, Edit exercise, Edit cardio activity, Log sets, Cardio activity, Settings, Import / Export, Statistics, Date and time, the empty states of Home, Exercises, Cardio and Routines. New screens: 54 to 74. Screens 73 and 74 are preset data references, not app screens. SCREENS_SPRINT4.md lists everything and what is NOT wireframed (build those minimally and log them).
- Some wireframe artboards are thin wrappers that import another file with a flag (for example HomeStreak imports Main with sheet, HomeHintBackup imports Main with hint, ExerciseLogEditSet imports ExerciseLog with edit-set); read the imported file for the markup (SCREENS_SPRINT4.md says which).
- Ignore the six AdBanner* boards: they are sprint 5 explorations with the old header and are NOT part of this sprint.

HOW TO WORK
- Follow docs/sprint4/SPRINT4_PLAN.md strictly in order. This session: do Phase U0 only, then stop and report.
- Phase U0 is documents and read-only code checks: for this sprint the owner authorises you to merge docs/sprint4/* into docs/PRODUCT_SPEC.md, docs/DATA_MODEL.md, docs/SCREENS.md, docs/DECISIONS.md, docs/TEST_NOTES.md, docs/WIREFRAME_SAMPLE_DATA.md and docs/wireframes/README.md, and to update CLAUDE.md, exactly as the plan says. docs/EXPORT_FORMAT.md stays at v3. Keep the meaning identical; do not edit rules while merging. Answer the eight code checks in the plan with a recommendation each. After U0, stop so I can read your list of changes and findings before you start U1. If a check needs a migration or changes the scope, ask me.
- Domain logic stays in domain/ and core/ with unit tests written first (rounding and the round trip, original-measurement prefill, week windows and streak maths with each week start, expiry completions, backup reminder thresholds, hint selection, preset loading). All "now" values come from the injected Clock. Tokens only in feature code.
- Gestures: the sprint 3 gesture layer owns swipes (NAV-10 to NAV-18). The header, page bar and + are built through it; do not add per-page gesture code. Anything touching the edge swipe or system gestures needs a check on my phone (3-button navigation); tell me exactly what to test.
- Database: the preferred outcome is no schema change (DATA_MODEL_V4.md). If a check shows a migration is needed, never edit shipped v1, v2 or v3 definitions: add a migration step with migration tests and ask me first. Before any build that migrates my data, remind me to export a backup first.
- If a document is ambiguous or silent, pick the smallest sensible option that is easy to change, log it in docs/DECISIONS.md and mention it in the report. If a decision would change documented behaviour, a spec rule or the look of a wireframe, stop and ask me. Items marked PROPOSED in the spec are suggestions: build them as written and list every one in the report.
- Check pub.dev for current package versions and APIs before using any package. No network calls, analytics, ads, billing or new permissions beyond what the spec says.
- Environment: C: is nearly full; set TMP and TEMP to D:\AndroidAVD\tmp\flutter for Flutter commands. Stop the Gradle daemon after builds. The emulator cannot show 3-button navigation and has no audio.
- Run `dart format .`, `flutter analyze` and `flutter test` before finishing. All must be clean. Commit "phase U<N>: <summary>".

REPORT FORMAT
(1) What you built, (2) test results, (3) visual fidelity notes for anything UI-related (screen, wireframe compared, remaining differences), (4) decisions and deviations, (5) open questions and what you need from me (including any real-device test you need me to run), (6) the next phase. Also list which TEST_NOTES items are now fixed. Do not start the next phase until I say so.

```

## 2. Continue prompt (use for each following phase; replace N)

```
Continue with Phase U<N> of docs/sprint4/SPRINT4_PLAN.md. Re-read CLAUDE.md, docs/TEST_NOTES.md, docs/DECISIONS.md (I may have answered open questions there or below) and the parts of docs/PRODUCT_SPEC.md, docs/DATA_MODEL.md, docs/SCREENS.md and docs/sprint4/*.md that the phase references. First run `git status`, `dart format .`, `flutter analyze` and `flutter test` and confirm the repo is clean and green; if it is not, fix that first and tell me.

My answers and feedback since your last report: [answers, corrections, newly found test notes (add them to docs/TEST_NOTES.md from #35 on, with new numbers), or "none"].

VISUAL FIDELITY PROTOCOL (mandatory for any phase that builds or changes UI)
1. Before coding, open the wireframe markup for each screen you will touch (file map in docs/wireframes/README.md, new screens in docs/sprint4/SCREENS_SPRINT4.md; screenshots in docs/wireframes/screenshots/ if present). Write a short list of the exact values you will use (colors, sizes, radii, spacing, font sizes, copy).
2. Build the screen from shared components and tokens. Match layout and proportions at 390 dp width. The expected result is a pixel-faithful reproduction of the wireframe, within normal Flutter rendering differences.
3. Run the app with the fixed Clock (Mon 12 Oct 2026, 17:00), theme dark, and the debug seeder profile for the screen (docs/WIREFRAME_SAMPLE_DATA.md, including its sprint 2, sprint 3 and sprint 4 appendices). Screenshot every screen state: default, empty variant, sheets, dialogs and modals, and every state the wireframe shows through its interactive controls (for example the streak sheet, the unit switch, the edit-set state, each hint, the preview dialog).
4. Compare each screenshot with the wireframe, element by element: header, page bar, pill, cards, spacing, radii, colors, font family/weight/size, icons, chips, buttons, switches, dialogs, copy text. List every difference.
5. Fix every difference you can. Repeat 3 to 5 until a side-by-side comparison shows no visible difference. Then run robustness checks, which are not fidelity targets: 360 dp and 412 dp widths, font scale 1.3, a 48 dp bottom inset (3-button navigation), and the same screen in light mode.
6. In your report, include the per-screen comparison result and anything you could not match, with the reason.

BEHAVIOUR AND SAFETY
- Domain logic only in domain/ and core/ with unit tests written first; all "now" through Clock; decisions logged; no scope creep; gestures only through the gesture layer; items marked PROPOSED built as written and listed.
- Anything that touches the system (insets, edge swipes, notifications, sound, files, background work) needs a real-device check on my phone: list exactly what I should test and how, at the end of your report.
- Schema or backup work: keep the v1, v2 and v3 fixtures and tests; never edit shipped schemas; ask before any migration.

Finish with format, analyze, tests, a commit "phase U<N>: <summary>", update the statuses in docs/TEST_NOTES.md for anything fixed, and the six-part report. Do not start the next phase until I say so.


Please run the emulator and all work strictly on D:
```

## 3. Review prompt (after phases U5, U7 and U9)

```
Do a visual fidelity and behaviour review of sprint 4 so far, no new features.
(1) For every new or changed screen implemented so far, compare the running app (dark and light, 390 dp, seeder profiles) with its wireframe markup in docs/wireframes/. Produce a table: screen, element, wireframe value, app value, status.
(2) Check every TEST_NOTES item marked fixed against its rule in docs/sprint4/SPEC_CHANGES.md and prove it with a test or a described manual check. List any item that is only partly fixed.
(3) Re-check behaviour for the areas touched: the five-page loop (Home, Exercises, Cardio, Routines, Tools) and the sprint 3 swipe table for every other page type; the static header, title cross-fade, page bar (including the half-lit segments) and the fixed + (its fade on Home and Tools, its label per page); the streak pill (hidden at 0), the sheet, the 12 dots (filled, gray, outline for the open week), week start Monday, Sunday and Saturday, and the grace rule; rounding to one decimal and the exact round trip, the prefill from the original measurement; editing a set (load, Save set N, Cancel, date unchanged, leaving drops the edit) and the four Discard changes dialogs; the Cardio chip and the "Cardio" name block; expiry completions and their date; the preset loader (skipping, case-insensitive match, routines pointing at existing exercises, Routines locking Gym basics, loading twice, rollback); the first-run flow on a fresh install and the upgrade case; each hint once, one per visit, in order, reset by Replay tutorial; the backup reminder (10 exercises, 14 days, 84 days, 28-day snooze, export clears, import does not); the "Last exported" lines; migration and backup import of v1, v2 and v3 files. Add missing tests.
(4) Look for logic inside widgets that belongs in domain/, per-page gesture code outside the gesture layer, hard-coded colors or sizes, default Material styling leaking through, DateTime.now() outside Clock, missing semantics labels and actions on new controls (the pill, the page bar, the pencil, the hint buttons), touch targets under 44 dp, and lists that ignore the bottom inset or are not lazy.
Report findings first, then fix, then re-run format, analyze and tests.
```

## 4. Tips for whoever runs the sessions

- One phase per session, two small ones at most. U5 (header and pager), U6 (streak), U7 (presets), U8 (first run) and U9 (hints and polish) each deserve their own session. U1 to U4 are small and independent.
- **Export your data before installing a build with a schema migration.** Settings > Import / Export > Export backup. A migration is only expected if the code check in U0 fails (see `DATA_MODEL_V4.md`). Keep that file safe and never put it in the repo.
- Add every new finding to `docs/TEST_NOTES.md` as it happens (from #35, same format) and paste it into the continue prompt.
- Real-device checks only you can do: the edge swipe out of the four edit screens (U3), every swipe across the five pages with 3-button navigation (U5), a streak across a week boundary (U6), loading presets on a database with data (U7), a clean install and an upgrade install (U8), the hint sequence and the backup reminder (U9).
- Wireframe screenshots: save a PNG per artboard as `docs/wireframes/screenshots/NN-title.png` if you can. After changing any wireframe, re-copy the files into the repo.
- The preset lists in `PRESETS.md` are a draft. Approve or edit them before U7, and tell the agent in the continue prompt.
- Read the report's "decisions and deviations" first. That is where drift starts.

What to check by hand before approving each phase:

| Phase | Check by hand |
| ----- | ------------- |
| U0 | Read the merge list and the eight code check findings. Decide on any migration. Spot-check two rules in `PRODUCT_SPEC.md` against `SPEC_CHANGES.md` |
| U1 | Pick Abs on Exercises, tap +: Abs is preselected. Tools order is Calendar, Weight, Statistics, History, Import / Export. No Type row on a cardio activity. The cardio button says "Finish session" |
| U2 | 8 kg shows 17.6 lb and switching back shows 8. The stepper suggestion matches the last record's original unit |
| U3 | Pencil on a set, edit it, Save set 2, Cancel. Edge swipe out of Edit exercise with and without a change |
| U4 | The Cardio chip in the routine picker; a category chip hides cardio; you cannot name a category "Cardio". An expired run still shows the routine on Home |
| U5 | Swipe the five pages: the header and + stay put, only the title and body move; Settings is not in the loop; nothing fights the drawer or the graphs |
| U6 | The pill reads "N week streak" and opens the sheet; 12 dots, the open week is an outline; Statistics has no streak card; no banner on Home |
| U7 | Load presets from Settings: counts are right, existing items are skipped, loading twice adds nothing; routines work |
| U8 | Clean install: Welcome, Units, Start. Start empty and Load presets both end on Home. An upgrade install skips the flow. Replay tutorial reopens it |
| U9 | Each hint appears once, in order. After 10 exercises the backup card shows, "Got it" hides it for 4 weeks, an export clears it. Tools shows "Last exported". Side by side with the wireframes in dark and light, large font size, TalkBack on the new controls |
