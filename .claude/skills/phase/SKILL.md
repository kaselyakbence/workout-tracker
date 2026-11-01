---
name: phase
description: Run one phase of the current sprint plan (or a review round) for this workout tracker, the owner's way, reading only what the phase needs. Use when the owner types /phase W<N> or /phase review.
argument-hint: "W<N> [owner's answers, feedback, build number, icon file]  |  review"
disable-model-invocation: true
---

# /phase: one sprint phase, token-lean

Arguments: `$ARGUMENTS`
- First word `W<N>` (any phase id of the current plan, `docs/sprint6/SPRINT6_PLAN.md`): do that phase. The rest is the owner's answers and feedback since the last report: answers to open questions, new test notes (into `docs/TEST_NOTES.md` from **#50** on; `brief.py next` prints the number), the next build number, the icon file, or "none".
- First word `review`: the review round (below), no new features. The plan asks for one after W4 and W8.

CLAUDE.md is loaded and still applies. This skill replaces the owner's continue and review prompts (`docs/sprint6/SPRINT6_PROMPTS.md` sections 2 and 3: don't read that file, everything it says is here or in `brief.py review`).

## Tools (run from the repo root)

| Need | Command |
|---|---|
| Phase brief: plan section, rule texts, test notes, DECISIONS rows | `python .claude/skills/phase/scripts/brief.py W<N>` |
| Any rule, note or decision | `python .claude/skills/phase/scripts/brief.py THEME-5 ICON-6 N49 D68 Q34` |
| Next free D / Q / A / test note number, where each DECISIONS section ends | `python .claude/skills/phase/scripts/brief.py next` |
| Headings with line ranges of a big doc | `python .claude/skills/phase/scripts/brief.py map PRODUCT_SPEC DESIGN_TOKENS` |
| Review brief: checklist, phase commits, notes fixed this sprint | `python .claude/skills/phase/scripts/brief.py review` |
| Wireframe markup for one state | `python .claude/skills/phase/scripts/wf.py <Board>` (`--grep <text>`, `--all`, `--list`) |
| Format, analyze, test | `bash .claude/skills/phase/scripts/check.sh [test paths]` (`--no-test`) |
| Emulator screenshot | `bash .claude/skills/phase/scripts/shot.sh "<route>" <name> [wait]`, then `--crop y0:y1 <name>` |

The current sprint's `SPEC_CHANGES.md` wins in the brief. Until W0 merges them, test notes 41 to 49 are read from `docs/sprint6/TEST_NOTES_ADDITIONS.md`. FIX-40 prints "an older rule with the same id": it is the same parked item restated, not a collision.

## Token rules

Spend tokens on building and on screenshots, not on reading.
- **Docs:** start from the brief. Never read a spec doc whole (DECISIONS is over 200 KB, PRODUCT_SPEC about 80 KB, SCREENS about 40 KB). Find the spot with `brief.py map <doc>` or Grep `-n`, then Read with `offset`/`limit`. Append to DECISIONS and TEST_NOTES with Edit at the line `brief.py next` gives, without reading them. Palette values: `docs/sprint6/palettes.json` (small), not the boards.
- **Code:** CLAUDE.md names where things live; go there directly. Grep with `files_with_matches` first, then `content` with `head_limit`. An Explore agent only for questions that span many folders (the W2 colour sweep is one); keep its conclusion, not its dumps. Don't re-read a file you just edited.
- **Wireframes:** `wf.py --list` maps titles to boards. Read each state once with `wf.py`, write the exact values down, then work from that list (`--grep` to re-check one element). The `HomeColor*` boards (89 to 94) differ from `Main` only in colours: don't read them for layout.
- **Commands:** `check.sh test/<files you touched>` during the work; the full `check.sh` only at the start and the end. Pipe long build output through `tail -5` (`flutter build appbundle --release 2>&1 | tail -5`). Only one `flutter test` at a time.
- **Screenshots are not where you save** (step 4.3), but take them cheaply: `CAPTURE_DIR=<dir> flutter test test/fidelity/capture_test.dart --name '<screen> \(dark'` renders only the screens you touched; `shot.sh` for insets, gestures, notifications, the ad slot, the launcher icon and haptics on a device. Read the half-size `<name>.small.png`; crop the full image only for 1 px details. Six palettes multiply the images: one per palette per changed state, robustness checks in one palette each unless the check is about colour.
- **Report:** tables and short lines, no pasted logs or diffs.

## Sprint 6 rules (from the kickoff and continue prompts)

