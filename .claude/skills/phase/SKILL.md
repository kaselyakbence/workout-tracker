---
name: phase
description: Run one phase of the current sprint plan (or a review round) for this workout tracker, the owner's way, reading only what the phase needs. Use when the owner types /phase Y<N> or /phase review.
argument-hint: "Y<N> [owner's answers, feedback, build number]  |  review"
disable-model-invocation: true
---

# /phase: one sprint phase, token-lean

Arguments: `$ARGUMENTS`
- First word `Y<N>` (any phase id of the current plan, `docs/sprint8/SPRINT8_PLAN.md`: Y0 to Y8): do that phase. The rest is the owner's answers and feedback since the last report: answers to open questions, the schema decision (Q85), new test notes (into `docs/TEST_NOTES.md` from **#59** on; `brief.py next` prints the number), the next build number, or "none".
- First word `review`: the review round (below), no new features. The sprint 8 prompts ask for one after Y5 and Y8.

CLAUDE.md is loaded and still applies. This skill replaces the owner's kickoff, continue and review prompts (`docs/sprint8/SPRINT8_PROMPTS.md` sections 1 to 4: don't read that file, everything it says is here or in `brief.py review`).

## Tools (run from the repo root)

| Need | Command |
|---|---|
| Phase brief: plan section, rule texts, test notes, DECISIONS rows | `python .claude/skills/phase/scripts/brief.py Y<N>` |
| Any rule, note or decision | `python .claude/skills/phase/scripts/brief.py WARN-5 SSET-6 N58 D150 Q85` |
| Next free D / Q / A / test note number, where each DECISIONS section ends | `python .claude/skills/phase/scripts/brief.py next` |
| Headings with line ranges of a big doc | `python .claude/skills/phase/scripts/brief.py map PRODUCT_SPEC DESIGN_TOKENS` |
| Review brief: checklist, phase commits, notes fixed this sprint | `python .claude/skills/phase/scripts/brief.py review` |
| Wireframe markup for one state | `python .claude/skills/phase/scripts/wf.py <Board>` (`--grep <text>`, `--all`, `--list`) |
| Format, analyze, test | `bash .claude/skills/phase/scripts/check.sh [test paths]` (`--no-test`) |
| Emulator screenshot | `bash .claude/skills/phase/scripts/shot.sh "<route>" <name> [wait]`, then `--crop y0:y1 <name>` |

The current sprint's `SPEC_CHANGES.md` wins in the brief. Rule ids that print "an older rule with the same id":
- **FIX-40**: the same parked item restated, not a collision.
- **HOME-1 to HOME-5** and **TIME-1 to TIME-7**: real collisions (Q88). Sprint 8's HOME-1 to HOME-5 (Home "last workout") are not PRODUCT_SPEC section 10's (the 4-hour grouping), and sprint 8's TIME-1 to TIME-14 (timed exercises, section 37) are not section 3's (time zones). Cite them as "HOME-1 (sprint 8)" and "TIME-1 (sprint 8)" until the owner answers Q88; never rename silently. Sprint 7's TIMER-1 and sprint 5's LOG-1 to LOG-3 are older cases of the same kind (Q68, Q47).

## Token rules

