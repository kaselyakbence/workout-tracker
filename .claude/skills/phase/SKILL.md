---
name: phase
description: Run one phase of the current sprint plan (or a review round) for this workout tracker, the owner's way, reading only what the phase needs. Use when the owner types /phase U<N> or /phase review.
argument-hint: "U<N> [owner's answers and feedback]  |  review"
disable-model-invocation: true
---

# /phase: one sprint phase, token-lean

Arguments: `$ARGUMENTS`
- First word `U<N>` (any phase id from the current plan): do that phase. The rest is the owner's answers and feedback since the last report. Treat it like the "My answers and feedback" line of the continue prompt: new test notes go into `docs/TEST_NOTES.md` from #35 on, with new numbers.
- First word `review`: do the review round (section "Review round" below), no new features.

CLAUDE.md is already loaded and it still applies. This skill replaces only the *reading* and the *checking* steps of the owner's continue prompt with scripts. Every rule of that prompt stays in force.

## Tools (run from the repo root)

| Need | Command | Instead of |
|---|---|---|
| Phase brief: plan section, every rule's text, test notes, DECISIONS rows | `python .claude/skills/phase/scripts/brief.py U<N>` | reading PRODUCT_SPEC, SPEC_CHANGES, TEST_NOTES, DECISIONS whole |
| Any rule, note or decision | `python .claude/skills/phase/scripts/brief.py NAV-12 FIX-29 N33 D68 Q34` | grepping and opening docs |
| Wireframe markup for one state | `python .claude/skills/phase/scripts/wf.py <Board>` (`--grep <text>`, `--all`, `--list`) | reading `.dc.html` files (wrappers are followed; false `sc-if` branches are hidden) |
| Format, analyze, test | `bash .claude/skills/phase/scripts/check.sh [test paths]` (`--no-test`) | three raw commands with long output (TMP/TEMP on D: are set for you) |
| Emulator screenshot | `bash .claude/skills/phase/scripts/shot.sh "<route>" <name> [wait]`, then `--crop y0:y1 <name>` | hand-written adb sequences |

Rules for reading:
- Start from the brief. Open a full doc section only when the brief points at it (it prints `file:line`) and the text you have is not enough. Read with `offset`/`limit`, never a whole spec file.
- Code: read the files the brief and CLAUDE.md name. For wide searches ("where is X used") use Grep, or an Explore agent if it spans many folders.
- Wireframes: `wf.py --list` maps titles to boards. Read each state once with `wf.py`, write down the exact values, and from then on work from your list. Use `--grep` to re-check one element.
- Screenshots are **not optional** and are not a place to save tokens (rule in step 4.3). Cheap ways to take them: `CAPTURE_DIR=<dir> flutter test test/fidelity/capture_test.dart` (no emulator) or `shot.sh` (emulator; needed for insets, gestures, notifications). Read the half-size image (`<name>.small.png`) and crop the full-size one (`--crop`) only for 1 px details.
- Test runs: during the work, run `check.sh test/<the files you touched>`. Run the full `check.sh` at the start and at the end. Only one `flutter test` may run at a time, and the script says so if it crashes on `sqlite3.dll`.

## Phase procedure (`/phase U<N>`)

1. **Start state.** `git status`, then `bash .claude/skills/phase/scripts/check.sh`. If the repo is not clean and green, fix that first and say so in the report. If someone else's uncommitted work is present, stop and ask.
2. **Brief.** `python .claude/skills/phase/scripts/brief.py U<N>`. Check DECISIONS (the brief shows the matching rows) and the owner's arguments for answers to open questions.
3. **Domain first.** Logic goes in `domain/` and `core/`, with unit tests written first. All "now" values come from `Clock`. Items marked PROPOSED are built as written and listed in the report.
4. **UI work: the fidelity protocol** (mandatory when the phase builds or changes UI):
   1. For each screen and state: `wf.py <Board>`. Write a short list of the exact values (colours, sizes, radii, spacing, font sizes, copy).
   2. Build from shared components and tokens only. Match the wireframe at 390 dp.
   3. **Screenshot every changed or new state**, at least one image each: dark, 390 dp, fixed Clock (Mon 12 Oct 2026, 17:00), the state's seeder profile (`docs/WIREFRAME_SAMPLE_DATA.md` and its appendices). That means default, empty, every sheet, dialog and modal, and each state the wireframe's controls show (for example each Discard dialog, the edit-set state). A change that only alters displayed text or numbers still needs a screenshot of a screen that shows it. Tests and the markup do not replace a screenshot.
   4. Look at each screenshot next to its `wf.py` values, element by element (header, page bar, pill, cards, spacing, radii, colours, font family/weight/size, icons, chips, buttons, switches, dialogs, copy). List every difference.
   5. Fix and re-screenshot until there is no visible difference. Then the robustness checks, also screenshotted: 360 and 412 dp, font scale 1.3, a 48 dp bottom inset, light mode (one image per changed screen per check is enough).
   6. In the report's fidelity section, list every state with the image you took (file name). A state with no image counts as not checked and is listed as such.
5. **Behaviour and safety.** Gestures go only through the gesture layer (NAV-10 to NAV-18). Schema or backup work: keep the v1, v2 and v3 fixtures; never edit shipped schemas; **ask before any migration** and remind the owner to export a backup first. No scope creep: log requests in the parked list. Ambiguities: take the smallest change that is easy to undo, log it in DECISIONS and report it. A change to documented behaviour, a spec rule or a wireframe's look: stop and ask.
6. **Finish.** Full `check.sh` (format, analyze and test all clean). Update the TEST_NOTES statuses (`fixed`, never delete an item) and DECISIONS. Update CLAUDE.md if you learned a gotcha. Commit `phase U<N>: <summary>` (conventional commits, with the attribution trailer).
7. **Report**, then stop. Do not start the next phase.
   1. What you built
   2. Test results
   3. Visual fidelity per screen: wireframe compared, the image taken for each state, remaining differences and why
   4. Decisions and deviations (PROPOSED items included)
   5. Open questions, and the exact real-device checks for the owner's phone (3-button navigation; anything touching insets, edge swipes, notifications, sound, files or background work)
   6. The next phase

   Also list the TEST_NOTES items now fixed.

Before any emulator, adb, APK build or device test, read `docs/DEVICE_NOTES.md` (the emulator and all temporary files stay on D:). Run `android/gradlew --stop` after builds.

## Review round (`/phase review`)

Visual fidelity and behaviour review of the sprint so far, no new features.
1. For every new or changed screen built so far, screenshot the running app (dark and light, 390 dp, seeder profiles; every state) and compare it with `wf.py <Board>`. Output a table: screen, element, wireframe value, app value, status.
2. For each TEST_NOTES item marked fixed: `brief.py N<n>` and its rules. Prove each with a test or a described manual check. List anything only partly fixed.
3. Re-check behaviour of the areas touched, using the review checklist in `docs/sprint4/SPRINT4_PROMPTS.md` section 3 (or the current sprint's prompts file), point (3). Add missing tests.
4. Look for logic in widgets that belongs in `domain/`, per-page gesture code, hard-coded colours or sizes, default Material styling, `DateTime.now()` outside `Clock`, missing semantics labels or actions on new controls, touch targets under 44 dp, and lists that ignore the bottom inset or aren't lazy.

Report the findings first, then fix them, then run the full `check.sh`.
