# Sprint 5 spec changes (behaviour contract)

Wins over `PRODUCT_SPEC.md` and the sprint 3 and 4 spec files where they conflict. Rule IDs continue the earlier scheme. `TEST_NOTES` 35 to 40 map to `FIX-35` to `FIX-40`. Sizes are dp at 390 dp wide, read from the wireframe markup. Screen numbers are in `SCREENS_SPRINT5.md`.

Marks: **decided** is the default. **CHECK** means the answer depends on the code (phase V0). **PROPOSED** means a suggestion that is not yet agreed: build it as written and list it in the design notes.

**Scope.** Sprint 5 contains the device-testing fixes, the Log changes, the perfect-streak state, release prerequisites (so the owner can start a closed test), the privacy policy link, and **mock ads**: ads drawn by the app that behave like real ones but use no ads software, no network and no AdMob account, so they earn nothing and collect nothing. A Remove ads switch in the menu lets testers compare both looks. **Out of scope (sprint 6 or the go-live step in `GO_LIVE.md`):** real ads (ads software, consent form, ad unit IDs, permissions), the one-time purchase and everything tied to it, Play billing, and the legal and tax steps that real ad revenue needs.

## A. Device-testing findings

### FIX-35 Cardio search
- **FIX-35a.** The Cardio page has a search line directly under the page bar, exactly like Exercises (48 dp tall, magnifier icon, placeholder "Search cardio"). It filters the cardio list by name as the user types.
- **FIX-35b.** There is no category picker, because cardio has no categories.
- **FIX-35c.** The empty Cardio state (no activities) shows no search line.

### FIX-36 Exercises: search and category on one line
- **FIX-36a.** On Exercises, the search field and the category picker share one row (4 dp above, 6 dp below, 10 dp gap). Search takes the remaining width (about 190 dp with "All") and must not shrink below that.
- **FIX-36b.** The picker is a pill (44 dp tall) with a filter icon, the category name ("All" when none is chosen) and a chevron. With a category chosen it keeps its accent fill and dark text. Its accessibility label is "Filter by category: <name>". Tapping opens the category sheet as before.
- **FIX-36c.** A long category name is truncated inside the pill, never the search field.

### FIX-37 Swipe indicator shows one page
- **FIX-37a.** While swiping, exactly **one** page-bar segment is lit: the page with the larger visible share of the screen. It switches at the halfway point. Two segments are never lit, and no segment is half-lit.
- **FIX-37b.** The title fade follows the same rule (the title shows the page that is most on screen).
- **FIX-37c.** This replaces the half-lit behaviour in NAV-23. Screen 54 shows one frame (Cardio 64 percent visible, only its segment lit).

### FIX-38 Streak sheet flame
- **FIX-38a.** The flame icon block in the streak sheet is 52 dp (was 44) with a radius of 16, and the flame is about 30 dp tall (was about 17).
- **FIX-38b.** The flame is centred in its block, both ways. The old icon was drawn off-centre inside its box, so use a drawing whose bounds are centred, not a nudged offset.
- **FIX-38c. PROPOSED:** the pill in the header uses the same drawing. Recentre it as well, and check that it still reads at its size.

### FIX-39 Perfect streak (12 of 12), option B
- **FIX-39a. Definition.** Perfect means a finished workout in **all 12 weeks of the window, including this week**. It shows while that holds. A streak of 12 or more weeks with an open this-week does **not** count (this week is an outline, so it is 11 of 12).
- **FIX-39b. Look (screen 83).** The sheet is the normal sheet with these changes: a double ring around the flame block (a 4 dp gap in the sheet colour, then a 2 dp accent ring); seven small four-point sparkles in the accent (sizes 7 to 12 dp) around the block and at both ends of the dot row; a filled star icon (13 dp) before the counter; the counter "12 of 12" in the accent; all 12 dots filled. The streak and "Best" read as they do today (a perfect window is at least 12 weeks).
- **FIX-39c. Animation (PROPOSED).** When the sheet opens in this state, the dots fill left to right (40 ms apart), then the ring pulses once (scale 1.00 to 1.06 and back, 300 ms). It plays once per opening. With reduced motion (system setting), show the end state with no animation.
- **FIX-39d. Light mode.** Ring, sparkles and star use `accentText` (LIGHT-1, LIGHT-2).

### FIX-40 Swipes feel clumsy sometimes (parked)
- **FIX-40.** The owner finds swipes occasionally clumsy. It is low priority and not diagnosed. Do not change gesture thresholds in this sprint. When the owner next notices it, record the page, the direction and what the finger was doing, then triage.

