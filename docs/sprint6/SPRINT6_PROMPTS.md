# Prompts for the sprint 6 agent session

Copy the prompt in section 1 into the session (in the project repo, with `CLAUDE.md`, `docs/`, `docs/sprint6/`, `docs/TEST_NOTES.md` and `docs/wireframes/` in place; unzip `wireframes-sprint6.zip` into the repo first so that `docs/wireframes/` has the sprint 6 boards). Use section 2 after each phase, section 3 for review rounds.

Sprint 6 goal: fix what the Google Play closed test found, add selectable themes (Cobalt, Blush and Forest, each in light and dark mode, with Mode renamed from the old dark/light choice), a theme step in the first run, one app icon per theme, and a set of animations. The ads stay MOCK. Out of scope: real ads, consent, ad IDs, the one-time purchase, Play billing (all sprint 7, see docs/sprint6/GO_LIVE.md) and the owner's Play Console tasks.

## 1. Kickoff prompt

```
You are continuing the build of "Workout Tracker", a local-first Android workout tracker in Flutter. Sprints 1 to 5 are built. A closed test of the sprint 5 build is running on Google Play with about 15 testers. You are now doing SPRINT 6. Implement it phase by phase so that new and changed screens LOOK like the approved wireframes and behave exactly as documented.

SPRINT 6 SCOPE (owner decision S6-D1)
- The closed-test findings 41 to 49 (see docs/sprint6/TEST_NOTES_ADDITIONS.md): the line above the ad, the perfect streak sparkles that stand still, the privacy policy moving to GitHub Pages, a finish animation, the Remove ads row position, the banner over the side menu, removing Replay tutorial, more animations, and a mock banner that sometimes grows after a restart (check the cause first). Mark each `fixed` when done; never delete items. Item 40 (swipes feel clumsy sometimes) stays parked and the owner rechecks it.
- THEMES: Cobalt (the default), Blush and Forest, each with a light and a dark palette (six in all), values in docs/sprint6/PALETTES.md and palettes.json. The old dark/light choice becomes Mode: Light, Dark and System (default). A "Pick your look" step in the first-run flow (step 2 of 4). A Settings Appearance card with Theme and Mode. The lime look is removed. No free colour picker.
- ONE APP ICON PER THEME (same in light and dark mode), switched with launcher aliases. The original icon design is kept and recoloured. The owner supplies the icon file.
- ANIMATIONS (ANIM-1 to ANIM-10) under one set of shared rules.
- OUT OF SCOPE: real ads, any ads SDK, the consent platform, AdMob IDs, the INTERNET and advertising ID permissions, the one-time purchase, the Remove ads purchase sheet, Restore purchase, Play billing and any billing code, store graphics, translated presets, tappable streak dots, a streak pill bump. Log requests in the parked list in docs/DECISIONS.md.

READ, IN THIS ORDER
1. docs/TEST_NOTES.md (the owner's findings; items 41 to 49 are added by docs/sprint6/TEST_NOTES_ADDITIONS.md)
2. docs/sprint6/SPRINT6_PLAN.md (phases, acceptance, coverage of every test note and rule)
3. docs/sprint6/SPEC_CHANGES.md (behaviour contract; wins over earlier specs where they conflict)
4. docs/sprint6/PALETTES.md and docs/sprint6/palettes.json (the six palettes and the computed contrast check)
5. docs/sprint6/DATA_MODEL_V6.md (the new settings, the Mode migration, the icon; the backup stays v3)
6. docs/sprint6/SCREENS_SPRINT6.md and docs/wireframes/README.md plus the *.dc.html files for every screen you touch (visual source of truth; exact values are in the markup, except colours: PALETTES.md wins)
7. docs/sprint6/DECISIONS_SPRINT6.md, SAMPLE_DATA_SPRINT6.md, PRIVACY_POLICY.md, PRIVACY_POLICY_LIVE.md and GO_LIVE.md (what changes when real ads arrive in sprint 7; read it so the mock stays easy to swap)
8. CLAUDE.md, then docs/PRODUCT_SPEC.md, docs/DATA_MODEL.md, docs/SCREENS.md, docs/DESIGN_TOKENS.md, docs/DECISIONS.md, docs/WIREFRAME_SAMPLE_DATA.md, docs/sprint3/*, docs/sprint4/* and docs/sprint5/* (earlier documents; they stay valid except where sprint 6 files change them)
9. docs/SPRINT5_PRODUCT_SUMMARY.md and docs/SPRINT5_DESIGN_NOTES.md if present (what sprint 5 built and where it differs from the wireframes)

Precedence: wireframes for how it looks (but PALETTES.md for colour values); docs/sprint6/SPEC_CHANGES.md, then the sprint 5, 4 and 3 spec files, PRODUCT_SPEC.md, DATA_MODEL.md and the backup format for how it behaves; SCREENS_SPRINT6.md and DESIGN_TOKENS.md fill gaps. Never resolve a conflict silently; log it in docs/DECISIONS.md.

THE WIREFRAMES ARE THE VISUAL SOURCE OF TRUTH
- Read the matching docs/wireframes/*.dc.html for every screen you build or change and take sizes, radii, padding, font sizes and copy from it. Colours come from the named roles in PALETTES.md, never from hex values in feature code. Same design language, no default Material look leaking through, no redesign.
- Boards 89 to 94 show Home in each palette. Other screens are only drawn in the Cobalt dark palette (or the older lime palette), so they must follow the tokens in every palette. Screen 87 and 88 are the first-run theme step. Screens 96 to 99 are references and storyboards, not app screens.
- Some wireframe artboards are thin wrappers that import another file with a flag (for example MenuAdsOn imports Drawer with ads); read the imported file for the markup (SCREENS_SPRINT6.md says which).

HOW TO WORK
- Follow docs/sprint6/SPRINT6_PLAN.md strictly in order. This session: do Phase W0 only, then stop and report.
- Phase W0 is documents and read-only code checks: for this sprint the owner authorises you to merge docs/sprint6/* into docs/PRODUCT_SPEC.md, docs/DATA_MODEL.md, docs/SCREENS.md, docs/DESIGN_TOKENS.md (replace the lime token set by PALETTES.md), docs/DECISIONS.md, docs/TEST_NOTES.md, docs/WIREFRAME_SAMPLE_DATA.md and docs/wireframes/README.md, to replace the privacy policy files and keep GO_LIVE.md, and to update CLAUDE.md, exactly as the plan says. docs/EXPORT_FORMAT.md stays at v3. Keep the meaning identical; do not edit rules while merging. Answer the eight code checks in the plan with a recommendation each, and explain the growing banner. After W0, stop so I can read your list of changes and findings before you start W1. If a check changes the scope, ask me.
- THEMES: no hard-coded colour in feature code. Colours come from the roles (bg, surface, border, border2, divider, track, text, muted, tint, primary, onPrimary, primaryText). Do the token refactor (W2) with NO visual change and prove it with screenshot tests before adding palettes. A test checks every contrast pair for all six palettes and fails the build below target. Use primaryText for small text in the primary colour.
- MOTION: one constants file for durations and curves, one reduced-motion check, GPU-friendly properties, loops only while visible, nothing animating in the ad strip, no animation blocks input. Animations are the first thing to cut if the sprint runs long: tell me early if it does.
- ADS RULES (still): the ads are MOCK. No ads SDK, no consent platform, no AdMob IDs, no network request for ads, no new Android permission. The mock banner keeps one height per session (56 dp in tester builds). Keep the 24 dp gap, the keyboard rule and the menu rule. Build the mock so a real implementation (GO_LIVE.md) replaces it without changing a screen. No purchase or billing code.
- ICON: launcher aliases only, exactly one enabled, never switched for Mode, never during live preview, and state saved before a switch. If the real icon file is not in the repo, use the placeholder glyph and tell me. No new permission.
- Domain logic stays in domain/ and core/ with unit tests written first (palette contrast, Mode migration and System resolution, the first-run step defaults, the icon alias choice, the mock banner height per session, animation durations and reduced motion). All "now" values come from the injected Clock. Tokens only in feature code.
- Gestures: the sprint 3 gesture layer owns swipes. Do not change swipe thresholds this sprint (FIX-40 is parked).
- Database: no schema change is expected (DATA_MODEL_V6.md). If a check shows one is needed, ask me first. The application id does not change in sprint 6. Every upload needs a higher build number than the last one; I will tell you the number.
- If a document is ambiguous or silent, pick the smallest sensible option that is easy to change, log it in docs/DECISIONS.md and mention it in the report. If a decision would change documented behaviour, a spec rule or the look of a wireframe, stop and ask me. Items marked PROPOSED in the spec are suggestions: build them as written and list every one in the report.
- Check pub.dev for current package versions and APIs before using any package. No network calls, analytics or new permissions.
- Environment: C: is nearly full; set TMP and TEMP to D:\AndroidAVD\tmp\flutter for Flutter commands. Stop the Gradle daemon after builds. The emulator cannot show 3-button navigation and has no audio.
- Run `dart format .`, `flutter analyze` and `flutter test` before finishing. All must be clean. Commit "phase W<N>: <summary>".

REPORT FORMAT
(1) What you built, (2) test results, (3) visual fidelity notes for anything UI-related (screen, wireframe compared, remaining differences), (4) decisions and deviations, (5) open questions and what you need from me (including any real-device test you need me to run), (6) the next phase. Also list which TEST_NOTES items are now fixed. Do not start the next phase until I say so.

```

