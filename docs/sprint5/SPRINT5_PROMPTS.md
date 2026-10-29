# Prompts for the sprint 5 agent session

Copy the prompt in section 1 into the session (in the project repo, with `CLAUDE.md`, `docs/`, `docs/sprint5/`, `docs/TEST_NOTES.md` and `docs/wireframes/` in place; unzip `wireframes-sprint5.zip` into the repo first so that `docs/wireframes/` has the sprint 5 boards). Use section 2 after each phase, section 3 for review rounds.

Sprint 5 goal: fix what the owner's device testing found, make the app releasable (name, id, signing, privacy policy link) so the owner can start a closed test on Google Play, and add MOCK ads: ads drawn by the app that look and behave like real ones but use no ads software, no network and no AdMob account. A Remove ads switch in the menu lets testers compare both looks. Sprint 4 passed the owner's phone checks, except that swipes feel clumsy sometimes (parked). Out of scope: real ads, consent, ad IDs, the one-time purchase, Play billing (see docs/sprint5/GO_LIVE.md) and the owner's Play Console tasks.

## 1. Kickoff prompt

```
You are continuing the build of "Workout Tracker", a local-first Android workout tracker in Flutter. Sprints 1 to 4 are built and the owner has phone-tested sprint 4. You are now doing SPRINT 5. Implement it phase by phase so that new and changed screens LOOK like the approved wireframes and behave exactly as documented.

SPRINT 5 SCOPE (owner decision S5-D1)
- The owner's device-testing findings 35 to 40 (see docs/sprint5/TEST_NOTES_ADDITIONS.md): a search line on Cardio, search and category on one line on Exercises, one lit segment in the page bar, a bigger centred flame in the streak sheet, an extra effect for a perfect 12 of 12 streak (option B), and swipes that feel clumsy sometimes (parked, no change). Mark each `fixed` when done; never delete items.
- The Log changes: the notes field becomes an icon, and in a routine run the previous/next strip becomes a header subtitle. Both apply with and without ads.
- The preset changes: Plank removed, the Bodyweight pack is 7 Reps only exercises.
- Release prerequisites: name Workout Tracker, application id com.kaselyakbence.workouttracker, version 0.5.0+1, release signing set-up, a release build, and Settings > About with the privacy policy link. The build after V4 is the one the owner uploads to a closed test (it has no ads yet).
- MOCK ads: an ads gateway interface with a mock implementation, the single "ads allowed" check, the Remove ads switch at the bottom of the menu (screens 85, 86), the banner slot with its separator row (label SAMPLE AD) and placement rules, and a mock "Support the developer" sample ad.
- OUT OF SCOPE: real ads, any ads SDK, the consent platform, AdMob IDs, the INTERNET and advertising ID permissions, the one-time purchase, the Remove ads sheet, Restore purchase, Play billing and any billing code, Play Console entries, store graphics, translated presets, tappable streak dots. Log requests in the parked list in docs/DECISIONS.md.

READ, IN THIS ORDER
1. docs/TEST_NOTES.md (the owner's findings; items 35 to 40 are added by docs/sprint5/TEST_NOTES_ADDITIONS.md)
2. docs/sprint5/SPRINT5_PLAN.md (phases, acceptance, coverage of every test note and rule)
3. docs/sprint5/SPEC_CHANGES.md (behaviour contract; wins over earlier specs where they conflict)
4. docs/sprint5/DATA_MODEL_V5.md (per-install state, presets, the application id change; the backup stays v3)
5. docs/sprint5/SCREENS_SPRINT5.md and docs/wireframes/README.md plus the *.dc.html files for every screen you touch (visual source of truth; exact values are in the markup)
6. docs/sprint5/DECISIONS_SPRINT5.md (decisions, assumptions, open questions)
7. docs/sprint5/PRESETS.md and docs/sprint5/presets.json, docs/sprint5/SAMPLE_DATA_SPRINT5.md (seeder profiles), docs/sprint5/PRIVACY_POLICY.md and PRIVACY_POLICY_LIVE.md (the policy texts the owner hosts), docs/sprint5/GO_LIVE.md (what changes when real ads arrive; read it so the mock is built to be swapped)
8. CLAUDE.md, then docs/PRODUCT_SPEC.md, docs/DATA_MODEL.md, docs/SCREENS.md, docs/DESIGN_TOKENS.md, docs/DECISIONS.md, docs/WIREFRAME_SAMPLE_DATA.md, docs/sprint3/* and docs/sprint4/* (earlier documents; they stay valid except where sprint 5 files change them)
9. docs/SPRINT4_PRODUCT_SUMMARY.md and docs/SPRINT4_DESIGN_NOTES.md (what sprint 4 built and where it differs from the wireframes)

Precedence: wireframes for how it looks; docs/sprint5/SPEC_CHANGES.md, then the sprint 4 and 3 spec files, PRODUCT_SPEC.md, DATA_MODEL.md and the backup format for how it behaves; SCREENS_SPRINT5.md and DESIGN_TOKENS.md fill gaps. Never resolve a conflict silently; log it in docs/DECISIONS.md.

THE WIREFRAMES ARE THE VISUAL SOURCE OF TRUTH
- Read the matching docs/wireframes/*.dc.html for every screen you build or change and take hex values, sizes, radii, padding, font sizes and copy from it. Same design language, tokens only, no default Material look leaking through, no redesign. Both themes (dark was drawn; light is judged against docs/DESIGN_TOKENS.md, rule D26 and LIGHT-2).
- BOTH LOOKS: every screen must work with and without ads (LOOK-1). The existing boards are the no-ads look and the base. Boards 75, 76, 79, 80, 81 and 85 show the with-ads look. There is no separate layout for ads: the slot is added and the rules that follow from it apply (ADS-6 to ADS-11). The Remove ads switch in the menu flips between the looks.
- Changed screens: Exercises, Cardio, Log sets (and its routine run), Settings, the streak sheet, the swiping board (54), Welcome, Units, the preset packs, and the Drawer. New screens: 75 to 86. Screens 77 and 78 are references, not app screens. Screen 82 (Remove ads purchase sheet) is a LATER design: do not build it.
- Some wireframe artboards are thin wrappers that import another file with a flag (for example HomeAds imports Main with ads, MenuAdsOn imports Drawer with ads, SettingsAbout imports Settings with focus); read the imported file for the markup (SCREENS_SPRINT5.md says which).

HOW TO WORK
- Follow docs/sprint5/SPRINT5_PLAN.md strictly in order. This session: do Phase V0 only, then stop and report.
- Phase V0 is documents and read-only code checks: for this sprint the owner authorises you to merge docs/sprint5/* into docs/PRODUCT_SPEC.md, docs/DATA_MODEL.md, docs/SCREENS.md, docs/DECISIONS.md, docs/TEST_NOTES.md, docs/WIREFRAME_SAMPLE_DATA.md and docs/wireframes/README.md, to add PRIVACY_POLICY.md to the docs, and to update CLAUDE.md, exactly as the plan says. docs/EXPORT_FORMAT.md stays at v3. Keep the meaning identical; do not edit rules while merging. Answer the eight code checks in the plan with a recommendation each. After V0, stop so I can read your list of changes and findings before you start V1. If a check changes the scope, ask me.
- ADS RULES (non-negotiable): the ads are MOCK. No ads SDK, no consent platform, no AdMob app ID or ad unit ID, no network request for ads, no new Android permission. Nothing about ads leaves the phone and the mock earns nothing. The separator label reads SAMPLE AD. Select the mock through the build setting; selecting the live mode must fail loudly in debug and fall back to mock in release. Keep the placement rules: nothing may sit closer than 24 dp to the ad, the banner never overlaps content or floats, it is hidden while the keyboard is open, and it never appears during the first-run flow.
- BUILD FOR THE SWAP: the screens only know the gateway interface and the "ads allowed" check. Build the mock so that a real implementation (docs/sprint5/GO_LIVE.md) replaces it without any change to a screen.
- NO PURCHASE CODE: no billing library, no purchase screens, no entitlement state. Only the single "ads allowed" check (ADS-1), which Remove ads and, later, the purchase decide.
- NEW PERMISSIONS: none. Report the full permission list in V4 and V8.
- Domain logic stays in domain/ and core/ with unit tests written first (page-bar switching, perfect streak detection, the rewarded counter and its midnight reset, the mock gateway's delay, no-fill and heights, the Remove ads state, the placement list, slot geometry, the preset loader). All "now" values come from the injected Clock. Tokens only in feature code.
- Gestures: the sprint 3 gesture layer owns swipes. Do not change swipe thresholds this sprint (FIX-40 is parked).
- Database: no schema change is expected (DATA_MODEL_V5.md). If a check shows one is needed, never edit shipped definitions: ask me first. The application id changes in V4 (REL-2): before any build with the new id is installed on my phone, remind me to export a backup from the old install.
- If a document is ambiguous or silent, pick the smallest sensible option that is easy to change, log it in docs/DECISIONS.md and mention it in the report. If a decision would change documented behaviour, a spec rule or the look of a wireframe, stop and ask me. Items marked PROPOSED in the spec are suggestions: build them as written and list every one in the report.
- Check pub.dev for current package versions and APIs before using any package. No network calls, analytics or new permissions.
- Environment: C: is nearly full; set TMP and TEMP to D:\AndroidAVD\tmp\flutter for Flutter commands. Stop the Gradle daemon after builds. The emulator cannot show 3-button navigation and has no audio.
- Run `dart format .`, `flutter analyze` and `flutter test` before finishing. All must be clean. Commit "phase V<N>: <summary>".

REPORT FORMAT
(1) What you built, (2) test results, (3) visual fidelity notes for anything UI-related (screen, wireframe compared, remaining differences), (4) decisions and deviations, (5) open questions and what you need from me (including any real-device test you need me to run), (6) the next phase. Also list which TEST_NOTES items are now fixed. Do not start the next phase until I say so.

```