## B. Log changes (both looks)

- **LOG-1. Notes behind an icon.** The notes field at the bottom of the set list is replaced by a note icon button (44 dp target, 20 dp icon) at the right end of the "THIS SESSION" row. That row is 44 dp tall with 4 dp above it. Tapping the icon opens the note editor (**PROPOSED:** a small bottom sheet with a multi-line field and Save and Cancel). When a note exists, the icon shows a small accent dot. The note is saved with the session as before. No notes field remains in the layout.
- **LOG-2. Routine run header.** In a routine run, the previous/next strip is removed from the bottom panel. The routine name and position, "Push day · 1 of 5", become a 12 dp muted subtitle under the exercise name, with a small chevron. The header stays 64 dp. Tapping the title block (44 dp target) opens the routine overview (screen 34), where any exercise can be chosen. Accessibility label: "Push day, exercise 1 of 5. Open the routine." Outside a routine run the header is unchanged.
- **LOG-3. One layout.** These two changes apply with and without ads (LOOK-2). Neither depends on the banner.

## C. Presets (changes to PRE-1 to PRE-13)

- **PRE-14.** Plank is removed from the Bodyweight pack.
- **PRE-15.** The Bodyweight pack is 7 exercises, each of type **Reps only** (no weight): Push-Up (Chest), Pull-Up (Back), Chin-Up (Biceps), Dip (Triceps), Bodyweight Squat (Legs), Lunge (Legs), Sit-Up (Abs). The pack row reads "7 exercises" with the description "Reps only: push-up, pull-up, dip, sit-up and more." and, from Settings, "7 new". Gym basics, Cardio machines and Routines are unchanged. **CHECK:** the Reps only exercise type exists and how a preset sets it.
- **PRE-16.** Installs that already loaded the old Bodyweight pack are not changed. The pack's items already there are skipped on a new load, as PRE-4 says.

## D. Mock ads

Mock ads are the first stage of the ads feature. Everything about layout, placement and behaviour is the same as for real ads, so that going live later is a swap behind one interface.

- **ADS-1. One check.** All ad behaviour goes through a single "ads allowed" check: it is true unless Remove ads is switched on (RM-2). Nothing else decides whether ads show. The purchase of a later sprint plugs into the same check.
- **ADS-2. The gateway.** Ads are provided by an interface (banner and rewarded) with one implementation in this sprint, the **mock gateway**. Select it with a build setting (`ads mode = mock`). The `live` mode is not implemented in this sprint: selecting it must fail loudly in debug and fall back to mock in release. Tests use a fake with deterministic results.
- **ADS-3. No ads software.** The app contains no ads SDK, no consent platform, no AdMob app ID or ad unit ID, no network request for ads and no new Android permission. Nothing about ads leaves the phone.
- **ADS-4. Mock realism.** The mock behaves like real ads so the layout meets real edge cases: the banner loads after a delay of 0.8 to 2 s, about one request in five returns no ad, and the banner height is one of 50, 56 or 90 dp (the tall case). The creative is a neutral placeholder (an app icon block, two text bars, an install button, and the "Ad" corner badge, as on the boards), with at least three variants. In debug builds the delay, the no-fill rate and the height can be forced, so each case is testable. A retry after no ad waits at least 30 s.
- **ADS-5. Label.** While ads are mock, the separator label reads **SAMPLE AD**. When real ads go live it reads ADVERTISEMENT. The creative keeps its "Ad" corner badge. The slot's accessibility label is "Sample ad".
- **ADS-13. No revenue, no data.** The mock earns nothing and sends nothing. The app must not describe it as earning money or supporting the developer financially (SUP-2).