- **Themes.** Six palettes (Cobalt, Blush, Forest × light, dark; values in `docs/sprint6/PALETTES.md` and `palettes.json`, which win over any hex in a board). No hard-coded colour in feature code: roles only (bg, surface, border, border2, divider, track, text, muted, tint, primary, onPrimary, primaryText); `primaryText` for small text in the primary colour. A test checks every contrast pair (THEME-5) for all six and fails below target. W2 refactors to roles with **no visual change**, proven by screenshot tests, before W3 adds palettes. Mode is Light, Dark, System (default); the lime look goes away in W3. No free colour picker.
- **Motion.** One constants file for durations and curves, one reduced-motion check, GPU-friendly properties, loops only while visible, nothing animating in the ad strip, no animation blocks input or going back. Animations are the first thing to cut: tell the owner early if the sprint runs long.
- **Ads are still MOCK.** No ads SDK, consent platform, AdMob ID, network request for ads or new Android permission; no purchase or billing code (no Remove ads sheet, Restore purchase or paid state). One mock banner height per session (56 dp in tester builds). Keep the 24 dp gap, the keyboard rule and the menu rule. Screens know only the gateway and the "ads allowed" check, so `docs/GO_LIVE.md` (sprint 7) replaces the mock without touching a screen.
- **Icon (W5).** Launcher aliases only, exactly one enabled; it follows the theme, never the mode, never switches during a live preview, and state is saved before a switch. Without the owner's icon file use the placeholder glyph and say so. No new permission.
- **Release.** The application id does not change. Every upload needs a higher build number than the last (REL-11); the owner gives the number, ask if a phase needs one and it isn't in the arguments. Uploads after W1, W4 and W8. Report the permission list (`aapt2 dump permissions`) on each upload phase; nothing new may appear.
- **Swipes:** FIX-40 stays parked: don't change swipe thresholds. Gestures only through the gesture layer.
- **Data:** no schema change is expected (`DATA_MODEL_V6.md`: new settings keys and the Mode migration of a stored value; backup stays v3). If a schema change seems needed, ask first; never edit shipped schemas; keep the v1 to v3 schema and backup fixtures.
- Everything runs on D: (emulator, temp files, builds). Run `android/gradlew --stop` after builds. Before any emulator, adb, APK build or device test, read `docs/DEVICE_NOTES.md`. The emulator has no 3-button navigation and no audio.

## Phase procedure (`/phase W<N>`, N ≥ 1)

1. **Start state.** `git status`, then the full `check.sh`. Not clean and green: fix it first and say so. Someone else's uncommitted work: stop and ask.
2. **Brief.** `brief.py W<N>`. Look for answers to open questions in the DECISIONS rows it shows and in the owner's arguments.
3. **Domain first.** Logic in `domain/` and `core/` with unit tests written first (palette contrast, Mode migration and System resolution, first-run step defaults, the icon alias choice, the banner height per session, motion durations and reduced motion); "now" only from `Clock`. PROPOSED items are built as written and listed in the report.
4. **UI: the fidelity protocol** (when the phase builds or changes UI):
   1. Per screen and state: `wf.py <Board>`, then a short list of exact values (sizes, radii, spacing, font sizes, copy) and the colour **roles** from PALETTES.md.
   2. Shared components and tokens only; match the wireframe at 390 dp.
   3. **Screenshot every changed or new state**, one image each at least: dark, 390 dp, fixed Clock (Mon 12 Oct 2026, 17:00), the state's seeder profile (`docs/WIREFRAME_SAMPLE_DATA.md` and appendices, sprint 6 included). Default, empty, every sheet, dialog and modal, each state the wireframe's controls show, ads on and off where a with-ads board exists, and from W3 on **each of the six palettes**. A text-only change still needs a screenshot showing it. Tests and markup don't replace a screenshot.
   4. Compare each image with its `wf.py` values element by element (header, page bar, pill, cards, spacing, radii, colours against the palette roles, font family/weight/size, icons, chips, buttons, switches, dialogs, the line above the ad, copy). List every difference.
   5. Fix and re-screenshot until nothing visible differs. Then robustness, also screenshotted (one per changed screen per check): 360 and 412 dp, font scale 1.3, 48 dp bottom inset, the 50 and 90 dp banner, light mode (before W3) or each palette (from W3).
   6. The report's fidelity section lists every state with its image file name. A state without an image is "not checked".
