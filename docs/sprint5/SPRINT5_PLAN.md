# Sprint 5 plan

Phases are named V0 to V8 (the letter after sprint 4's U). Do them **in order**, one per session (two small ones at most). Every phase ends with `dart format .`, `flutter analyze` and `flutter test` clean, a commit "phase V<N>: <summary>", updated statuses in `docs/TEST_NOTES.md`, and the six-part report.

**Goal.** Fix what device testing found, make the app releasable so the owner can start a closed test on Google Play, and add **mock ads**: ads drawn by the app that look and behave like real ones but use no ads software, no network and no AdMob account, so they earn and collect nothing. A Remove ads switch in the menu lets testers compare both looks. **Out of scope (sprint 6 and `GO_LIVE.md`):** real ads (ads software, consent form, ad unit IDs, permissions), the one-time purchase and everything tied to it, Play billing, and the legal and tax steps that real revenue needs. Log requests in the parked list in `docs/DECISIONS.md`.

| Phase | Title                                                  | Rules                                                            | TEST_NOTES  |
| ----- | ------------------------------------------------------ | ---------------------------------------------------------------- | ----------- |
| V0    | Documents, code checks and owed items (no code)        | all                                                              | all (added) |
| V1    | Quick fixes and preset changes                         | FIX-35, FIX-36, FIX-37, PRE-14, PRE-15, PRE-16, COPY-1 to COPY-4 | 35, 36, 37  |
| V2    | Log changes                                            | LOG-1, LOG-2, LOG-3                                              |             |
| V3    | Streak sheet (review after this phase)                 | FIX-38, FIX-39                                                   | 38, 39      |
| V4    | Release prerequisites, About and the closed-test build | REL-1 to REL-10, PRIV-1 to PRIV-4                                |             |
| V5    | The ads gateway, mock ads and the Remove ads switch    | ADS-1 to ADS-5, ADS-13, RM-1 to RM-5                             |             |
| V6    | The banner (review after this phase)                   | ADS-6 to ADS-12, LIGHT-2                                         |             |
| V7    | Support the developer (mock)                           | SUP-1 to SUP-6                                                   |             |
| V8    | Both looks and final polish (review after this phase)  | LOOK-1 to LOOK-4, FIX-40 (owner recheck)                         | 40          |

FIX-40 is parked: no code change, and the owner rechecks it during V8. V1 to V3 are independent of each other. V4 comes before the ads, so that a build exists for the first closed-test upload. V6 needs V5. V7 needs V5 and V6.

**The closed test runs in parallel.** The Play account is accepted. After V4 the owner uploads the build to Play and the 14-day clock starts. Phases V5 to V8 arrive as updates to the same test, each with a higher build number. The owner tasks are in `SPEC_CHANGES.md`, section K.

## V0. Documents, code checks and owed items (no code changes)

**Work**

1. Merge `docs/sprint5/*` into `docs/PRODUCT_SPEC.md`, `docs/DATA_MODEL.md`, `docs/SCREENS.md`, `docs/DECISIONS.md` (sprint 5 decisions get the next free `D` numbers), `docs/TEST_NOTES.md` (items 35 to 40 from `TEST_NOTES_ADDITIONS.md`), `docs/WIREFRAME_SAMPLE_DATA.md` (sprint 5 appendix from `SAMPLE_DATA_SPRINT5.md`) and `docs/wireframes/README.md` (screens 75 to 86 and the changed screens). Update `CLAUDE.md`. Keep the meaning identical. `EXPORT_FORMAT.md` stays at v3. Add `PRIVACY_POLICY.md`, `PRIVACY_POLICY_LIVE.md` and `GO_LIVE.md` to the docs.
2. Answer these read-only code checks, each with a recommendation:
   1. Does the Reps only exercise type exist, and how does a preset set an exercise's type? (PRE-15)
   2. How is the app shell built (navigator, scaffold, drawer, bottom area), and can a bottom slot be added outside the navigator so that sheets, dialogs and the menu end above it? (ADS-6, ADS-10)
   3. How are the Log screen, its bottom panel and the notes field built, and where is the notes text stored? (LOG-1, LOG-2)
   4. How does the page bar compute what it lights during a swipe? (FIX-37)
   5. Which flame drawing does the app use, and where? (FIX-38)
   6. What are the current application id, `minSdk`, `targetSdk`, version, signing config and manifest permissions? (REL-2 to REL-8)
   7. How should the ads gateway interface be shaped so that a real implementation can replace the mock later without touching screens? Propose the interface. (ADS-2)
   8. Where does per-install state live, and can `adsRemoved` and the rewarded counter be stored there? (`DATA_MODEL_V5.md`)
3. List the sprint 4 phone checks that the owner has not reported. The owner reports all clean except swipes that feel clumsy sometimes (FIX-40, parked).
4. List anything ambiguous or contradictory in the sprint 5 documents.

**Acceptance:** a list of changes per file, the check findings, and no code diff. Stop so the owner can read it. If a check changes the scope, ask first.

## V1. Quick fixes and preset changes

**Work:** FIX-35 (Cardio search), FIX-36 (Exercises one-line search and category), FIX-37 (one lit segment), PRE-14 to PRE-16 (Plank out, Bodyweight is 7 Reps only exercises), COPY-1 to COPY-4 (name and wording).

**Acceptance**

- Cardio has the search line, filters by name, and the empty state has none (screen 45).
- Exercises shows search and the category pill on one row; search keeps its width with long names and a selected category (screen 3).
- During a swipe only the page most on screen is lit, and the title agrees. No half-lit segments (screen 54). Unit tests cover the switching point.
- The Bodyweight pack has 7 exercises of type Reps only, no Plank. Pack rows and counts match screens 62, 63 and 73. Loading twice adds nothing.
- The Welcome fact, the backup reminder body and the menu header use the new wording.

**Device check (owner):** swipe all five pages slowly and look at the bar; load presets on a fresh install and log a push-up.

## V2. Log changes

**Work:** LOG-1 (note icon), LOG-2 (routine subtitle), LOG-3.

**Acceptance**

- The notes field is gone. The THIS SESSION row has a 44 dp note icon, an accent dot when a note exists, and an editor that saves the note with the session (screens 7, 75).
- In a routine run the strip is gone from the panel and the header shows "Push day · 1 of 5" under the exercise name. Tapping it opens the routine overview (screens 38, 76).
- Outside a routine run the header is unchanged.

**Device check (owner):** log a full exercise with a note, and run a routine.

## V3. Streak sheet (review after this phase)

**Work:** FIX-38, FIX-39.

**Acceptance**

- The flame block is 52 dp, the flame is about 30 dp tall and visibly centred (screens 40, 83). The pill's flame is recentred too, if it still reads.
- With a finished workout in all 12 weeks including this one, the sheet shows the option B state: double ring, sparkles, star, accent counter, all dots filled. With an open this-week it does not.
- The animation plays once per opening and is off under reduced motion. Light mode uses `accentText` for ring, sparkles and star.

**Device check (owner):** seed a perfect streak (see `SAMPLE_DATA_SPRINT5.md`) and open the sheet, with reduced motion on and off.

## V4. Release prerequisites, About and the closed-test build

**Work:** REL-1 to REL-10, PRIV-1 to PRIV-4.

**Acceptance**

- The app is named Workout Tracker, has the id `com.kaselyakbence.workouttracker`, version 0.5.0+1, and a release signing setup that works with a keystore the owner supplies. The keystore and `key.properties` are not in git.
- A release app bundle and a release APK build. The APK passes the smoke test in REL-6 on a phone.
- Settings has the ABOUT card in both looks: Privacy policy opens the configured URL in the browser, and the version line is correct. The Legal notice row exists behind a flag that is off (screens 13, 84).
- The permissions list is reported and contains nothing new. Debug-only features are inert in release builds.
- The report ends with the build the owner uploads and a short list of the owner tasks in `SPEC_CHANGES.md`, section K.

**Before this phase (owner):** export a backup from the current install. Installing the new id puts a second app next to the old one. Import the backup into the new one and verify it before removing the old one.

**After this phase (owner):** create the app in Play Console, upload the bundle to a closed test, recruit about 15 testers. This starts the 14-day clock.

## V5. The ads gateway, mock ads and the Remove ads switch

**Work:** ADS-1 to ADS-5, ADS-13, RM-1 to RM-5. The ads interface and its mock implementation, the "ads allowed" check, the `adsRemoved` setting, the menu row, and the debug controls to force load delay, no-fill and banner height. No banner on screens yet.

**Acceptance**

- The interface has banner and rewarded methods and a mock implementation with realistic delay, no-fill and three heights. A fake with deterministic results is used in tests.
- The menu has the Remove ads row at the very bottom, with the switch (screens 85, 86). Switching it persists across a restart and flips "ads allowed".
- Selecting the live mode fails loudly in debug and falls back to mock in release. No ads software, no network call for ads, and no new permission exists.

**Device check (owner):** flip the switch, restart the app, and check that the state is kept.

## V6. The banner (review after this phase)

**Work:** ADS-6 to ADS-12, LIGHT-2.

**Acceptance**

- The slot is a 24 dp separator row with the SAMPLE AD line plus the ad, flush with the bottom edge and above the system inset (screens 75 to 80, 85).
- It appears after the first sample ad has loaded and stays for the session. With no ad there is no slot. It is hidden on the first run, during the full-screen sample ad, while the keyboard is open, and while Remove ads is on.
- The + button sits 28 dp above the separator row. Sheets, dialogs and the menu end above the banner, which stays visible below the scrim.
- Log keeps its layout. The Finish panel has no bottom padding when the banner shows, so the gap is 24 dp. A routine run shows about 5 set rows on a 390 by 844 dp screen (an estimate, report the real number).
- The three banner heights (50, 56, 90 dp) all lay out without clipping.
- The placement list is one source, with a test that the hidden screens are hidden.
- Light mode is checked against the tokens.

**Device check (owner):** tap Finish, the timer and the + repeatedly, and swipe back from the left edge, on every main page and on Log in a routine run, and see whether any touch reaches the sample ad.

## V7. Support the developer (mock)

**Work:** SUP-1 to SUP-6 and the SUPPORT card in Settings (screen 81).

**Acceptance**

- The card shows "Support the developer" only. It is hidden while Remove ads is on.
- The dialog, the full-screen sample ad with its countdown and early close, the thank-you, the 3 per local day cap and the no-ad state behave as written. The sample ad starts only after the "Watch sample ad" tap.
- The counter survives a restart and resets at local midnight (tests with the Clock).
- Nothing in the flow claims to earn money.

**Device check (owner):** watch sample ads until the cap, then check the row; close one early.

## V8. Both looks and final polish (review after this phase)

**Work:** LOOK-1 to LOOK-4, and a full fidelity pass over every new and changed screen. FIX-40 gets no code change: the owner reports whether the clumsy swipes recur.

**Acceptance**

- With ads on and off, Log, Home, Exercises, Settings and the menu look as their boards show (screens 75 to 81 and 85 for ads on, the base boards for ads off). Widget tests cover both at 390 dp.
- The menu switch turns the ads off and the app looks like before this sprint.
- All sprint 5 screens match their wireframes in dark mode and are checked in light mode, at 360 and 412 dp, at font scale 1.3, above a 48 dp bottom inset, and with TalkBack on the new controls (note icon, subtitle, support row, the menu switch, About).
- The final report lists every PROPOSED item that was built, and the design notes list where the app differs from the boards.

## Coverage

Every TEST_NOTES item 35 to 40 and every rule ID in `SPEC_CHANGES.md` appears in a phase above.