Spend tokens on building and on screenshots, not on reading.
- **Docs:** start from the brief. Never read a spec doc whole (DECISIONS is over 200 KB, PRODUCT_SPEC about 90 KB, SCREENS about 45 KB). Find the spot with `brief.py map <doc>` or Grep `-n`, then Read with `offset`/`limit`. Append to DECISIONS and TEST_NOTES with Edit at the line `brief.py next` gives, without reading them. Palette values: `docs/sprint7/palettes.json` (small), not the boards.
- **Code:** CLAUDE.md names where things live; go there directly. Grep with `files_with_matches` first, then `content` with `head_limit`. An Explore agent only for questions that span many folders (the Y0 code checks were); keep its conclusion, not its dumps. Don't re-read a file you just edited.
- **Wireframes:** `wf.py --list` maps titles to boards. Read each state once with `wf.py`, write the exact values down, then work from that list (`--grep` to re-check one element). Sprint 8's boards 114 to 169 are drawn in Cobalt dark: read roles, not hex. 138 (`TimedNotifications`) is a reference, 120 to 127 (`WarnSample*`) colour samples; 117 and 153 show a Distance card that INT-6 removes; 62 to 64 and 73 show a Bodyweight pack of 7 (the app has 9). Sprint 7's `Idea*` boards 104 to 112 are app screens, 113 a reference; 102, 103, 107 and 108 are copies of older screens: read only what changed (layout and copy), never their colours. The `HomeColor*` boards (89 to 94) differ from `Main` only in colours. Board 82 (`RemoveAdsSheet`) is a later sprint: don't build it.
- **Commands:** `check.sh test/<files you touched>` during the work; the full `check.sh` only at the start and the end. Pipe long build output through `tail -5` (`flutter build appbundle --release 2>&1 | tail -5`). Only one `flutter test` at a time.
- **Screenshots are not where you save** (step 4.3), but take them cheaply: `CAPTURE_DIR=<dir> flutter test test/fidelity/capture_test.dart --name '<screen> \(dark'` renders only the screens you touched; `shot.sh` for insets, gestures, notifications and their permission prompt, the ad slot, the launcher icon and haptics on a device. Read the half-size `<name>.small.png`; crop the full image only for 1 px details. Eight palettes multiply the images: one per palette per changed state where the phase touches colour, otherwise Cobalt dark plus one light palette; robustness checks in one palette each unless the check is about colour.
- **Report:** tables and short lines, no pasted logs or diffs.

## Sprint 8 rules (from the kickoff and continue prompts)