5. **Behaviour and safety.** No scope creep: requests go to the parked list in DECISIONS. Ambiguity: the smallest change that is easy to undo, logged in DECISIONS and reported. A change to documented behaviour, a spec rule or a wireframe's look: stop and ask.
6. **Finish.** Full `check.sh` clean. TEST_NOTES statuses (`fixed (date, phase W<N>): what changed`, never delete an item), DECISIONS (log rows at `brief.py next`), CLAUDE.md gotchas you learned. Commit `phase W<N>: <summary>` with the attribution trailer.
7. **Report**, then stop; don't start the next phase:
   1. What you built
   2. Test results
   3. Visual fidelity per screen: wireframe compared, image per state (and palette), remaining differences and why
   4. Decisions and deviations (PROPOSED items included)
   5. Open questions and what you need from the owner (build number, icon file, privacy policy repository name), and the exact checks for the owner's phone (3-button navigation; anything touching insets, edge swipes, the ad slot, the launcher icon, permissions, files, haptics, notifications, sound, background work). The plan's "Device check (owner)" line for the phase is the minimum.
   6. The next phase

   Also list the TEST_NOTES items now fixed.

## Phase W0 (documents and code checks, no code diff)

`brief.py W0` gives the work list. Token-lean way:
1. **Wireframes first:** unzip `docs/sprint6/wireframes-sprint6.zip` into a scratch folder (its paths start with `docs/wireframes/`) and copy the boards into `docs/wireframes/`, except the ones U0 left out (`Categories`, `CategoriesEmpty`, `CategoryEdit`, any `HomeAlt*`; see CLAUDE.md "Sprint 4 wireframes"). List new and changed boards with `diff -q`; don't read unchanged ones. Screens 96 to 99 are references and storyboards, not app screens; the README says so, as `SCREENS_SPRINT6.md` does.
2. **Merge:** read each `docs/sprint6/*.md` once (about 60 KB, unavoidable; skip `SPRINT6_PROMPTS.md`, it is in this skill). Never read a target doc whole: `brief.py map <doc>` for the insertion point, Read only around it, insert with Edit. Follow the conventions at the top of `PRODUCT_SPEC.md` and the sprint 5 merge. Targets: PRODUCT_SPEC, DATA_MODEL, SCREENS, DESIGN_TOKENS (the lime token set **replaced** by PALETTES.md), DECISIONS (next D numbers from `brief.py next`), TEST_NOTES 41 to 49 in the existing item format (read item 40 only; it stays parked), WIREFRAME_SAMPLE_DATA (sprint 6 appendix), `docs/wireframes/README.md` (screens 87 to 99 and the changed ones), CLAUDE.md. Replace `docs/PRIVACY_POLICY.md` and `docs/PRIVACY_POLICY_LIVE.md` with the sprint 6 versions and `docs/GO_LIVE.md` likewise. `EXPORT_FORMAT.md` stays at v3. Keep the meaning identical; don't edit rules while merging.
3. **Reused ids:** run `brief.py` on the sprint's rule prefixes and look for "an older rule with the same id" that is a real collision (a new rule, not a restatement). List each under ambiguities with a proposal; don't rename silently.
4. **Code checks:** answer the eight in the plan from CLAUDE.md's pointers and targeted reads, one recommendation each. Check 3 must explain the growing banner (about 85 dp on Home, about 47 dp on Cardio) with its cause in the code, even without a reproduction. Check 1 needs a count of hard-coded colours in feature code (Grep `Color\(0x|Colors\.` under `lib/features` and `lib/shared`, `count` mode). Check 5: the manifest, `android/app/src/main/res/mipmap-*` and any adaptive icon XML.
5. List anything ambiguous or contradictory in the sprint 6 documents. If a check changes the scope, ask.
6. Commit `phase W0: <summary>` (docs only), then the report: changes per file, check findings (the growing banner explained), ambiguities. Stop.

## Review round (`/phase review`)

`brief.py review` prints the sprint's review checklist, the phase commits so far and the notes fixed this sprint. No new features.
1. Every new or changed screen built so far: screenshot (all six palettes once they exist, 390 dp, seeder profiles, ads on and off where a with-ads board exists, every state) and compare with `wf.py <Board>`. Table: screen, element, wireframe value, app value, status.
2. Each note fixed this sprint: `brief.py N<n>` and its rules; prove it with a test or a described manual check. List anything only partly fixed.
3. Re-check behaviour of the areas touched with the checklist's point (3) (it is long: take only the areas built so far); add missing tests.
4. Checklist point (4): logic in widgets, per-page gesture code, hard-coded colours or sizes, default Material styling, `DateTime.now()` outside `Clock`, animations that run while hidden or block input, animations in the ad strip, any ad network ID or ads SDK, missing semantics labels on new controls (theme cards, the mode switch, the Remove ads row, the About rows), touch targets under 44 dp, lists that ignore the bottom inset or the slot.

Report the findings first, then fix them, then run the full `check.sh` and commit `fix: W<N> review round (...)`.