## 2. Continue prompt (use for each following phase; replace N)

```
Continue with Phase V<N> of docs/sprint5/SPRINT5_PLAN.md. Re-read CLAUDE.md, docs/TEST_NOTES.md, docs/DECISIONS.md (I may have answered open questions there or below) and the parts of docs/PRODUCT_SPEC.md, docs/DATA_MODEL.md, docs/SCREENS.md and docs/sprint5/*.md that the phase references. First run `git status`, `dart format .`, `flutter analyze` and `flutter test` and confirm the repo is clean and green; if it is not, fix that first and tell me.

My answers and feedback since your last report: [answers, corrections, newly found test notes (add them to docs/TEST_NOTES.md from #41 on, with new numbers), or "none"].

VISUAL FIDELITY PROTOCOL (mandatory for any phase that builds or changes UI)
1. Before coding, open the wireframe markup for each screen you will touch (file map in docs/wireframes/README.md, new screens in docs/sprint5/SCREENS_SPRINT5.md; screenshots in docs/wireframes/screenshots/ if present). Write a short list of the exact values you will use (colors, sizes, radii, spacing, font sizes, copy).
2. Build the screen from shared components and tokens. Match layout and proportions at 390 dp width. The expected result is a pixel-faithful reproduction of the wireframe, within normal Flutter rendering differences.
3. Run the app with the fixed Clock (Mon 12 Oct 2026, 17:00), theme dark, and the debug seeder profile for the screen (docs/WIREFRAME_SAMPLE_DATA.md, including its sprint 2 to sprint 5 appendices). Screenshot every screen state: default, empty variant, sheets, dialogs, and every state the wireframe shows (for example the perfect streak, the routine subtitle, each Settings card), and for every screen with a with-ads board, both with ads on and off.
4. Compare each screenshot with the wireframe, element by element: header, page bar, pill, cards, spacing, radii, colors, font family/weight/size, icons, chips, buttons, dialogs, the separator row, copy text. List every difference.
5. Fix every difference you can. Repeat 3 to 5 until a side-by-side comparison shows no visible difference. Then run robustness checks, which are not fidelity targets: 360 dp and 412 dp widths, font scale 1.3, a 48 dp bottom inset (3-button navigation), a tall adaptive banner, and the same screen in light mode.
6. In your report, include the per-screen comparison result and anything you could not match, with the reason.

BEHAVIOUR AND SAFETY
- Domain logic only in domain/ and core/ with unit tests written first; all "now" through Clock; decisions logged; no scope creep; gestures only through the gesture layer; items marked PROPOSED built as written and listed.
- Ads: mock only (no SDK, no network, no new permission, nothing leaves the phone), the SAMPLE AD label, nothing during first run, the 24 dp rule, no purchase or billing code, and the screens depend only on the gateway interface and the "ads allowed" check. Anything that touches the system (insets, edge swipes, permissions, files, background work) needs a real-device check on my phone: list exactly what I should test and how, at the end of your report.
- Schema or backup work: keep the v1 to v3 fixtures and tests; never edit shipped schemas; ask before any migration.

Finish with format, analyze, tests, a commit "phase V<N>: <summary>", update the statuses in docs/TEST_NOTES.md for anything fixed, and the six-part report. Do not start the next phase until I say so.


Please run the emulator and all work strictly on D:
```

