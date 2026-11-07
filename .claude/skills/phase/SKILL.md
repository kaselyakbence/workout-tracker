---
name: phase
description: Run one phase of the current sprint plan (or a review round) for this workout tracker, the owner's way, reading only what the phase needs. Use when the owner types /phase X<N> or /phase review.
argument-hint: "X<N> [owner's answers, feedback, build number]  |  review"
disable-model-invocation: true
---

# /phase: one sprint phase, token-lean

Arguments: `$ARGUMENTS`
- First word `X<N>` (any phase id of the current plan, `docs/sprint7/SPRINT7_PLAN.md`: X0 to X7): do that phase. The rest is the owner's answers and feedback since the last report: answers to open questions, new test notes (into `docs/TEST_NOTES.md` from **#58** on; `brief.py next` prints the number), the next build number, or "none".
- First word `review`: the review round (below), no new features. The plan asks for one after X5 and X7.

CLAUDE.md is loaded and still applies. This skill replaces the owner's kickoff, continue and review prompts (`docs/sprint7/SPRINT7_PROMPTS.md` sections 1 to 3: don't read that file, everything it says is here or in `brief.py review`).

## Tools (run from the repo root)

| Need | Command |
|---|---|
| Phase brief: plan section, rule texts, test notes, DECISIONS rows | `python .claude/skills/phase/scripts/brief.py X<N>` |
| Any rule, note or decision | `python .claude/skills/phase/scripts/brief.py PR-5 REM-7 N53 D68 Q34` |
| Next free D / Q / A / test note number, where each DECISIONS section ends | `python .claude/skills/phase/scripts/brief.py next` |
| Headings with line ranges of a big doc | `python .claude/skills/phase/scripts/brief.py map PRODUCT_SPEC DESIGN_TOKENS` |
| Review brief: checklist, phase commits, notes fixed this sprint | `python .claude/skills/phase/scripts/brief.py review` |
| Wireframe markup for one state | `python .claude/skills/phase/scripts/wf.py <Board>` (`--grep <text>`, `--all`, `--list`) |
| Format, analyze, test | `bash .claude/skills/phase/scripts/check.sh [test paths]` (`--no-test`) |
| Emulator screenshot | `bash .claude/skills/phase/scripts/shot.sh "<route>" <name> [wait]`, then `--crop y0:y1 <name>` |

The current sprint's `SPEC_CHANGES.md` wins in the brief. Until X0 merges them, test notes 50 to 57 are read from `docs/sprint7/TEST_NOTES_ADDITIONS.md`. Two ids print "an older rule with the same id":
- **FIX-40**: the same parked item restated, not a collision.
- **TIMER-1**: a real collision. Sprint 7's TIMER-1 ("do not restart a running timer") is a new rule that reuses the id of PRODUCT_SPEC's TIMER-1. Handle it like sprint 5's LOG-1 to LOG-3: X0 lists it under ambiguities with a proposal (cite it as "TIMER-1 (sprint 7)" until the owner decides); never rename silently.

## Token rules

Spend tokens on building and on screenshots, not on reading.
- **Docs:** start from the brief. Never read a spec doc whole (DECISIONS is over 200 KB, PRODUCT_SPEC about 90 KB, SCREENS about 45 KB). Find the spot with `brief.py map <doc>` or Grep `-n`, then Read with `offset`/`limit`. Append to DECISIONS and TEST_NOTES with Edit at the line `brief.py next` gives, without reading them. Palette values: `docs/sprint7/palettes.json` (small), not the boards.
- **Code:** CLAUDE.md names where things live; go there directly. Grep with `files_with_matches` first, then `content` with `head_limit`. An Explore agent only for questions that span many folders (the X0 code checks on History and notifications may be); keep its conclusion, not its dumps. Don't re-read a file you just edited.
- **Wireframes:** `wf.py --list` maps titles to boards. Read each state once with `wf.py`, write the exact values down, then work from that list (`--grep` to re-check one element). The new boards 104 to 113 are named `Idea*` but 104 to 112 **are** app screens to build; 113 (`IdeaRemindersNotifications`) is a reference only. Boards 102 and 103 are copies of older screens and 107, 108 copies of `Main` and `Tools`: read only what changed (layout and copy), never their colours. The `HomeColor*` boards (89 to 94) differ from `Main` only in colours. Board 82 (`RemoveAdsSheet`) is sprint 8: don't build it.
- **Commands:** `check.sh test/<files you touched>` during the work; the full `check.sh` only at the start and the end. Pipe long build output through `tail -5` (`flutter build appbundle --release 2>&1 | tail -5`). Only one `flutter test` at a time.
- **Screenshots are not where you save** (step 4.3), but take them cheaply: `CAPTURE_DIR=<dir> flutter test test/fidelity/capture_test.dart --name '<screen> \(dark'` renders only the screens you touched; `shot.sh` for insets, gestures, notifications and their permission prompt, the ad slot, the launcher icon and haptics on a device. Read the half-size `<name>.small.png`; crop the full image only for 1 px details. Eight palettes multiply the images: one per palette per changed state where the phase touches colour, otherwise Cobalt dark plus one light palette; robustness checks in one palette each unless the check is about colour.
- **Report:** tables and short lines, no pasted logs or diffs.

