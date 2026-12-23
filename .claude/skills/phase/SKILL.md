---
name: phase
description: Run one phase of the current sprint plan (or a review round) for this workout tracker, the owner's way, reading only what the phase needs. Use when the owner types /phase Z<N> or /phase review.
argument-hint: "Z<N> [owner's answers, feedback, build number]  |  review"
disable-model-invocation: true
---

# /phase: one sprint phase, token-lean

Arguments: `$ARGUMENTS`
- First word `Z<N>` (any phase id of the current plan, `docs/sprint9/SPRINT9_PLAN.md`: Z0 to Z8): do that phase. Z0 follows "Phase <L>0" below, the others "Phase procedure". The rest is the owner's answers and feedback since the last report: answers to open questions, the schema decision (S9-Q2), new test notes (into `docs/TEST_NOTES.md` from **#63** on; `brief.py next` prints the number), the next build number, or "none".
- First word `review`: the review round (below), no new features. The sprint 9 prompts ask for one after Z3 and Z8.

CLAUDE.md is loaded and still applies. This skill replaces the owner's kickoff, continue and review prompts (`docs/sprint9/SPRINT9_PROMPTS.md` sections 1 to 4: don't read that file, everything it says is here or in `brief.py review`).

## Tools (run from the repo root)

| Need | Command |
|---|---|
| Phase brief: plan section, rule texts, test notes, DECISIONS rows | `python .claude/skills/phase/scripts/brief.py Z<N>` |
| Any rule, note or decision | `python .claude/skills/phase/scripts/brief.py RATE-5 ROUT-19 N61 D150 Q88` |
| Next free D / Q / A / test note number, where each DECISIONS section ends | `python .claude/skills/phase/scripts/brief.py next` |
| Headings with line ranges of a big doc | `python .claude/skills/phase/scripts/brief.py map PRODUCT_SPEC DESIGN_TOKENS` |
| Review brief: checklist, phase commits, notes fixed this sprint | `python .claude/skills/phase/scripts/brief.py review` |
| Wireframe markup for one state | `python .claude/skills/phase/scripts/wf.py <Board>` (`--grep <text>`, `--all`, `--list`) |
| Format, analyze, test | `bash .claude/skills/phase/scripts/check.sh [test paths]` (`--no-test`) |
| Emulator screenshot | `bash .claude/skills/phase/scripts/shot.sh "<route>" <name> [wait]`, then `--crop y0:y1 <name>` |

The current sprint's `SPEC_CHANGES.md` wins in the brief. Rule ids in sprint 9:
- **FIX-40** prints "an older rule with the same id": the same parked item restated, not a collision. Sprint 9 reuses no other id.
- **TIME-15 to TIME-20** continue sprint 8's TIME family (timed exercises, section 37). The older double ids stay as they are: write "HOME-1 (sprint 8)", "TIME-1 (sprint 8)" (Q88; its proposed new numbers HOME-14 to HOME-18 are now sprint 9's own rules, so Z0 notes that in Q88 and proposes others), "TIMER-1 (sprint 7)" (Q68) and "LOG-1 (sprint 5)" (Q47); never rename silently.

## Token rules

Spend tokens on building and on screenshots, not on reading.
- **Docs:** start from the brief. Never read a spec doc whole (DECISIONS is about 450 KB, PRODUCT_SPEC 170 KB, SCREENS 80 KB). Find the spot with `brief.py map <doc>` or Grep `-n`, then Read with `offset`/`limit`. Append to DECISIONS and TEST_NOTES with Edit at the line `brief.py next` gives, without reading them. Palette values: `docs/sprint7/palettes.json` (small), not the boards.
- **Code:** CLAUDE.md names where things live; go there directly. Grep with `files_with_matches` first, then `content` with `head_limit`. An Explore agent only for questions that span many folders (the Z0 code checks are); keep its conclusion, not its dumps. Don't re-read a file you just edited.
- **Wireframes:** `wf.py --list` maps titles to boards. Read each state once with `wf.py`, write the exact values down, then work from that list (`--grep` to re-check one element). Sprint 9's boards by phase:

  | Phase | Boards |
  |---|---|
  | Z1 | 170 `PostRoutineRate`, 171 `PostRoutineRated` |
  | Z2 | 172 `FinishedRoutine`, 173 `FinishedRoutineUnrated`, 174 `FinishedRoutineEdit` |
  | Z3 | 175 `CalendarRated`, 176 `HomeRated`, 177 `CalendarRoutineOther`, 178 `CalendarTwoRoutines`, 179 `CalendarOtherOnly`, 180 `HomeMixedScrolled` |
  | Z4 | 184 `ExercisesRunning`, 185 `CardioRunning`, 186 `RoutinesRunning`, 194 `RunOrderFirst`, 195 `RunOrderLater` |
  | Z5 | 181 `FullLeadIn3`, 182 `FullLeadIn1`, 183 `TimedLeadInMinimized`, 193 `StatisticsSwitch` |
  | Z6 | 187 `WeightLogThree`, 188 `WeightLogFour`, 189 `WeightCustomDialog`, 192 `WeightLogFirst` |
  | Z7 | 190 `WeightGraph3M`, 191 `WeightGraph1Y` |

  They are drawn in Cobalt dark: read roles, not hex. Known differences (`docs/sprint9/SCREENS_SPRINT9.md`, sections 2 to 4: the older screens each phase changes, what has no board, and where a board is not the app; section 2 also places the body weight warning, board 118, for Z6): 180 is taller than a phone on purpose; 172 to 174 cut the exercise list, the page scrolls; 183 shows a resting timer that is idle during a hold; 189 draws a simple keyboard. Boards 9, 20, 29 and 39 draw chart dots in the old position: FIX-60 wins. Older boards: 117 and 153 show a Distance card that INT-6 removes, 62 to 64 and 73 a Bodyweight pack of 7 (the app has 9), 120 to 127 are colour samples, 138 and 113 references. Board 82 (`RemoveAdsSheet`) is a later sprint: don't build it.