### The banner slot
- **ADS-6. The slot.** A fixed strip at the bottom of the screen: a 24 dp separator row, then the ad. The separator row is a full-width 1 dp line in the border colour with the centred label (10 sp, 600, letter spacing 0.08em, muted) with a 10 dp gap each side; it takes the background of the surface above it. The ad is flush with the bottom edge and above the system navigation inset, with the height from ADS-4 (at least 50 dp). It sits outside the scrolling area and never overlaps content.
- **ADS-7. Loading.** Request the first banner at app start (not during the first-run flow). The slot appears when the first ad has loaded and then stays for the session, even if a later request returns no ad (keep the previous ad). If no ad ever loads, there is no slot and no blank strip. This limits the layout shift to at most once per session.
- **ADS-8. Minimum distance.** The distance between any control and the ad is at least 24 dp, which the separator row provides. A panel above the banner (for example the Log Finish panel) drops its own bottom padding while the banner is shown, so the total gap stays 24 dp, not 44.
- **ADS-9. The + button.** While the banner is shown, the + sits 28 dp above the separator row: its bottom offset is `28 + 24 + banner height` (108 dp for a 56 dp banner). Without the banner it stays at 28 dp (NAV-24).
- **ADS-10. Sheets, dialogs and the menu.** Sheets, dialogs and the navigation menu sit above the banner. The scrim covers the area above the slot only, and the banner stays visible and unobstructed below (screens 85). **PROPOSED:** build the slot outside the navigator so this happens by construction.
- **ADS-11. Keyboard.** While the keyboard is open, the banner is hidden, so it never floats over a field. It returns when the keyboard closes.
- **ADS-12. Placement list.** One list says, per screen, whether the banner is shown. **Shown:** every screen except those below. **Hidden:** the first-run flow (Welcome, Units, Start, preset packs in first run) and the full-screen sample ad. Dropping a screen later is a one-line change. The list is the single source (screen 77).

## E. Remove ads (menu only, for now)

- **RM-1. The row.** The navigation menu has a "Remove ads" row at the very bottom, below Settings (screen 85): a no-ads icon, the title "Remove ads", the subtitle "Free while testing", and a switch on the right (44 by 26 dp; off). The whole row is the control (60 dp tall) and its accessibility role is a switch.
- **RM-2. Behaviour.** Switching it on sets `adsRemoved`. The banner slot disappears at once, the "Support the developer" row is hidden, and the menu row reads "Ads are off" with the subtitle "Tap to show ads again" and the switch on (screen 86). The menu then uses the full height. Switching it off shows the banner (after it has loaded again, ADS-7) and the Support row. The app looks exactly like the no-ads boards while the switch is on.
- **RM-3. Storage.** `adsRemoved` is stored on the phone, survives restarts and is per install. It is not part of the backup file.
- **RM-4. Only here.** For now the switch exists only in the menu. There is no row in Settings and no Home card (a drawn Home card was dropped).
- **RM-5. Go-live.** At go-live the row opens the one-time purchase (sprint 6 designs, screen 82) and the wording "Free while testing" goes. Testers who removed the ads for free will see them again then. Mention it in the release notes.

## F. Support the developer (a mock rewarded ad)

- **SUP-1. Entry.** Settings has a SUPPORT card at the top (screen 81) with the row "Support the developer" (subtitle "Watch a sample ad. Nothing is earned yet."). The row is hidden while Remove ads is on (RM-2). It has no other rows in this sprint.
- **SUP-2. Flow (PROPOSED copy).** Tapping the row opens a dialog: title "Support the developer", body "This is a sample ad, so nothing is earned yet. Watch it to try the flow.", buttons "Watch sample ad" and "Not now". "Watch sample ad" opens a full-screen sample ad: a placeholder creative with a 5 second countdown and a Close control (a close without finishing gives no reward). When the countdown ends, a dialog reads "Thanks for trying it!" with a Close button. Nothing is unlocked.
- **SUP-3. Opt-in.** The sample ad starts only after the user taps "Watch sample ad".
- **SUP-4. Cap.** At most 3 completed sample ads per local day, counted at local midnight. At the cap the row is disabled with the subtitle "You have tried it 3 times today. Thank you!".
- **SUP-5. State (PROPOSED copy).** When the mock returns no ad (ADS-4): "No sample ad this time. Try again in a minute." It needs no network, so there is no offline state.
- **SUP-6.** No retry loops. One request per tap.

## G. Privacy and About

- **PRIV-1. About card.** Settings has an ABOUT card after Help (screen 84), in both looks. Row 1 "Privacy policy" (subtitle "Opens in your browser") opens the hosted policy page. Row 2 shows "Workout Tracker" and "Version 0.5.0 (1)" (static, from the build).
- **PRIV-2. URL.** The policy URL is one configuration constant. **PROPOSED:** `https://kaselyakbence.com/workout-tracker/privacy`. The owner hosts the page. The text for this stage is `PRIVACY_POLICY.md` (no ads software). `PRIVACY_POLICY_LIVE.md` replaces it at go-live.
- **PRIV-3. Legal notice.** A third row "Legal notice" exists behind a build flag that is **off**. The owner decides after checking whether an Impressum is required. When on, it opens a bundled text page.
- **PRIV-4.** The policy page must name the developer exactly as the Play listing will. That is the owner's task, not the app's.

## H. Release prerequisites