## Sprint 7 rules (from the kickoff and continue prompts)

Scope (S7-D1, nothing cut): findings 50 to 57, Neon as the fourth theme, the icon colours, a compact theme picker, reopening a finished exercise, **personal records** (PR-1 to PR-14) and **streak reminders** (REM-1 to REM-12). Out of scope, into the parked list in DECISIONS: real ads, any ads SDK, consent, AdMob IDs, the INTERNET and advertising-ID permissions, the one-time purchase, the Remove ads sheet (board 82), Restore purchase, Play billing, weekly-schedule reminders, a reminder time setting, milestone badges, an Undo message after Finish, store graphics, translated presets.

- **Themes.** Eight palettes: Cobalt (default), Blush, Forest, **Neon**, each light and dark; values in `docs/sprint7/PALETTES.md` and `palettes.json`, which win over any hex in a board. Neon dark is the original lime look; in Neon light lime is a **fill only** and marks and lines use `primaryText`. Roles only in feature code (bg, surface, border, border2, divider, track, text, muted, tint, primary, onPrimary, primaryText). Marks and lines use `primary` when it has 3:1 on the background, `primaryText` otherwise (THEME-15). The contrast test covers all eight palettes and the mark rule. The Settings picker is the compact card (four tiles, ring and check, the Mode switch, about 245 dp; boards 100, 101).
- **Icons (X2).** Four launcher aliases, exactly one enabled, following the theme, never the Mode. Cobalt, Blush and Forest: the light-mode primary with a white glyph; Neon: the original lime icon with a dark glyph (board 95). No new permission.
- **Ads are still MOCK.** No ads SDK, consent platform, AdMob ID, network request for ads, purchase or billing code. **Ads on by default** (Remove ads starts off) and the first banner is requested when the first run ends (ADS-18). Tester builds always fill with one banner height per session. **No gap and no line above the ad** except on the twelve bottom-action screens of ADS-19 (a plain line, the panel with no bottom padding); the + sits 28 dp above the ad; bottom sheets keep 24 dp padding. Nothing animates in the ad strip. Screens know only the gateway and the "ads allowed" check, so `docs/GO_LIVE.md` (sprint 8) replaces the mock without touching a screen.
- **Rest timer (TIMER-1, sprint 7).** A new set leaves a running or paused timer alone; it starts only at zero or idle. Tests cover running, paused, zero and idle.
- **Reopen (X3).** A done exercise in a running routine shows a pencil that reopens it as a draft with its sets; to-do exercises keep Swap and Skip; no pencil after Finish workout. A record already announced in the run is not announced twice. If reopening needs a **schema change, stop and ask**.
- **Records (X4, X5).** Derived, never stored. The records function is pure in `domain/` and its tests come first: ties and the first session are no record, back-dated sessions, drafts, edits and deletions, Reps only exercises, comparison in kg. The estimated one-rep max counts sets of 12 reps or fewer and appears only in the details sheet. The new-record sheet and the details sheet have **no buttons**: rows are the links; they close by swipe, tap outside or back. The new-record sheet shows after the finish animation, at most once per finish, above the banner; reduced motion is a fade (ANIM-11).
- **Reminders (X6).** A pure scheduling function in `domain/` with unit tests across time zones, daylight saving changes and both week starts: 18:00, 3 days and 1 day before the last day of the week, only with no workout that week and a streak of 2 weeks or more; a workout cancels the rest of the week. Local notifications only, their **own channel**, **no exact-alarm permission**, off by default, the permission asked when the user turns the switch on; a refusal disables it with the explanation and the button to Android settings. Report what the app already does for notification permission before adding anything. Any new Android permission: ask first. Check the privacy policy's permission text (PRIV-7).
- **Motion.** `AppMotion` and `reducedMotion(context)` only; loops only while visible; no animation blocks input or going back. Animations are the first thing to cut: tell the owner early if the sprint runs long.
- **Release.** Version 0.7.0 from X1. The application id does not change. Every upload needs a higher build number than the last (REL-14); the owner gives the number, ask if a phase needs one and it isn't in the arguments. **Uploads after X1, X5 and X7** (the `/release` skill does the build and the Play text). Report the permission list (`aapt2 dump permissions`) on each upload phase; nothing new may appear (a reminders permission only if the owner agreed).
- **Swipes:** FIX-40 stays parked: no swipe threshold changes; the owner rechecks it in X7. Gestures only through the gesture layer.
- **Data:** no schema change is expected (`DATA_MODEL_V7.md`: settings keys, the records function, reopening, reminders; backup stays v3). If a schema change seems needed, ask first; never edit shipped schemas; keep the v1 to v3 schema and backup fixtures.
- Everything runs on D: (emulator, temp files, builds). Run `android/gradlew --stop` after builds. Before any emulator, adb, APK build or device test, read `docs/DEVICE_NOTES.md`. The emulator has no 3-button navigation and no audio.