- **Commands:** `check.sh test/<files you touched>` during the work; the full `check.sh` only at the start and the end. Pipe long build output through `tail -5` (`flutter build appbundle --release 2>&1 | tail -5`). Only one `flutter test` at a time.
- **Screenshots are not where you save** (step 4.3), but take them cheaply: `CAPTURE_DIR=<dir> flutter test test/fidelity/capture_test.dart --name '<screen> \(dark'` renders only the screens you touched; `shot.sh` for insets, gestures, notifications and their permission prompt, the ad slot, the launcher icon and haptics on a device. Read the half-size `<name>.small.png`; crop the full image only for 1 px details. Eight palettes multiply the images: one per palette per changed state where the phase touches colour, otherwise Cobalt dark plus one light palette; robustness checks in one palette each unless the check is about colour.
- **Report:** tables and short lines, no pasted logs or diffs.

## Sprint 9 rules (from the kickoff and continue prompts)

Scope (S9-D1, nothing cut): **rate a finished routine** and the Finished Routine page (RATE-1 to RATE-13), **several workouts on one day** (CAL-6 to CAL-10, HOME-14 to HOME-18), **the order in a running routine** (FIX-61, ROUT-18 to ROUT-22), **running items on top** (LIVE-1 to LIVE-6), the **stopwatch lead-in** (TIME-15 to TIME-20), **Weight** as cards with a new graph (FIX-62, BODY-8 to BODY-23) and two **Statistics** fixes (FIX-59, FIX-60). Out of scope, into the parked list in DECISIONS: real ads, any ads SDK, consent, AdMob IDs, the INTERNET and advertising-ID permissions, the one-time purchase, Play billing and any billing code, an effort question, a "Do later" button, dragging in a running routine, a lead-in setting, rating statistics. **Don't change the streak reminders.**

