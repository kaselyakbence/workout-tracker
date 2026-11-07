# Sprint 7 plan

Phases are named X0 to X7 (the letter after sprint 6's W). Do them **in order**, one per session (two small ones at most). Every phase ends with `dart format .`, `flutter analyze` and `flutter test` clean, a commit "phase X<N>: <summary>", updated statuses in `docs/TEST_NOTES.md`, and the six-part report.

**Goal.** Fix what the closed test and the owner's use found (ads on by default, no stripe, the timer, reopening a finished exercise, the icon colours, a compact theme picker), add **Neon** as the fourth theme, and add two features: **personal records** and **streak reminders**. The ads stay mock. **Out of scope (sprint 8 and `GO_LIVE.md`):** real ads, the one-time purchase, Play billing, the legal and tax steps, weekly-schedule reminders, and milestone badges. Log requests in the parked list in `docs/DECISIONS.md`.

| Phase | Title | Rules | TEST_NOTES |
|---|---|---|---|
| X0 | Documents, code checks and owed items (no code) | all | all (added) |
| X1 | Quick fixes (first upload) | FIX-50, FIX-51, FIX-52, FIX-55, FIX-57, ADS-18, ADS-19, TIMER-1, THEME-13, PRE-17, REL-14, REL-15 | 50, 51, 52, 55, 57 |
| X2 | Neon and the icon colours | FIX-54, FIX-56, THEME-14, THEME-15, THEME-16, ICON-9, ICON-10, LIGHT-4 | 54, 56 |
| X3 | Reopen a finished exercise | FIX-53, RUN-13, RUN-14, RUN-15, RUN-16, RUN-17 | 53 |
| X4 | Records: the engine, the new-record sheet and the marks | PR-1 to PR-7, PR-11 to PR-14, ANIM-11 | |
| X5 | Records: the Records screen and the details sheet (review after this phase, second upload) | PR-8, PR-9, PR-10 | |
| X6 | Streak reminders | REM-1 to REM-12, PRIV-7 | |
| X7 | Polish, retest and final review (review after this phase, last upload) | LOOK-6, FIX-40 (owner recheck) | 40 |

FIX-40 is parked: no code change, and the owner rechecks it during X7. X1 is independent. X2 needs X1 (the picker). X3 is independent. X5 needs X4. X6 needs nothing from the records but is placed late because it needs the most real-device testing. **No phase is cut:** the owner has time for all eight. If a phase overruns, say so in the report and continue.

**Upload rhythm.** Upload a separate build to the closed test after X1, after X5 and after X7. Every upload needs a higher build number than the last one (REL-14).

## X0. Documents, code checks and owed items (no code changes)

**Work**
1. Merge `docs/sprint7/*` into `docs/PRODUCT_SPEC.md`, `docs/DATA_MODEL.md`, `docs/SCREENS.md`, `docs/DESIGN_TOKENS.md` (replace the six-palette set by `PALETTES.md`), `docs/DECISIONS.md` (sprint 7 decisions get the next free `D` numbers), `docs/TEST_NOTES.md` (items 50 to 57 from `TEST_NOTES_ADDITIONS.md`), `docs/WIREFRAME_SAMPLE_DATA.md` (the sprint 7 appendix from `SAMPLE_DATA_SPRINT7.md`) and `docs/wireframes/README.md` (screens 100 to 113 and the changed screens). Update `CLAUDE.md`. Keep the meaning identical. `EXPORT_FORMAT.md` stays at v3. Replace `PRIVACY_POLICY.md` and `PRIVACY_POLICY_LIVE.md` with the sprint 7 versions and keep `GO_LIVE.md`.
2. Answer these read-only code checks, each with a recommendation:
   1. Where is the Remove ads value stored and what is its default? Is the stored value written by the default or by a user action? When is the first banner requested, and does a fresh install get one before the next launch? (ADS-18)
   2. How are the bottom-action screens built, and where is the placement list? Which screens have a Save or Finish button at the bottom, and are the twelve screens in ADS-19 the right ones? (ADS-19)
   3. How is the rest timer started and who owns its state? (TIMER-1)
   4. How is a finished session stored, and how can one return to a draft? What does that do to History, the Calendar and the streak? (RUN-14)
   5. How are the launcher icon assets and the manifest aliases set up, and which colours do they use today? (ICON-9, ICON-10)
   6. How is the theme data defined today (six palettes)? What needs to change for eight, and is the contrast test generic? (THEME-15, THEME-16)
   7. Is Plank still in the Bodyweight pack? (PRE-17)
   8. How is the exercise History tab built (sessions loaded, scrolling), and can it jump to an old session? (PR-9)
   9. How does the app already handle notifications and their permission (rest timer), which package schedules them, and is there a restart receiver? What does the privacy policy say about permissions? (REM-7 to REM-9, PRIV-7)
3. List anything ambiguous or contradictory in the sprint 7 documents.

**Acceptance:** a list of changes per file, the check findings, and no code diff. Stop so the owner can read it. If a check changes the scope, ask first.

## X1. Quick fixes (first upload)

**Work:** FIX-50, FIX-51, FIX-52, FIX-55, FIX-57 with their rules, and the version.

**Acceptance**
- A fresh install shows the ad strip (SAMPLE AD badge) from the first launch after the first run, with ads on. The Remove ads switch starts off. Tester builds always fill.
- On Home, Exercises, Settings and the other screens, the ad sits directly under the content with no gap and no line. The + sits 28 dp above the ad. The twelve screens in ADS-19 keep a 24 dp gap with a plain line, and their panel has no bottom padding. Bottom sheets keep 24 dp of padding (screens 75, 76, 79 to 81, 102, 103).
- A new set in the same exercise leaves a running or paused rest timer alone. Tests cover running, paused, zero and idle.
- Settings has the compact Appearance card, with the three themes that exist (screens 100, 101).
- Plank is not in the Bodyweight pack.
- The version is 0.7.0 with a higher build number.

**Device check (owner):** open the app fresh and see the ad; log two sets in a row with the timer running; open Settings > Appearance. Upload the build.

## X2. Neon and the icon colours

**Work:** FIX-54, FIX-56 with their rules.

**Acceptance**
- Neon is the fourth theme in Settings and in the first run, in light and dark. Neon dark is the original look. Neon light uses lime only for fills and `primaryText` for marks. The contrast test covers all eight palettes and the mark rule.
- The launcher icons: Cobalt, Blush and Forest are the light-mode primaries with a white glyph, and Neon keeps the original lime icon with a dark glyph (screen 95). Exactly one alias is enabled and it follows the theme, never the mode.

**Device check (owner):** switch through all four themes in both modes on your phone, and check the home screen icon for each.

## X3. Reopen a finished exercise

**Work:** FIX-53 with RUN-13 to RUN-17.

**Acceptance**
- In a routine in progress, a done exercise shows a pencil, and a to-do exercise keeps Swap and Skip (screens 34, 102).
- The pencil reopens the exercise as an unfinished draft with its sets. The card and the progress update. Finishing again plays the animation again, and a record already announced in this run is not announced twice.
- After Finish workout there is no pencil. History, the Calendar and the streak recompute correctly after a reopen and a re-finish.

**Device check (owner):** finish an exercise by mistake in a routine and reopen it; add a set; finish again.

## X4. Records: the engine, the new-record sheet and the marks

**Work:** PR-1 to PR-7, PR-11 to PR-14, ANIM-11.

**Acceptance**
- The records function (pure, in `domain/`) returns the record types for Reps and weight and Reps only exercises, compares in kg, treats ties and the first session as no record, and handles back-dated sessions. Unit tests come first.
- Finishing an exercise that sets a record shows the new-record sheet after the animation, with the old values, no buttons, closing by swipe, tap outside or back, at most once per finish, above the banner (screen 104).
- The History tab has the compact Records strip and the RECORD mark on the current record holder. Home's latest workout shows the same mark (screens 105, 107). No card on Home.
- Reduced motion shows a fade.

**Device check (owner):** log a heavier set than ever and finish; look at History and Home.

## X5. Records: the Records screen and the details sheet (review after this phase, second upload)

**Work:** PR-8, PR-9, PR-10.

**Acceptance**
- Tools has a sixth tile, Records (screen 108). The Records screen has the search, the two chips and one card per exercise, sorted by the newest record, with NEW for the last 7 days and the empty state (screen 106).
- Tapping a card, or a row of the new-record sheet, opens the details sheet with heaviest weight, best set volume and the estimated one-rep max (12 reps or fewer), each with its date and "was" value (screen 109). A Reps only exercise shows Most reps. There are no buttons.
- Each row of the details sheet opens the History tab at the session that set the record, even an old one, and highlights the set.

**Device check (owner):** open Records, a record, and a row of the details sheet.

## X6. Streak reminders

**Work:** REM-1 to REM-12, PRIV-7.

**Acceptance**
- The pure scheduling function is tested across time zones, daylight saving changes and both week starts: 18:00, 3 days and 1 day before the last day of the week, only with no workout this week and a streak of 2 weeks or more.
- Settings has the Reminders card with the Streak saver switch, off by default. Turning it on shows the permission question, then Android's prompt. A refusal disables the switch and shows the explanation and the button to Android settings (screens 110 to 112).
- Notifications use their own channel and the texts in REM-5 with the real streak (screen 113). Training cancels the rest of the week. No exact-alarm permission is used.
- The privacy policy text about permissions is checked and corrected.

**Device check (owner):** turn it on, grant and refuse the permission, and check a notification arrives at the right time (set the clock for a test) and is cancelled by a workout. Test on your phone's battery saver settings.

## X7. Polish, retest and final review (review after this phase, last upload)

**Work:** retest every finding 50 to 57, a fidelity pass over every new and changed screen, and new findings from #58. FIX-40 gets no code change: the owner reports whether the clumsy swipes recur.

**Acceptance**
- Every item 50 to 57 is marked `fixed` with proof. Any new finding is listed.
- All sprint 7 screens match their wireframes in each of the eight palettes, with ads on and off, at 360 and 412 dp, at font scale 1.3, above a 48 dp bottom inset, and with TalkBack on the new controls (the theme tiles, the pencil, the record rows, the reminders switch).
- The final report lists every PROPOSED item that was built and where the app differs from the boards.

## Coverage

Every TEST_NOTES item 40 and 50 to 57, and every rule ID in `SPEC_CHANGES.md`, appears in a phase above.