## Phase procedure (`/phase X<N>`, N ≥ 1)

1. **Start state.** `git status`, then the full `check.sh`. Not clean and green: fix it first and say so. Someone else's uncommitted work: stop and ask.
2. **Brief.** `brief.py X<N>`. Look for answers to open questions in the DECISIONS rows it shows and in the owner's arguments.
3. **Domain first.** Logic in `domain/` and `core/` with unit tests written first (ads default, the timer start rule, the eight-palette contrast and mark rule, the icon alias choice, reopening and "announced once", the records function and the one-rep max, the reminder planner); "now" only from `Clock`. PROPOSED items are built as written and listed in the report.
4. **UI: the fidelity protocol** (when the phase builds or changes UI):
   1. Per screen and state: `wf.py <Board>` (new boards: `docs/SCREENS.md` after X0, else `docs/sprint7/SCREENS_SPRINT7.md`), then a short list of exact values (sizes, radii, spacing, font sizes, copy) and the colour **roles** from PALETTES.md.
   2. Shared components and tokens only; match the wireframe at 390 dp.
   3. **Screenshot every changed or new state**, one image each at least: dark, 390 dp, fixed Clock (Mon 12 Oct 2026, 17:00), the state's seeder profile (`docs/WIREFRAME_SAMPLE_DATA.md` and appendices, sprint 7 included). Default, empty, every sheet, dialog and modal, each state the wireframe's controls show, ads on and off where a with-ads board exists, and **each of the eight palettes** where the phase touches colour. A text-only change still needs a screenshot showing it. Tests and markup don't replace a screenshot.
   4. Compare each image with its `wf.py` values element by element (header, page bar, pill, cards, spacing, radii, colours against the palette roles, font family/weight/size, icons, chips, buttons, switches, dialogs, the gap and line above the ad, copy). List every difference.
   5. Fix and re-screenshot until nothing visible differs. Then robustness, also screenshotted (one per changed screen per check): 360 and 412 dp, font scale 1.3, 48 dp bottom inset, the 90 dp banner, and each palette.
   6. The report's fidelity section lists every state with its image file name. A state without an image is "not checked".