- **Schema.** Two nullable columns on `routine_completions` (`rating`, `note`) and backup v8: `docs/sprint9/DATA_MODEL_V9.md` (small, read it whole in Z0 and Z1). **Never migrate before the owner agrees to the Z0 plan (S9-Q2).** Never edit a shipped step or fixture; freeze `test/fixtures/schema_v7.sql` before the v8 step; add `backup_v8.json` and keep every older fixture; the backup stays additive. An import must not silently clear a rating on the phone. Remind the owner to export a backup before the first build that migrates.
- **Ratings (Z1, Z2).** Per finished run, not per routine; 1 to 5 or none, never 0; always skippable, asked once. The page opens after Finish workout only, never over the celebration or the new-record sheet, and not in the cases RATE-1 lists. The note never shows on Home or in the Calendar.
- **One grouping rule (Z3).** Home, the Calendar and the Finished Routine page use one shared pure function in `domain/` for which run a session belongs to (HOME-18). Don't build a second one. The sprint 8 late-save fix (N58) must keep working, and a workout without a routine looks exactly as before.
- **Running routine (Z4).** Only the display order changes, for today; stored positions and the saved routine do not (ROUT-21). Finish always opens the same exercise as NEXT UP.
- **Lead-in (Z5).** The hold's start timestamp is the end of the countdown and everything else derives from it (TIME-20), through the Clock, never a counter. No setting. The longer beep is a new self-made bundled sound: update the audio licence note.
- **Weight (Z6, Z7).** Never store a value the user did not enter: a card at "–" is not saved. The graph uses taps only (no drag, so the tab swipe keeps working) and is drawn by the app: no chart library. Test it with `docs/sprint9/weight_sample.csv`.
- **Themes.** Eight palettes (`docs/sprint7/PALETTES.md` and `palettes.json`), roles only, plus sprint 8's `warning` and `warningTint`. Stars, the running border and text, the graph line and its dots are marks (`t.mark`: `primary` where it has 3:1, else `primaryText`; THEME-15, LIGHT-6): check them in Neon light. The contrast test covers all eight palettes.
- **Ads are still MOCK.** No ads SDK, consent platform, AdMob ID, network request for ads, new Android permission, purchase or billing code; the stopwatch has no banner; nothing animates in the ad strip.
- **Motion.** `AppMotion` and `reducedMotion(context)` only, also for the lead-in ring.
- **Release.** Version 0.9.0 (REL-18), set in Z1. The application id does not change; every upload needs a higher build number than the last one (the owner gives it; the last upload is the highest `play/<N>` tag). **Uploads after Z3, Z5 and Z8** through the `/release` skill, which the owner starts. Don't build a release APK or bundle, or run `aapt2`, inside a phase: that happens in `/release` and in Z8. Say so in the report.
- **Owner's answers so far.** S9-Q1: 0.8.0 (4) is uploaded (2026-12-23, tag `play/4`). S9-Q3: newest routine first on Home (HOME-15), taken from the owner's "yes" of 2026-12-23. S9-Q2 waits for the Z0 schema plan. The `S9-` ids are in `docs/sprint9/DECISIONS_SPRINT9.md`; Z0 gives them normal D, A and Q numbers in DECISIONS (record these answers there too).
- **Swipes:** the gesture layer owns them. FIX-40 stays parked; no threshold changes; the owner rechecks it in Z8.
- **Packages:** check pub.dev for the current version and API before using one.
- Everything runs on D: (emulator, temp files, builds). Run `android/gradlew --stop` after builds. Before any emulator, adb, APK build or device test, read `docs/DEVICE_NOTES.md`. The emulator has no 3-button navigation and no audio: the lead-in sounds need the owner's phone.

## Phase procedure (`/phase Z<N>`, N ≥ 1)