## 2. Continue prompt (use for each following phase; replace N)

```
Continue with Phase W<N> of docs/sprint6/SPRINT6_PLAN.md. Re-read CLAUDE.md, docs/TEST_NOTES.md, docs/DECISIONS.md (I may have answered open questions there or below) and the parts of docs/PRODUCT_SPEC.md, docs/DATA_MODEL.md, docs/SCREENS.md, docs/DESIGN_TOKENS.md and docs/sprint6/*.md that the phase references. First run `git status`, `dart format .`, `flutter analyze` and `flutter test` and confirm the repo is clean and green; if it is not, fix that first and tell me.

My answers and feedback since your last report: [answers, corrections, newly found test notes (add them to docs/TEST_NOTES.md from #50 on, with new numbers), the next build number, the icon file, or "none"].

VISUAL FIDELITY PROTOCOL (mandatory for any phase that builds or changes UI)
1. Before coding, open the wireframe markup for each screen you will touch (file map in docs/wireframes/README.md, new screens in docs/sprint6/SCREENS_SPRINT6.md; screenshots in docs/wireframes/screenshots/ if present). Write a short list of the exact sizes, radii, spacing, font sizes and copy you will use, and the colour roles from PALETTES.md.
2. Build the screen from shared components and tokens. Match layout and proportions at 390 dp width.
3. Run the app with the fixed Clock (Mon 12 Oct 2026, 17:00) and the debug seeder profile for the screen (docs/WIREFRAME_SAMPLE_DATA.md, including its sprint 2 to sprint 6 appendices). Screenshot every screen state: default, empty variant, sheets, dialogs, and every state the wireframe shows, in **each of the six palettes** once themes exist (W3 onwards) and for every screen with a with-ads board, with ads on and off.
4. Compare each screenshot with the wireframe, element by element: header, page bar, pill, cards, spacing, radii, colours (against the palette roles), font family/weight/size, icons, chips, buttons, dialogs, copy text. List every difference.
5. Fix every difference you can. Repeat 3 to 5 until a side-by-side comparison shows no visible difference. Then run robustness checks: 360 dp and 412 dp widths, font scale 1.3, a 48 dp bottom inset (3-button navigation), the 50 and 90 dp banner cases, and each palette.
6. In your report, include the per-screen comparison result and anything you could not match, with the reason.

BEHAVIOUR AND SAFETY
- Domain logic only in domain/ and core/ with unit tests written first; all "now" through Clock; decisions logged; no scope creep; gestures only through the gesture layer; items marked PROPOSED built as written and listed.
- Themes: no hard-coded colour in feature code, roles only, primaryText for small text, and a contrast test over all palettes. Motion: shared constants, reduced motion respected, nothing in the ad strip, loops only while visible.
- Ads: mock only (no SDK, no network, no new permission), one banner height per session, no purchase or billing code. Anything that touches the system (insets, edge swipes, the launcher icon, permissions, files, haptics) needs a real-device check on my phone: list exactly what I should test and how, at the end of your report.
- Schema or backup work: keep the v1 to v3 fixtures and tests; never edit shipped schemas; ask before any migration.

Finish with format, analyze, tests, a commit "phase W<N>: <summary>", update the statuses in docs/TEST_NOTES.md for anything fixed, and the six-part report. Do not start the next phase until I say so.


Please run the emulator and all work strictly on D:
```

