# Prompts for the sprint 7 agent session

Copy the prompt in section 1 into the session (in the project repo, with `CLAUDE.md`, `docs/`, `docs/sprint7/`, `docs/TEST_NOTES.md` and `docs/wireframes/` in place; unzip `wireframes-sprint7.zip` into the repo first so that `docs/wireframes/` has the sprint 7 boards). Use section 2 after each phase, section 3 for review rounds.

Sprint 7 goal: fix what the closed test and the owner's use found (ads on by default, no stripe above the ad, the rest timer, reopening a finished exercise, the icon colours, a compact theme picker), add Neon as the fourth theme, and add two features: personal records and streak reminders. The ads stay MOCK. Out of scope: real ads, consent, ad IDs, the one-time purchase, Play billing (all sprint 8, see docs/sprint7/GO_LIVE.md), weekly-schedule reminders, milestone badges, and the owner's Play Console tasks.

## 1. Kickoff prompt

```
You are continuing the build of "Workout Tracker", a local-first Android workout tracker in Flutter. Sprints 1 to 6 are built (version 0.6.0). A closed test is running on Google Play. You are now doing SPRINT 7. Implement it phase by phase so that new and changed screens LOOK like the approved wireframes and behave exactly as documented.

SPRINT 7 SCOPE (owner decision S7-D1; nothing is cut)
- The findings 50 to 57 (see docs/sprint7/TEST_NOTES_ADDITIONS.md): ads on by default, no stripe above the ad except on screens with a bottom action, a new set must not restart a running rest timer, a way back to a finished exercise in a running routine (a pencil that reopens it as a draft), the launcher icons in the light-mode colours, a compact theme picker in Settings, Neon as a fourth theme, and a check that Plank is gone from the Bodyweight pack. Mark each `fixed` when done; never delete items. Item 40 (swipes feel clumsy sometimes) stays parked and the owner rechecks it.
- THEMES: Cobalt (default), Blush, Forest and Neon, each light and dark: eight palettes, values in docs/sprint7/PALETTES.md and palettes.json. Neon is the original lime look. In Neon light, lime is a fill only: marks and lines use primaryText.
- ICONS: four launcher icons, one per theme. Cobalt, Blush and Forest use the light-mode primaries with a white glyph. Neon keeps the original lime icon with a dark glyph.
- PERSONAL RECORDS (PR-1 to PR-14): derived from history, a new-record sheet after Finish, a compact Records strip and RECORD marks on the exercise History tab, RECORD marks on Home, a Records screen under Tools, and a details sheet that also shows the estimated one-rep max.
- STREAK REMINDERS (REM-1 to REM-12): local notifications at 18:00, 3 days and 1 day before the last day of the week, only with no workout that week and a streak of 2 weeks or more. A Settings card with one switch, off by default, with a permission question.
- OUT OF SCOPE: real ads, any ads SDK, the consent platform, AdMob IDs, the INTERNET and advertising ID permissions, the one-time purchase, the Remove ads purchase sheet, Restore purchase, Play billing and any billing code, weekly-schedule reminders, a reminder time setting, milestone badges, the Undo message after Finish, store graphics, translated presets. Log requests in the parked list in docs/DECISIONS.md.

READ, IN THIS ORDER
1. docs/TEST_NOTES.md (the owner's findings; items 50 to 57 are added by docs/sprint7/TEST_NOTES_ADDITIONS.md)
2. docs/sprint7/SPRINT7_PLAN.md (phases X0 to X7, acceptance, coverage of every test note and rule)
3. docs/sprint7/SPEC_CHANGES.md (behaviour contract; wins over earlier specs where they conflict)
4. docs/sprint7/PALETTES.md and palettes.json (the eight palettes and the computed contrast check)
5. docs/sprint7/DATA_MODEL_V7.md (settings, the records function, reopening, reminders; the backup stays v3)
6. docs/sprint7/SCREENS_SPRINT7.md and docs/wireframes/README.md plus the *.dc.html files for every screen you touch (visual source of truth; exact values are in the markup, except colours: PALETTES.md wins)
7. docs/sprint7/DECISIONS_SPRINT7.md, SAMPLE_DATA_SPRINT7.md, PRIVACY_POLICY.md, PRIVACY_POLICY_LIVE.md and GO_LIVE.md (what changes when real ads arrive in sprint 8; read it so the mock stays easy to swap)
8. CLAUDE.md, then docs/PRODUCT_SPEC.md, docs/DATA_MODEL.md, docs/SCREENS.md, docs/DESIGN_TOKENS.md, docs/DECISIONS.md, docs/WIREFRAME_SAMPLE_DATA.md and docs/sprint3/* to docs/sprint6/* (earlier documents; they stay valid except where sprint 7 files change them)
9. docs/SPRINT6_PRODUCT_SUMMARY.md and docs/SPRINT6_DESIGN_NOTES.md if present (what sprint 6 built and where it differs from the wireframes)

Precedence: wireframes for how it looks (but PALETTES.md for colour values); docs/sprint7/SPEC_CHANGES.md, then the sprint 6 to 3 spec files, PRODUCT_SPEC.md, DATA_MODEL.md and the backup format for how it behaves; SCREENS_SPRINT7.md and DESIGN_TOKENS.md fill gaps. Never resolve a conflict silently; log it in docs/DECISIONS.md.

THE WIREFRAMES ARE THE VISUAL SOURCE OF TRUTH
- Read the matching docs/wireframes/*.dc.html for every screen you build or change and take sizes, radii, padding, font sizes and copy from it. Colours come from the named roles in PALETTES.md, never from hex values in feature code. Same design language, no default Material look leaking through, no redesign.
- The boards for records and reminders (104 to 113) are drawn in the Cobalt dark palette and must follow the tokens in all eight palettes. Boards 102 and 103 are copies of older screens: read layout and copy only. Screen 113 is a reference, not an app screen. Board 82 (the Remove ads purchase sheet) is a LATER design: do not build it.
- Some wireframe artboards are thin wrappers that import another file with a flag; read the imported file for the markup (SCREENS_SPRINT7.md says which).

HOW TO WORK
- Follow docs/sprint7/SPRINT7_PLAN.md strictly in order. This session: do Phase X0 only, then stop and report.
- Phase X0 is documents and read-only code checks: for this sprint the owner authorises you to merge docs/sprint7/* into docs/PRODUCT_SPEC.md, docs/DATA_MODEL.md, docs/SCREENS.md, docs/DESIGN_TOKENS.md (replace the six-palette set by PALETTES.md), docs/DECISIONS.md, docs/TEST_NOTES.md, docs/WIREFRAME_SAMPLE_DATA.md and docs/wireframes/README.md, to replace the privacy policy files and keep GO_LIVE.md, and to update CLAUDE.md, exactly as the plan says. docs/EXPORT_FORMAT.md stays at v3. Keep the meaning identical; do not edit rules while merging. Answer the nine code checks in the plan with a recommendation each. After X0, stop so I can read your list of changes and findings before you start X1. If a check changes the scope, ask me.
- THEMES: no hard-coded colour in feature code. Roles only (bg, surface, border, border2, divider, track, text, muted, tint, primary, onPrimary, primaryText). Marks and lines use primary when it has 3:1 on the background and primaryText otherwise (THEME-15). The contrast test covers all eight palettes.
- RECORDS: derived, never stored. The records function is pure, lives in domain/, and its tests come first: ties, the first session, back-dated sessions, drafts, edits and deletions, Reps only exercises, kg comparison. The estimated one-rep max counts sets of 12 reps or fewer and appears only in the details sheet. The new-record sheet and the details sheet have NO buttons: rows are the links, and they close by swipe, tap outside or back.
- REOPEN: if reopening a finished exercise needs a schema change, STOP and ask me first. Never edit shipped schema definitions.
- REMINDERS: a pure scheduling function in domain/ with unit tests across time zones, daylight saving changes and both week starts. Local notifications only, a separate channel, NO exact-alarm permission, reminders off by default, the permission asked when the user turns them on. Report what the app already does for notification permission before adding anything. Check the privacy policy permission text (PRIV-7).
- ADS RULES (still): the ads are MOCK. No ads SDK, no consent platform, no AdMob IDs, no network request for ads, no new Android permission (except what the reminders strictly need, if anything, and ask me first). Ads show by default and the first banner is requested when the first run ends. Tester builds always fill and keep one banner height. No purchase or billing code.
- MOTION: the shared motion rules and reduced motion apply to the record sheet (ANIM-11). Nothing animates in the ad strip.
- Domain logic stays in domain/ and core/ with unit tests written first. All "now" values come from the injected Clock. Tokens only in feature code.
- Gestures: the sprint 3 gesture layer owns swipes. Do not change swipe thresholds this sprint (FIX-40 is parked).
- Database: no schema change is expected (DATA_MODEL_V7.md). If a check shows one is needed, ask me first. The application id does not change. Every upload needs a higher build number than the last one; I will tell you the number.
- If a document is ambiguous or silent, pick the smallest sensible option that is easy to change, log it in docs/DECISIONS.md and mention it in the report. If a decision would change documented behaviour, a spec rule or the look of a wireframe, stop and ask me. Items marked PROPOSED in the spec are suggestions: build them as written and list every one in the report.
- Check pub.dev for current package versions and APIs before using any package. No network calls, analytics or new permissions beyond what is said above.
- Environment: C: is nearly full; set TMP and TEMP to D:\AndroidAVD\tmp\flutter for Flutter commands. Stop the Gradle daemon after builds. The emulator cannot show 3-button navigation and has no audio.
- Run `dart format .`, `flutter analyze` and `flutter test` before finishing. All must be clean. Commit "phase X<N>: <summary>".

REPORT FORMAT
(1) What you built, (2) test results, (3) visual fidelity notes for anything UI-related (screen, wireframe compared, remaining differences), (4) decisions and deviations, (5) open questions and what you need from me (including any real-device test you need me to run), (6) the next phase. Also list which TEST_NOTES items are now fixed. Do not start the next phase until I say so.

```