- **REL-1.** The app name is **Workout Tracker** everywhere: launcher label, menu header, Welcome, About.
- **REL-2. Application id.** `com.kaselyakbence.workouttracker`. **Warning:** a different id makes Android install a different app next to the old one, and its data does not carry over. The owner exports a backup from the old install first and imports it into the new one. Do not uninstall the old app until that is verified.
- **REL-3. Version.** 0.5.0, build 1 (`0.5.0+1`). Every upload to Play needs a higher build number.
- **REL-4. Signing.** Prepare the release signing configuration (a git-ignored `key.properties`). The owner generates the upload keystore, stores it outside the repo, and backs it up in two places. Never commit it. Document the steps. Play App Signing is chosen when the owner creates the app in Play Console.
- **REL-5. Icon.** Keep the current icon. Check that it is a valid adaptive icon. Store graphics are the owner's task for the Play listing.
- **REL-6. Release build.** Produce a release app bundle for upload and a release APK for a device smoke test. The smoke test covers first run, logging, presets, backup and restore, and the mock ads with Remove ads on and off.
- **REL-7. Permissions audit.** The release manifest adds **no new permission**. The app still needs no network. List every permission in the design notes.
- **REL-8. Target level.** **CHECK** Google's current target API requirement for new apps and meet it. Report the value.
- **REL-9.** Debug-only features (the seeder and the forced mock cases) are compiled out or inert in release builds. "Replay tutorial" stays.
- **REL-10. Closed-test build.** The build after phase V4 is the one the owner uploads first. It contains no ads yet. Later phases arrive as updates to the same test, each with a higher build number. The upload, the Play Console declarations and the tester recruitment are the owner's tasks (section K).

## I. Copy

- **COPY-1.** Welcome fact (screen 59): "Your workouts stay on this phone. No account, no cloud." (was "Everything stays on this phone...").
- **COPY-2.** Backup reminder body (screens 70, 71): "Your workouts stay private on this phone, with no account and no cloud copy. If the phone is lost or reset, they are gone. Export a backup in Tools > Import / Export."
- **COPY-3.** The name is "Workout Tracker", not "Workout Log" (menu header, Welcome).
- **COPY-4.** The first two sentences stay true when real ads arrive, as long as they speak about workouts and not about everything.

## J. Both looks

- **LOOK-1.** Every screen works with and without ads. The existing wireframes are the no-ads look and the base.
- **LOOK-2.** The with-ads look adds only the slot (ADS-6) and the rules that follow from it (ADS-8, ADS-9, ADS-10, ADS-11). No screen has a separate layout for ads. Log's note icon and routine subtitle are the same in both.
- **LOOK-3.** Screens 75, 76, 79, 80, 81 and 85 show the with-ads look. Other screens follow the same slot rule without their own boards.
- **LOOK-4.** Testers and the owner switch the looks with the Remove ads switch in the menu (RM-2). There is no separate debug switch for ads. Widget tests cover Log, Home, Exercises, Settings and the menu at 390 dp with ads on and off.

## K. Closed test: owner tasks and draft Play Console answers

These are not app work. They are listed so the first upload does not stall. Nothing here is legal advice.

- **Create the app** in Play Console with the name and id above and choose Play App Signing. Upload the app bundle from REL-6 to a closed testing track. A new personal account needs at least 12 testers opted in for 14 continuous days before production access, so recruit about 15 and ask them to use the app on several days.
- **Privacy policy:** host `PRIVACY_POLICY.md` and enter its URL in Play Console and keep the About link (PRIV-1). Replace the placeholders first.
- **Ads declaration (PROPOSED):** answer **yes**, because the build shows banner placeholders labelled as ads. Misrepresenting ads can lead to suspension, so when in doubt, say yes.
- **Data safety:** no data collected or shared, because the app has no network use and no ads software.
- **Target audience and content rating:** not directed at children. **PROPOSED:** 13 and over, matching the policy text. The questionnaire for a fitness tracker with no user-generated content.
- **Developer information:** Google may ask whether you are a "trader" under EU rules, which can publish your contact details on the listing, and the Impressum question in PRIV-3 is related. These are legal questions for the owner. Decide them before publishing beyond the closed test.

## L. Light mode

- **LIGHT-2.** No light wireframes exist. Follow D26 and LIGHT-1: lime only for fills with dark text on them, `accentText` for lines and marks. New marks this sprint: the perfect ring, sparkles and star, the note dot, the filter icon on an unselected picker, the switch track when on. The separator line and label use the divider and muted tokens. The ad creative is not themed.