## 3. Review prompt (after phases W4 and W8)

```
Do a visual fidelity and behaviour review of sprint 6 so far, no new features.
(1) For every new or changed screen implemented so far, compare the running app (all six palettes, 390 dp, seeder profiles, with ads on and off where a with-ads board exists) with its wireframe markup in docs/wireframes/. Produce a table: screen, element, wireframe value, app value, status.
(2) Check every TEST_NOTES item marked fixed against its rule in docs/sprint6/SPEC_CHANGES.md and prove it with a test or a described manual check. List any item that is only partly fixed.
(3) Re-check behaviour for the areas touched: the line above the ad (gone except on the two logging screens, which keep a plain line; the 24 dp gap and the + position unchanged; the corner badge); the menu order, the banner hidden while the menu is open; Replay tutorial absent in release and present in debug; the mock banner height constant across page changes and a simulated resume, the creative at 50, 56 and 90 dp; the privacy policy URL; the six palettes (contrast test, no hard-coded colour in feature code, primaryText on small text); Mode migration (dark, light, none, an upgrade) and System; the first-run theme step (defaults, instant recolour, Skip, four progress segments); the Settings Appearance card and the cross-fade; the status bar and navigation bar icons; the app icon aliases (one enabled, follows the theme, never the mode, nothing during preview, state saved before the switch); the finish animations (800 ms, 1,400 ms, stops above the ad, haptics, reduced motion); the perfect streak loop (only while open, disposed on close, reduced motion); the other animations (new set, switches, buttons, title cross-fade, row collapse); and that no ads SDK, no billing code, no network use for ads and no new permission exists.
(4) Look for logic inside widgets that belongs in domain/, per-page gesture code outside the gesture layer, hard-coded colours or sizes, default Material styling leaking through, DateTime.now() outside Clock, animations that run while hidden or block input, animations in the ad strip, any ad network ID or ads SDK in the repo, missing semantics labels on new controls (theme cards, the mode switch, the Remove ads row, the About rows), touch targets under 44 dp, and lists that ignore the bottom inset or the ad slot.
Report findings first, then fix, then re-run format, analyze and tests.
```