## 2. Continue prompt (use for each following phase; replace N)

```
Continue with Phase X<N> of docs/sprint7/SPRINT7_PLAN.md. Re-read CLAUDE.md, docs/TEST_NOTES.md, docs/DECISIONS.md (I may have answered open questions there or below) and the parts of docs/PRODUCT_SPEC.md, docs/DATA_MODEL.md, docs/SCREENS.md, docs/DESIGN_TOKENS.md and docs/sprint7/*.md that the phase references. First run `git status`, `dart format .`, `flutter analyze` and `flutter test` and confirm the repo is clean and green; if it is not, fix that first and tell me.

My answers and feedback since your last report: [answers, corrections, newly found test notes (add them to docs/TEST_NOTES.md from #58 on, with new numbers), the next build number, or "none"].

VISUAL FIDELITY PROTOCOL (mandatory for any phase that builds or changes UI)
1. Before coding, open the wireframe markup for each screen you will touch (file map in docs/wireframes/README.md, new screens in docs/sprint7/SCREENS_SPRINT7.md; screenshots in docs/wireframes/screenshots/ if present). Write a short list of the exact sizes, radii, spacing, font sizes and copy you will use, and the colour roles from PALETTES.md.
2. Build the screen from shared components and tokens. Match layout and proportions at 390 dp width.
3. Run the app with the fixed Clock (Mon 12 Oct 2026, 17:00) and the debug seeder profile for the screen (docs/WIREFRAME_SAMPLE_DATA.md, including its sprint 2 to sprint 7 appendices). Screenshot every screen state: default, empty variant, sheets, dialogs, and every state the wireframe shows, in **each of the eight palettes** where the phase touches colours, and for every screen with a with-ads board, with ads on and off.
4. Compare each screenshot with the wireframe, element by element: header, page bar, pill, cards, spacing, radii, colours (against the palette roles), font family/weight/size, icons, chips, buttons, dialogs, the gap and line above the ad, copy text. List every difference.
5. Fix every difference you can. Repeat 3 to 5 until a side-by-side comparison shows no visible difference. Then run robustness checks: 360 dp and 412 dp widths, font scale 1.3, a 48 dp bottom inset (3-button navigation), the 90 dp banner case, and each palette.
6. In your report, include the per-screen comparison result and anything you could not match, with the reason.

BEHAVIOUR AND SAFETY
- Domain logic only in domain/ and core/ with unit tests written first; all "now" through Clock; decisions logged; no scope creep; gestures only through the gesture layer; items marked PROPOSED built as written and listed.
- Themes: roles only, primaryText for small text and for marks where primary lacks 3:1, and the contrast test over all palettes. Records: derived, no buttons on the two sheets. Reminders: pure planner, a separate channel, no exact alarms, off by default.
- Ads: mock only (no SDK, no network, no new permission), ads on by default, one banner height per session, no purchase or billing code. Anything that touches the system (insets, edge swipes, the launcher icon, notifications and their permission, files, haptics) needs a real-device check on my phone: list exactly what I should test and how, at the end of your report.
- Schema or backup work: keep the v1 to v3 fixtures and tests; never edit shipped schemas; ask before any migration.

Finish with format, analyze, tests, a commit "phase X<N>: <summary>", update the statuses in docs/TEST_NOTES.md for anything fixed, and the six-part report. Do not start the next phase until I say so.


Please run the emulator and all work strictly on D:
```