1. **Start state.** `git status`, then the full `check.sh`. Not clean and green: fix it first and say so. Someone else's uncommitted work: stop and ask.
2. **Brief.** `brief.py Z<N>`. Look for answers to open questions in the DECISIONS rows it shows and in the owner's arguments.
3. **Domain first.** Logic in `domain/` and `core/` with unit tests written first (where the rating page appears and the rating's range, which run a session belongs to, the order of cards and blocks, the running routine's order and next exercise, the running items and their text, the hold before its start, which weight cards open and "Last", the graph's range, averages, scale and change); "now" only from `Clock`. PROPOSED items are built as written and listed in the report.
4. **UI: the fidelity protocol** (when the phase builds or changes UI):
   1. Per screen and state: `wf.py <Board>` (the table above), then a short list of exact values (sizes, radii, spacing, font sizes, copy) and the colour **roles** from PALETTES.md.
   2. Shared components and tokens only; match the wireframe at 390 dp.
   3. **Screenshot every changed or new state**, one image each at least: dark, 390 dp, fixed Clock (Mon 12 Oct 2026, 17:00), the state's seeder profile (`docs/WIREFRAME_SAMPLE_DATA.md` and appendices, sprint 9 included; the sprint 9 profiles name their own Clock: 12 Oct 2026 at 17:50 or 20:15, 23 Dec 2026 at 18:30 or 20:20, through `profileNow`). Default, empty, every sheet, dialog and modal, each state the wireframe's controls show, ads on and off (LOOK-8; never on the stopwatch), and **each of the eight palettes** where the phase touches colour. A text-only change still needs a screenshot showing it. Tests and markup don't replace a screenshot.
   4. Compare each image with its `wf.py` values element by element (header, page bar, pill, cards, spacing, radii, colours against the palette roles, font family/weight/size, icons, chips, buttons, switches, dialogs, the gap and line above the ad, copy). List every difference.
   5. Fix and re-screenshot until nothing visible differs. Then robustness, also screenshotted (one per changed screen per check): 360 and 412 dp, font scale 1.3, 48 dp bottom inset, the 90 dp banner, and each palette.
   6. The report's fidelity section lists every state with its image file name. A state without an image is "not checked".
5. **Behaviour and safety.** No scope creep: requests go to the parked list in DECISIONS. Ambiguity: the smallest change that is easy to undo, logged in DECISIONS and reported. A change to documented behaviour, a spec rule or a wireframe's look: stop and ask.
6. **Finish.** Full `check.sh` clean. TEST_NOTES statuses (`fixed (date, phase Z<N>): what changed`, never delete an item), DECISIONS (log rows at `brief.py next`), CLAUDE.md gotchas you learned (and its "Current work" paragraph if the sprint's state changed). Commit `phase Z<N>: <summary>` with the attribution trailer.
7. **Report**, then stop; don't start the next phase:
   1. What you built
   2. Test results
   3. Visual fidelity per screen: wireframe compared, image per state (and palette), remaining differences and why
   4. Decisions and deviations (PROPOSED items included)
   5. Open questions and what you need from the owner (build number, a permission decision), and the exact checks for the owner's phone (3-button navigation; anything touching insets, edge swipes, the ad slot, the launcher icon, notifications and their permission, battery saver, files, haptics, sound, keeping the screen awake, background work). The plan's "Device check (owner)" line for the phase is the minimum.
   6. The next phase

   Also list the TEST_NOTES items now fixed.

## Phase <L>0 of a new sprint (documents and code checks, no code diff)

For sprint 9 this is Z0. The owner's kickoff prompt authorises the merge into the docs named in step 2 and in the plan's Z0 section, with the meaning unchanged: don't edit rules while merging. `brief.py Z0` prints the plan section with its twelve code checks.
1. **Wireframes first.** Sprint 9: already copied (commit `b31375a`); only delete the untracked `Categories`, `CategoriesEmpty` and `CategoryEdit` boards from `docs/wireframes/` (superseded since U0; they stay in the zip). For a later sprint: unzip `docs/sprint<N>/wireframes-sprint<N>.zip` (git-ignored) into a scratch folder and copy the boards into `docs/wireframes/`, except those three and any `HomeAlt*`. Find new and changed boards with `cmp` after stripping CR; don't read unchanged ones.
2. **Merge:** read each `docs/sprint<N>/*.md` once (skip the prompts file). Never read a target doc whole: `brief.py map <doc>` for the insertion point. Copy rule text verbatim with a script by line range, then check that every rule line is present; follow the conventions at the top of `PRODUCT_SPEC.md`. Targets: PRODUCT_SPEC, DATA_MODEL, SCREENS, DESIGN_TOKENS, DECISIONS (next D/A/Q from `brief.py next`), TEST_NOTES, WIREFRAME_SAMPLE_DATA, `docs/wireframes/README.md` (every board listed), CLAUDE.md ("Current work", the reading order, the Precedence line), this skill. Sprint 9 only: `EXPORT_FORMAT.md` waits until the owner agrees to the schema plan; don't edit the sprint 6, 7 and 8 documents; where a sprint 9 rule replaces an older one (S9-D22: D44, CAL-4 and CAL-4', the Body fat prefill in BODY-2, the graph in BODY-5, the dot position), mark the old rule with a pointer to the new one. In PRODUCT_SPEC's introduction write the sprint's paragraph like the others ("the rules of `docs/sprint9/SPEC_CHANGES.md` are merged into this file (phase Z0)"): `brief.py` looks for that sentence.
3. **Reused ids:** run `brief.py` on the sprint's rule prefixes and look for "an older rule with the same id"; list each real collision with a proposal; never rename silently.
4. **Code checks:** answer the plan's checks with file and line, one recommendation each; delegate the broad ones to Explore agents and spot-check their key claims. A check that changes the scope: ask first.
5. List ambiguities and contradictions, propose the schema plan if any, commit `phase <L>0: <summary>` (docs only), report, stop.

## Review round (`/phase review`)

`brief.py review` prints the sprint's review checklist, the phase commits so far and the notes fixed this sprint. No new features.
1. Every new or changed screen built so far: screenshot (all eight palettes, 390 dp, seeder profiles, ads on and off, no ad on the stopwatch, every state) and compare with `wf.py <Board>`. Table: screen, element, wireframe value, app value, status.
2. Each note fixed this sprint: `brief.py N<n>` and its rules; prove it with a test or a described manual check. List anything only partly fixed.
3. Re-check behaviour of the areas touched with the checklist's point (3) (it is long: take only the areas built so far), plus the privacy text and that no ads SDK, billing code or new permission exists (the manifests and `pubspec.yaml`; `aapt2 dump permissions` only in the round after Z8), and that the streak reminders are unchanged; add missing tests.
4. Checklist point (4): logic in widgets, a second grouping rule, per-page gesture code, hard-coded colours or sizes, default Material styling, `DateTime.now()` outside `Clock`, animations that run while hidden or block input, animations in the ad strip, any ad network ID or ads SDK, missing semantics labels on new controls (the stars, the routine lines and cards, the lead-in, the card ×, "Last", the graph ranges), touch targets under 44 dp, lists that ignore the bottom inset or the slot.

Report the findings first, then fix them, then run the full `check.sh` and commit `fix: Z<N> review round (...)`.