## 3. Review prompt (after phases V3, V6 and V8)

```
Do a visual fidelity and behaviour review of sprint 5 so far, no new features.
(1) For every new or changed screen implemented so far, compare the running app (dark and light, 390 dp, seeder profiles, with ads on and off where a with-ads board exists) with its wireframe markup in docs/wireframes/. Produce a table: screen, element, wireframe value, app value, status.
(2) Check every TEST_NOTES item marked fixed against its rule in docs/sprint5/SPEC_CHANGES.md and prove it with a test or a described manual check. List any item that is only partly fixed.
(3) Re-check behaviour for the areas touched: the page bar lights exactly one segment at every swipe offset and switches at the halfway point; Cardio search and Exercises search plus category (long names, a selected category); the Log note icon, the note editor and the routine subtitle; the perfect streak (12 of 12 including this week, and not with an open week), its animation once per opening and reduced motion; the flame sizes; the preset loader with 7 Reps only bodyweight exercises and loading twice; About and the privacy policy link; the mock gateway (load delay, no-fill, the three heights, the retry wait, nothing sent anywhere); the Remove ads switch (persists, flips "ads allowed", hides the slot and the Support row, the menu row text and the full-height menu); the banner slot (appears after the first load, stays for the session, no slot without an ad, hidden during first run, the sample ad and the keyboard); the 24 dp rule on every bottom control and the + offset; sheets, dialogs and the menu above the banner; the placement list; the sample ad flow (opt-in only, countdown, early close gives no reward, thank-you, 3 per local day, midnight reset, the no-ad state); and that no ads SDK, no billing or purchase code, no network use for ads and no new permission exists.
(4) Look for logic inside widgets that belongs in domain/, per-page gesture code outside the gesture layer, hard-coded colors or sizes, default Material styling leaking through, DateTime.now() outside Clock, any ad network ID or ads SDK in the repo, missing semantics labels on new controls (note icon, subtitle, support row, the menu switch, About, the separator row), touch targets under 44 dp, and lists that ignore the bottom inset or the slot.
Report findings first, then fix, then re-run format, analyze and tests.
```