## 3. Review prompt (after phases X5 and X7)

```
Do a visual fidelity and behaviour review of sprint 7 so far, no new features.
(1) For every new or changed screen implemented so far, compare the running app (all eight palettes, 390 dp, seeder profiles, with ads on and off where a with-ads board exists) with its wireframe markup in docs/wireframes/. Produce a table: screen, element, wireframe value, app value, status.
(2) Check every TEST_NOTES item marked fixed against its rule in docs/sprint7/SPEC_CHANGES.md and prove it with a test or a described manual check. List any item that is only partly fixed.
(3) Re-check behaviour for the areas touched: ads on from the first launch after the first run, tester builds always fill; no gap and no line except on the twelve bottom-action screens (a plain line, the panel with no bottom padding), the + 28 dp above the ad, bottom sheets with 24 dp padding; the rest timer (a new set leaves a running or paused timer alone); the pencil on done exercises, the reopen as a draft, a record not announced twice, History, the Calendar and the streak after a reopen; the compact picker (four tiles, ring and check, the Mode switch, about 245 dp); Neon (dark original, light with lime as a fill only and primaryText for marks, the contrast test over eight palettes); the four launcher icons (light-mode primaries with a white glyph, Neon the original, one alias enabled, never changed by Mode); Plank gone; records (ties, the first session, back-dated sessions, drafts, edits, kg comparison, Reps only, the new-record sheet after the animation with no buttons and at most once, the History strip and RECORD mark, the Home marks, the Records screen with search, chips, sorting, NEW and the empty state, the details sheet with the estimated one-rep max, rows opening History at the right session, the Tools tile); the reminders (the planner across time zones, daylight saving and both week starts, 18:00, 3 days and 1 day before, only with no workout and a streak of 2 or more, cancelled by a workout, the switch off by default, the permission question, a refusal, the channel, no exact alarm); the privacy text; and that no ads SDK, no billing code and no unexpected permission exists.
(4) Look for logic inside widgets that belongs in domain/, per-page gesture code outside the gesture layer, hard-coded colours or sizes, default Material styling leaking through, DateTime.now() outside Clock, animations that run while hidden or block input, anything animating in the ad strip, an ad network ID or ads SDK in the repo, missing semantics labels on new controls (theme tiles, the pencil, record rows and marks, the Records tile, the reminders switch), touch targets under 44 dp, and lists that ignore the bottom inset or the ad slot.
Report findings first, then fix, then re-run format, analyze and tests.
```