## 4. Tips for whoever runs the sessions

- One phase per session, two small ones at most. W1 (quick fixes), W2 (the token refactor) and W5 (icons) deserve their own sessions. W2 is the riskiest: it touches every screen.
- **Upload three builds to the closed test:** after W1, after W4 and after W8, each with a higher build number. Tell the agent the number. Tell testers what changed.
- **Themes need your eyes.** After W3 and W4, look at every main screen in all six combinations on your phone, in both modes, and note anything that still looks like the old colours.
- **The icon (W5):** send the real icon file (a vector, or the adaptive layers as PNGs) and say it before W5. Test the switch on your phone and tell the agent what you see: did the app close, how long did the icon take to change, did an icon on your home screen survive, and which launcher and phone you use.
- **The privacy policy:** create a public GitHub repository for the page, publish it with GitHub Pages, and tell the agent the repository name so it replaces the placeholder. Keep the page text from `PRIVACY_POLICY.md`, and fill its placeholders first.
- **The growing banner (W1):** if you can reproduce it, note what you did before it grew (closing and reopening, switching apps, rotating) and tell the agent. The agent must explain the cause even if it cannot reproduce it.
- **Real ads wait for sprint 7.** Settle the legal side in the meantime (`GO_LIVE.md`, section 1).
- Add every new finding to `docs/TEST_NOTES.md` as it happens (from #50, same format) and paste it into the continue prompt. When the clumsy swipe happens again, note the page, the direction and what the finger was doing.
- Read the report's "decisions and deviations" first. That is where drift starts.

What to check by hand before approving each phase:

| Phase | Check by hand |
| ----- | ------------- |
| W0 | Read the merge list and the eight code check findings, especially the cause of the growing banner, the old Mode setting and the real icon structure |
| W1 | No line above the ad on lists, Home and Settings; a plain line only on the two logging screens. The menu order is nav items, Remove ads, the line, Settings, and no banner while it is open. No Replay tutorial in Settings. Close and reopen the app several times: the ad strip keeps its height |
| W2 | The app looks exactly as before. Nothing odd in any screen in dark or light |
| W3 | Settings has Theme and Mode. All six combinations look right and keep after a restart. System follows the phone. The change cross-fades |
| W4 | A clean install shows Welcome, then "Pick your look", then Units and Start, with four progress segments. Tapping a theme recolours at once. Every screen looks right in all six palettes, with ads on and off |
| W5 | The icon matches the theme and does not change with Mode. Note what happens when you switch (closing, delay, home screen icon) |
| W6 | Finishing an exercise runs the streak once and stops above the ad. Finishing a routine runs the bigger version with the check and the name. Reduced motion shows the simple version |
| W7 | The perfect streak sheet fills, pulses, then twinkles and drifts while open and stops when closed. A new set slides in, switches slide, the title cross-fades, a row collapses |
| W8 | Every item 41 to 49 works. Side by side with the wireframes in each palette, large font size, TalkBack on the theme cards and the mode switch |