## 4. Tips for whoever runs the sessions

- One phase per session, two small ones at most. V1 to V3 are small and independent. V4 (release prerequisites), V5 (the gateway and the switch), V6 (banner) and V7 (sample ad) each deserve their own session.
- **Export your data before installing a build with the new application id (V4).** Settings > Import / Export > Export backup. The new id installs as a second app. Import the backup there, verify it, and only then remove the old app. Keep the backup file safe and never put it in the repo.
- **The keystore (V4):** you generate the upload keystore, keep it outside the repo and back it up in two places. The agent only prepares the configuration.
- **The ads are mock.** They are drawn by the app and labelled SAMPLE AD: nothing is sent anywhere and nothing is earned. Tell testers so, and tell them about the Remove ads switch in the menu. Real ads wait for the legal side (`GO_LIVE.md`); your AdMob account is not touched in this sprint.
- **The closed test:** after V4 you create the app in Play Console and upload the bundle. The 14-day clock needs about 15 testers who actually use the app. Later phases arrive as updates with a higher build number. The owner tasks and the draft answers are in `SPEC_CHANGES.md`, section K.
- **The privacy policy page:** host the text from `PRIVACY_POLICY.md` (the test version; `PRIVACY_POLICY_LIVE.md` is for go-live) on your site and tell the agent the final URL (or keep the proposed one). Fill the placeholders (name, email, date, age) first. Check whether you need a legal notice (Impressum) before release.
- Add every new finding to `docs/TEST_NOTES.md` as it happens (from #41, same format) and paste it into the continue prompt. When the clumsy swipe happens again, note the page, the direction and what the finger was doing.
- Real-device checks only you can do: slow swipes (V1), a note and a routine run (V2), the perfect streak and reduced motion (V3), side-by-side install and backup restore (V4), flipping the Remove ads switch and restarting (V5), repeated taps near the banner on every main page and on Log in a routine run (V6), the sample ad up to the cap and closing it early (V7), the final pass with ads on and off (V8).
- Wireframe screenshots: save a PNG per artboard as `docs/wireframes/screenshots/NN-title.png` if you can. After changing any wireframe, re-copy the files into the repo.
- Read the report's "decisions and deviations" first. That is where drift starts.

What to check by hand before approving each phase:

| Phase | Check by hand |
| ----- | ------------- |
| V0 | Read the merge list and the eight code check findings, especially the proposed gateway interface and the Reps only type. Spot-check two rules in `PRODUCT_SPEC.md` against `SPEC_CHANGES.md` |
| V1 | Cardio has a search line. Exercises has search and the category pill on one row. During a slow swipe only one segment is lit. The Bodyweight pack has 7 exercises, no Plank, no weight field |
| V2 | The notes field is a note icon with a dot when a note exists. In a routine run the header shows "Push day · 1 of 5" and tapping it opens the routine |
| V3 | The flame is bigger and centred. A seeded perfect streak shows the double ring, sparkles, star and "12 of 12". Reduced motion shows no animation |
| V4 | The app is Workout Tracker with the new id and version 0.5.0 (1). Settings has About with a working Privacy policy link. A release APK runs. No keystore in git |
| V5 | The menu has the Remove ads row at the very bottom with a switch that keeps its state after a restart. No ads SDK, no network use, no new permission, no billing code |
| V6 | The banner (SAMPLE AD) appears after a short delay with a 24 dp separator row and stays. It is hidden while typing, on first run and with Remove ads on. + sits above it. Sheets and the menu end above it. Log in a routine run shows about 5 set rows |
| V7 | Support the developer: opt-in only, the sample ad with its countdown, closing early gives no thanks, the thank-you, cap of 3 a day. No Restore or purchase rows |
| V8 | With ads on and off every screen looks as its board shows. The menu switch turns the ads off. Side by side with the wireframes in dark and light, large font size, TalkBack on the new controls |