## 4. Tips for whoever runs the sessions

- One phase per session, two small ones at most. X1 (the fixes), X4 (the records engine), X5 (the Records screen) and X6 (reminders) each deserve their own session. X6 is the one that needs the most real-device testing.
- **Upload three builds to the closed test:** after X1, after X5 and after X7, each with a higher build number. Tell the agent the number. Tell testers what changed (ads from the first launch, records, reminders and their notification permission).
- **Reminders on a real phone.** Set the phone's clock close to 18:00 on a Thursday or Saturday of a week with no workout and a streak of 2 weeks or more, and check the notification arrives, that training cancels it, and that it still arrives with battery saver on. Report the phone and its battery settings.
- **The icons (X2).** Switch through the four themes in both modes and check the home screen icon each time. Report whether the app closed, how long the icon took, and whether a home screen icon survived.
- **The privacy page.** After the reminders, update the hosted page with the corrected permissions text (PRIV-7), and keep the placeholders filled.
- **Real ads wait for sprint 8.** Settle the legal side in the meantime (`GO_LIVE.md`, section 1).
- Add every new finding to `docs/TEST_NOTES.md` as it happens (from #58, same format) and paste it into the continue prompt. When the clumsy swipe happens again, note the page, the direction and what the finger was doing.
- Read the report's "decisions and deviations" first. That is where drift starts.

What to check by hand before approving each phase:

| Phase | Check by hand |
| ----- | ------------- |
| X0 | Read the merge list and the nine code check findings, especially how a finished session turns back into a draft, the notification permission, and whether Plank is gone |
| X1 | A fresh install shows the ad at once. No stripe above the ad on Home, lists and Settings, a plain line only on the twelve bottom-action screens. Log two sets quickly: the timer keeps counting. Settings > Appearance is the compact card |
| X2 | Four themes in both modes. Neon light uses lime only as a fill. The four icons match their themes, Neon the original |
| X3 | In a routine, finish an exercise by mistake, tap the pencil, add a set, finish again. Skip and Swap still work on to-do exercises |
| X4 | Beat a record and finish: the new-record sheet appears after the animation with no buttons. History shows the strip and the RECORD mark. Home shows the mark |
| X5 | Tools has a Records tile. The Records screen, a record, and its details sheet with the estimated one-rep max. A row opens History at the right session |
| X6 | The Streak saver switch, the permission question, a refusal, a real notification at 18:00, and that training cancels the rest of the week |
| X7 | Every item 50 to 57 works. Side by side with the wireframes in each palette, large font size, TalkBack on the theme tiles, the pencil, the record rows and the reminders switch |