Scope (S8-D1, D144, nothing cut): finding 58 (Home's last workout), **unusual-value warnings** (WARN-1 to WARN-10), the **typed-time pop-up** (POP-1 to POP-5), **timed exercises** and the stopwatch (TIME-1 to TIME-14 (sprint 8), PR-15 to PR-17, PRE-18, PRE-19), **cardio intervals** (INT-1 to INT-12) and **supersets** (SSET-1 to SSET-10). Out of scope, into the parked list in DECISIONS: real ads, any ads SDK, consent, AdMob IDs, the INTERNET and advertising-ID permissions, the one-time purchase, the Remove ads sheet (board 82), Restore purchase, Play billing and any billing code, weekly-schedule reminders, milestone badges, the Undo message after Finish, store graphics, translated presets.

- **Y1 is an investigation.** Follow `docs/sprint8/HOME_LAST_WORKOUT_INVESTIGATION.md` exactly: no fix, no production code change, no fix proposal; a local test that reproduces it may stay uncommitted. Report in its 8-point format (facts with file and line apart from guesses), set item 58 to `investigating`, and stop. Y2 starts only after the owner's answer (Q83).
- **Schema.** The Y0 plan (`DECISIONS.md`, section 5, Y0 rows; Q85) waits for the owner. **Never migrate before the owner agrees.** Never edit shipped schemas; freeze `test/fixtures/schema_v3.sql` before the v4 step; keep every schema and backup fixture; the backup stays additive (old files import). Remind the owner to export a backup before the first build that migrates.
- **Themes.** Eight palettes (sprint 7's `docs/sprint7/PALETTES.md` and `palettes.json`), roles only, plus the new `warning` and `warningTint` (WARN-3: dark `#D9847C`, light `#B03A32`, the same in every theme; values per palette in `DESIGN_TOKENS.md`, "Warning coral"). Marks use `primary` where it has 3:1 on the background, `primaryText` otherwise (THEME-15). The contrast test covers all eight palettes and the coral.
- **Warnings.** A pure check in `domain/`, tests first: the median of the heaviest set of the last 5 finished sessions, at least 3, compared in kg, thresholds in one place (WARN-4, WARN-5); never blocking, no setting; the button becomes Add anyway, Finish anyway or Save anyway, outlined in coral.
- **Pop-up.** One shared component (54 dp buttons, radius 16, Cancel outlined, Save filled), reused by the rest timer number (44 dp tap area), Edit exercise's Rest time, the cardio Duration and the Time goal. The rest time range waits for Q90.
- **Timed exercises.** Count fixed at creation, Use weight free; old sets never rewritten. The stopwatch works on start and end timestamps from the Clock, has no banner and keeps the screen awake; starting a hold cancels a running rest timer. Y0 check 3 says what the app does for notifications today; **ask before any new permission** (Q86; the recommendation is none).
- **Intervals and supersets.** Field scopes per INT-6; no rest timer for cardio. In a superset the rest timer starts after the last exercise of a round with the longest rest (SSET-6; TIMER-1 (sprint 7) still applies). History, Graph, records and Calendar stay unchanged for supersets.
- **Ads are still MOCK.** No ads SDK, consent platform, AdMob ID, network request for ads, purchase or billing code; ads on by default; the stopwatch overlay has no banner; nothing animates in the ad strip.
- **Motion.** `AppMotion` and `reducedMotion(context)` only, also for the ring and the overtime arc.
- **Release.** Version 0.8.0 (REL-16). The application id does not change; every upload needs a higher build number (the owner gives it, Q84). **Uploads after Y3, Y5, Y7 and Y8** (the `/release` skill). Report the permission list (`aapt2 dump permissions`) on each upload phase.
- **Swipes:** FIX-40 stays parked; no threshold changes; the owner rechecks it in Y8.
- Everything runs on D: (emulator, temp files, builds). Run `android/gradlew --stop` after builds. Before any emulator, adb, APK build or device test, read `docs/DEVICE_NOTES.md`. The emulator has no 3-button navigation and no audio: the stopwatch sounds need the owner's phone.

## Investigation procedure (`/phase Y1`)

1. **Start state.** `git status`, then the full `check.sh`, as in a phase.
2. **Brief.** `brief.py Y1` and `brief.py N58`, then read `docs/sprint8/HOME_LAST_WORKOUT_INVESTIGATION.md` whole (it is the brief and the report format). Y0's code facts: `DECISIONS.md`, section 5, Y0 rows (check 1: what Home, the Calendar and History group on).
3. **Trace, don't fix.** Follow the data from Finish (`finishEntry`, the entry's `performedAt`, `finishedAt`, `createdAt`) to Home's grouping (`WorkoutGrouper`, `latestWorkoutRoutineProvider`) and the Calendar. A failing test that reproduces it is welcome; keep it uncommitted and name its path in the report. No change under `lib/`, no pull request, no fix proposal.
4. **Finish.** Set TEST_NOTES item 58 to `investigating (date, phase Y1)`; DECISIONS only if a fact contradicts a Y0 row. Commit only the docs (`phase Y1: investigate N58 (Home's last workout)`), never the repro test.
5. **Report** in the brief's 8-point format, facts with file and line apart from guesses, then stop. Y2 starts only after the owner's answer (Q83).

## Phase procedure (`/phase Y<N>`, N ≥ 2)

1. **Start state.** `git status`, then the full `check.sh`. Not clean and green: fix it first and say so. Someone else's uncommitted work: stop and ask.
2. **Brief.** `brief.py Y<N>`. Look for answers to open questions in the DECISIONS rows it shows and in the owner's arguments.
3. **Domain first.** Logic in `domain/` and `core/` with unit tests written first (the unusual-value check, the typed time and the timer's time left, the result view's thresholds and the hold timestamps, Count and Use weight in records, volume and the Graph, interval totals and duration-weighted averages, superset groups, rounds and their rest time, the coral contrast); "now" only from `Clock`. PROPOSED items are built as written and listed in the report.
4. **UI: the fidelity protocol** (when the phase builds or changes UI):
   1. Per screen and state: `wf.py <Board>` (new boards: `docs/SCREENS.md`, "Sprint 8 screens"), then a short list of exact values (sizes, radii, spacing, font sizes, copy) and the colour **roles** from PALETTES.md.
   2. Shared components and tokens only; match the wireframe at 390 dp.
   3. **Screenshot every changed or new state**, one image each at least: dark, 390 dp, fixed Clock (Mon 12 Oct 2026, 17:00), the state's seeder profile (`docs/WIREFRAME_SAMPLE_DATA.md` and appendices, sprint 8 included; some sprint 8 profiles name their own Clock). Default, empty, every sheet, dialog and modal, each state the wireframe's controls show, ads on and off where a with-ads board exists, and **each of the eight palettes** where the phase touches colour. A text-only change still needs a screenshot showing it. Tests and markup don't replace a screenshot.
   4. Compare each image with its `wf.py` values element by element (header, page bar, pill, cards, spacing, radii, colours against the palette roles, font family/weight/size, icons, chips, buttons, switches, dialogs, the gap and line above the ad, copy). List every difference.
   5. Fix and re-screenshot until nothing visible differs. Then robustness, also screenshotted (one per changed screen per check): 360 and 412 dp, font scale 1.3, 48 dp bottom inset, the 90 dp banner, and each palette.
   6. The report's fidelity section lists every state with its image file name. A state without an image is "not checked".
5. **Behaviour and safety.** No scope creep: requests go to the parked list in DECISIONS. Ambiguity: the smallest change that is easy to undo, logged in DECISIONS and reported. A change to documented behaviour, a spec rule or a wireframe's look: stop and ask.
6. **Finish.** Full `check.sh` clean. TEST_NOTES statuses (`fixed (date, phase Y<N>): what changed`, never delete an item), DECISIONS (log rows at `brief.py next`), CLAUDE.md gotchas you learned (and its "Current work" paragraph if the sprint's state changed). Commit `phase Y<N>: <summary>` with the attribution trailer.
7. **Report**, then stop; don't start the next phase:
   1. What you built
   2. Test results
   3. Visual fidelity per screen: wireframe compared, image per state (and palette), remaining differences and why
   4. Decisions and deviations (PROPOSED items included)
   5. Open questions and what you need from the owner (build number, a permission decision), and the exact checks for the owner's phone (3-button navigation; anything touching insets, edge swipes, the ad slot, the launcher icon, notifications and their permission, battery saver, files, haptics, sound, background work). The plan's "Device check (owner)" line for the phase is the minimum.
   6. The next phase

   Also list the TEST_NOTES items now fixed.

## Phase <L>0 of a new sprint (documents and code checks, no code diff)

Done for sprint 8 in Y0. For the next sprint, the same steps, token-lean:
1. **Wireframes first:** unzip `docs/sprint<N>/wireframes-sprint<N>.zip` (git-ignored) into a scratch folder (its paths start with `docs/wireframes/`) and copy the boards into `docs/wireframes/`, except `Categories`, `CategoriesEmpty`, `CategoryEdit` and any `HomeAlt*` (superseded since U0). Find new and changed boards with `cmp` after stripping CR; don't read unchanged ones.
2. **Merge:** read each `docs/sprint<N>/*.md` once (skip the prompts file). Never read a target doc whole: `brief.py map <doc>` for the insertion point. Copy rule text verbatim with a script by line range, then check that every rule line is present; follow the conventions at the top of `PRODUCT_SPEC.md`. Targets: PRODUCT_SPEC, DATA_MODEL, SCREENS, DESIGN_TOKENS, DECISIONS (next D/A/Q from `brief.py next`), TEST_NOTES, WIREFRAME_SAMPLE_DATA, `docs/wireframes/README.md` (every board listed), CLAUDE.md, this skill.
3. **Reused ids:** run `brief.py` on the sprint's rule prefixes and look for "an older rule with the same id"; list each real collision with a proposal; never rename silently.
4. **Code checks:** answer the plan's checks with file and line, one recommendation each; delegate the broad ones to Explore agents and spot-check their key claims.
5. List ambiguities, propose the schema plan if any, commit `phase <L>0: <summary>` (docs only), report, stop.

## Review round (`/phase review`)

`brief.py review` prints the sprint's review checklist, the phase commits so far and the notes fixed this sprint. No new features.
1. Every new or changed screen built so far: screenshot (all eight palettes, 390 dp, seeder profiles, ads on and off where a with-ads board exists, no ad on the stopwatch overlay, every state) and compare with `wf.py <Board>`. Table: screen, element, wireframe value, app value, status.
2. Each note fixed this sprint: `brief.py N<n>` and its rules; prove it with a test or a described manual check. List anything only partly fixed.
3. Re-check behaviour of the areas touched with the checklist's point (3) (it is long: take only the areas built so far), plus the privacy text and that no ads SDK, billing code or unexpected permission exists (`aapt2 dump permissions`); add missing tests.
4. Checklist point (4): logic in widgets, per-page gesture code, hard-coded colours or sizes, default Material styling, `DateTime.now()` outside `Clock`, animations that run while hidden or block input, animations in the ad strip, any ad network ID or ads SDK, missing semantics labels on new controls (the play button, Add goal and Add held, the link icons, the interval rows, the switcher, the warning lines), touch targets under 44 dp, lists that ignore the bottom inset or the slot.

Report the findings first, then fix them, then run the full `check.sh` and commit `fix: Y<N> review round (...)`.