5. **Behaviour and safety.** No scope creep: requests go to the parked list in DECISIONS. Ambiguity: the smallest change that is easy to undo, logged in DECISIONS and reported. A change to documented behaviour, a spec rule or a wireframe's look: stop and ask.
6. **Finish.** Full `check.sh` clean. TEST_NOTES statuses (`fixed (date, phase X<N>): what changed`, never delete an item), DECISIONS (log rows at `brief.py next`), CLAUDE.md gotchas you learned (and its "Current work" paragraph if the sprint's state changed). Commit `phase X<N>: <summary>` with the attribution trailer.
7. **Report**, then stop; don't start the next phase:
   1. What you built
   2. Test results
   3. Visual fidelity per screen: wireframe compared, image per state (and palette), remaining differences and why
   4. Decisions and deviations (PROPOSED items included)
   5. Open questions and what you need from the owner (build number, a permission decision), and the exact checks for the owner's phone (3-button navigation; anything touching insets, edge swipes, the ad slot, the launcher icon, notifications and their permission, battery saver, files, haptics, sound, background work). The plan's "Device check (owner)" line for the phase is the minimum.
   6. The next phase

   Also list the TEST_NOTES items now fixed.

## Phase X0 (documents and code checks, no code diff)

`brief.py X0` gives the work list. Token-lean way:
1. **Wireframes first:** unzip `docs/sprint7/wireframes-sprint7.zip` (git-ignored) into a scratch folder (its paths start with `docs/wireframes/`) and copy the boards into `docs/wireframes/`, except the ones U0 left out (`Categories`, `CategoriesEmpty`, `CategoryEdit`, any `HomeAlt*`; see CLAUDE.md "Sprint 4 wireframes"; the zip has the first three). List new and changed boards with `diff -q`; don't read unchanged ones. Screen 113 is a reference and 82 is sprint 8, not app screens; the README says so, as `SCREENS_SPRINT7.md` does.
2. **Merge:** read each `docs/sprint7/*.md` once (about 65 KB, unavoidable; skip `SPRINT7_PROMPTS.md`, it is in this skill). Never read a target doc whole: `brief.py map <doc>` for the insertion point, Read only around it, insert with Edit. Follow the conventions at the top of `PRODUCT_SPEC.md` and the sprint 6 merge. Targets: PRODUCT_SPEC, DATA_MODEL, SCREENS, DESIGN_TOKENS (the six-palette set **replaced** by PALETTES.md's eight), DECISIONS (next D numbers from `brief.py next`), TEST_NOTES 50 to 57 in the existing item format (read item 49 only for the format; 40 stays parked), WIREFRAME_SAMPLE_DATA (sprint 7 appendix from `SAMPLE_DATA_SPRINT7.md`), `docs/wireframes/README.md` (screens 100 to 113 and the changed ones), CLAUDE.md ("Current work" paragraph for sprint 7, reading order, non-negotiables: eight palettes, ads on by default). Replace `docs/PRIVACY_POLICY.md` and `docs/PRIVACY_POLICY_LIVE.md` with the sprint 7 versions; keep `docs/GO_LIVE.md` (replace it with the sprint 7 copy only if it differs, and say so). `EXPORT_FORMAT.md` stays at v3. Keep the meaning identical; don't edit rules while merging.
3. **Reused ids:** run `brief.py` on the sprint's rule prefixes (FIX, ADS, TIMER, THEME, PRE, REL, ICON, LIGHT, RUN, PR, ANIM, REM, PRIV, LOOK) and look for "an older rule with the same id" that is a real collision. TIMER-1 is one (above); list each with a proposal; don't rename silently.
4. **Code checks:** answer the nine in the plan from CLAUDE.md's pointers and targeted reads, one recommendation each. Check 1: the `adsRemoved` key, its default, whether the default is ever written, and when `BannerSlotHost` first requests. Check 2: `BottomActionBar(bannerLine:)` users and `BannerPlacement`, against ADS-19's twelve screens. Check 4: how `finishEntry` and `RunRules` mark an entry finished, and what reopening does to History, the Calendar, the streak and routine completions. Check 5: the three `activity-alias` entries, the adaptive icon XML and its colours. Check 6: `AppTokens.of` and whether the contrast tests (`test/app/theme/app_tokens_test.dart`) loop over `ThemeId.values`. Check 7: `PresetCatalog` and `docs/sprint5/presets.json`. Check 9: `flutter_local_notifications` setup, `POST_NOTIFICATIONS` and `SCHEDULE_EXACT_ALARM` in the manifest, any boot receiver, and the privacy policy's permission paragraph.
5. List anything ambiguous or contradictory in the sprint 7 documents. If a check changes the scope, ask.
6. Commit `phase X0: <summary>` (docs only), then the report: changes per file, check findings (especially how a finished session turns back into a draft, the notification permission, and whether Plank is gone), ambiguities. Stop.

## Review round (`/phase review`)

`brief.py review` prints the sprint's review checklist, the phase commits so far and the notes fixed this sprint. No new features.
1. Every new or changed screen built so far: screenshot (all eight palettes, 390 dp, seeder profiles, ads on and off where a with-ads board exists, every state) and compare with `wf.py <Board>`. Table: screen, element, wireframe value, app value, status.
2. Each note fixed this sprint: `brief.py N<n>` and its rules; prove it with a test or a described manual check. List anything only partly fixed.
3. Re-check behaviour of the areas touched with the checklist's point (3) (it is long: take only the areas built so far); add missing tests.
4. Checklist point (4): logic in widgets, per-page gesture code, hard-coded colours or sizes, default Material styling, `DateTime.now()` outside `Clock`, animations that run while hidden or block input, animations in the ad strip, any ad network ID or ads SDK, missing semantics labels on new controls (theme tiles, the pencil, record rows and marks, the Records tile, the reminders switch), touch targets under 44 dp, lists that ignore the bottom inset or the slot.

Report the findings first, then fix them, then run the full `check.sh` and commit `fix: X<N> review round (...)`.
