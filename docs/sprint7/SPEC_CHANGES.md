# Sprint 7 spec changes (behaviour contract)

Wins over `PRODUCT_SPEC.md` and the sprint 3 to 6 spec files where they conflict. Rule IDs continue the earlier scheme. `TEST_NOTES` 50 to 57 map to `FIX-50` to `FIX-57`. Sizes are dp at 390 dp wide, read from the wireframe markup. Screen numbers are in `SCREENS_SPRINT7.md`. Colour values are in `PALETTES.md` and `palettes.json`, and they win over any board.

Marks: **decided** is the default. **CHECK** means the answer depends on the code (phase X0). **PROPOSED** means a suggestion that is not yet agreed: build it as written and list it in the design notes.

**Scope.** Sprint 7 contains the fixes found in the closed test and in the owner's use, a compact theme picker, **Neon** (the original look) as a fourth theme, the app icon colour fix, **personal records**, and **streak reminders**. The ads stay mock. **Out of scope (sprint 8):** real ads (ads software, consent form, ad unit IDs, permissions), the one-time purchase, Play billing, and the legal and tax steps they need (`GO_LIVE.md`). Weekly-schedule reminders and milestone badges are not built.

## A. Fixes

### FIX-50 Ads are on by default
- **FIX-50.** A fresh install shows ads: ADS-18.

### FIX-51 The stripe above the ad
- **FIX-51.** The stripe is removed except on screens with a bottom action: ADS-19.

### FIX-52 The rest timer
- **FIX-52.** A new set in the same exercise must not restart a running rest timer: TIMER-1.

### FIX-53 Going back to a finished exercise
- **FIX-53.** In a running routine, a done exercise can be reopened as an unfinished draft: RUN-13 to RUN-17.

### FIX-54 The app icon colours
- **FIX-54.** The built icons use the dark-mode colours of the themes. They must use the light-mode primaries: ICON-9, ICON-10.

### FIX-55 The theme picker in Settings
- **FIX-55.** The Settings Appearance card takes too much space. Replace it with the compact version: THEME-13.

### FIX-56 Neon as a fourth theme
- **FIX-56.** Add the original neon look as a fourth theme: THEME-14 to THEME-16.

### FIX-57 Plank in the Bodyweight pack
- **FIX-57.** Check that Plank is gone from the Bodyweight preset pack, and remove it if it is still there: PRE-17.

### FIX-40 Swipes feel clumsy sometimes (still parked)
- **FIX-40.** The owner rechecks it during X7. Do not change gesture thresholds.

## B. Ads and the timer

- **ADS-18. Ads on by default.** `adsRemoved` is false on a fresh install. The first banner request is made **when the first-run flow ends**, not only at the next app start. Tester builds always fill (the mock's no-fill case is a debug scenario only) and the banner appears within about a second. Installs that already stored a value keep it. **CHECK** whether the stored value was written by the old default or by a user action. If the two cannot be told apart, reset it once to "ads shown" in this version (the switch is free) and say so in the release notes. This amends ADS-4, ADS-7 and RM-2.
- **ADS-19. The slot without the stripe.** The ad sits **directly under the content**, flush with the bottom edge, with **no gap and no line**. The + button sits 28 dp above the ad (its bottom offset is `28 + banner height`, 84 dp for a 56 dp banner). **Screens with an action at the bottom** keep a 24 dp gap above the ad with a plain 1 dp line, with no text. The panel above drops its own bottom padding, so the gap stays 24 dp. These screens are: the exercise Log, the cardio Log, the routine in progress, the weight entry, the Add to routine picker, New exercise, Edit exercise, New cardio activity, Edit routine, Edit session, the Unfinished exercise screen, and Import / Export. **Bottom sheets** keep 24 dp of bottom padding while the banner shows. The placement list gets one flag per screen, "has bottom action", and one place decides. This amends FIX-41, ADS-6, ADS-8 and ADS-9. Boards 75, 76, 79 to 81, 102 and 103 show it.
- **TIMER-1. Do not restart a running timer.** The rest timer starts after a set only when it is at zero or idle. A new set while the timer is **running**, or **paused with time left**, does not touch it, whatever the exercise or its own rest time. Pressing reset or play yourself still works as before. Finish exercise still resets the timer (the earlier rule). Unit tests cover running, paused, zero and idle.

## C. The routine in progress

- **RUN-13. The pencil.** On the routine in progress, a **done** exercise shows a pencil button (44 dp) in place of the chevron (screens 34, 102). Exercises still to do keep Swap and Skip. A skipped exercise keeps Undo.
- **RUN-14. Reopen.** The pencil reopens the finished exercise as an **unfinished draft with its sets** and opens its Log. The card goes back to "in progress", and the progress bar and "N of M done" update. No confirmation is needed, because nothing is lost. **CHECK** how a finished session turns back into a draft in the data model (and that History, the Calendar and the streak, which are derived, recompute).
- **RUN-15. Finishing again.** Finish exercise on a reopened draft plays the finish animation again. The new-record sheet (PR-5) is not shown again for a record that was already announced in this run. Remember announced records in memory for the run (session, record type, value).
- **RUN-16. While reopened.** Its sets do not count, like any draft, until it is finished again. Draft expiry applies as usual.
- **RUN-17. Only during the run.** The pencil exists while the run is active. After Finish workout, a mistake is fixed in History, as before.

## D. Themes, Neon and icons

- **THEME-13. The compact picker.** Settings > Appearance is **one card** (screens 100, 101). It has a **Theme** row (the title, and the selected theme's name at the right) with **four tiles in a row**: each a swatch 44 dp tall showing a light half and a dark half, and the theme name below at 12 sp. The selected tile has a 2 dp ring in `primaryText` and a check badge (18 dp) in `primary` with `onPrimary`. Then a divider, then the **Mode** row with the Light, Dark, System switch (44 dp tall, selected in `primary`), and "Follows your phone" at the right when System is selected. The card is about 245 dp tall. The mood lines are not shown in Settings. Behaviour is as in sprint 6: the screen recolours at once with the 220 ms cross-fade, and the icon changes when the user leaves the Theme choice (ICON-5). This amends THEME-7. The first-run step keeps the larger cards (RUN-10) and now has four.
- **THEME-14. Neon.** The fourth theme is **Neon**, the original look. Order: Cobalt (default), Blush, Forest, Neon. Its dark palette is the original (lime `#C8F25C` on `#0E0F11`). Its light palette is in `PALETTES.md`. The mood line in the first-run step is "Bright and bold" (PROPOSED). The first-run step now lists four cards, and the swatch for Neon uses `#59780A` for its light half's marks.
- **THEME-15. Marks in Neon light.** In Neon light, `primary` is a **fill only**: lime has only 1.2 to 1 on the background. Marks, lines and small text there use `primaryText` (`#59780A`). In general: marks use `primary` when it has 3:1 on the background, and `primaryText` otherwise. The contrast test covers all eight palettes and checks this rule (the page bar, outline dots, the ring, links).
- **THEME-16. Eight palettes.** The tests, the Mode migration and the tokens now cover eight palettes. `themeId` gains the value `neon`. A fresh install is still Cobalt and System.
- **ICON-9. Light-mode primaries.** The icons for Cobalt, Blush and Forest are the light-mode primaries with a **white glyph**: Cobalt `#2457E6`, Blush `#D6336C`, Forest `#1B6B47` (screen 95). The built icons use the dark-mode colours, so this is a fix. Recolour the icon assets already in the repo. The weak case is a very dark wallpaper (Forest about 2.9 to 1, Cobalt about 3.2 to 1), which the owner accepted. The Play listing icon is the Cobalt one.
- **ICON-10. Neon's icon.** Neon keeps the **original icon**: a lime `#C8F25C` tile with a dark glyph, because a white glyph on lime would not read. It is the fourth launcher alias (ICON-4). Rules ICON-1 and ICON-3 to ICON-8 apply to it too.

## E. Presets

- **PRE-17.** Plank is not in the Bodyweight pack (PRE-14). If it is still there, remove it, so the pack has 7 exercises, all Reps only (PRE-15). Installs that already loaded the pack are not changed (PRE-16). **CHECK** and report.

## F. Personal records

- **PR-1. Record types** (per exercise, finished sets only, never drafts): for a **Reps and weight** exercise, **heaviest weight** (the weight and its reps), **best set volume** (reps × weight) and **estimated one-rep max**. For a **Reps only** exercise, **most reps in one set**. Cardio has no records.
- **PR-2. Derived, not stored.** A pure function takes an exercise's finished sets and returns its records and the sets that hold them. No schema change. Edits, deletions and imports stay correct by themselves.
- **PR-3. Comparing.** Compare in **kg**, the stored unit, so display rounding (8 kg reads 17.6 lb) never creates a false record. A tie is not a record. The first-ever session of an exercise is not a record, because nothing was beaten. A back-dated session is compared with all other finished sessions, whatever their dates.
- **PR-4. Estimated one-rep max.** A standard formula (Epley), counting only sets of **12 reps or fewer**. It appears **only in the details sheet** (PR-9) and is never announced as a new record.
- **PR-5. The new-record sheet** (screen 104). When Finish exercise makes a set hold a new **heaviest weight** or **best set volume** (or **most reps**), a sheet appears after the finish animation (and, for the last exercise of a routine, after the routine animation): a trophy in a ring, the title "New record", the exercise and date, and one row per new record with the old value ("was 60 kg × 8") and a chevron. It has **no buttons**: it closes by swiping down, tapping outside or pressing back. Tapping a row opens the details sheet. At most **one sheet per finish**. It does not block navigation: it appears over the screen the app goes to after Finish. It sits above the banner. **PROPOSED:** no setting to switch it off yet.
- **PR-6. The History tab** (screen 105). A compact **Records strip** above the sessions: two columns side by side, "Heaviest" and "Best set volume", each with a trophy, the value and its date (a Reps only exercise shows "Most reps" in one column). It is about 70 dp tall. The set that currently holds a record gets a **RECORD mark** (a 14 dp trophy and the word RECORD, 11 sp bold, in `primaryText`) and its text in `primaryText`. Marks are derived, so they move when a later session beats the record.
- **PR-7. Home** (screen 107). No records card. Set rows in the exercise cards of the latest workout get the same RECORD mark when that set currently holds a record.
- **PR-8. The Records screen** (screen 106, from the Tools tile PR-10). A search field, the chips "All" and "Last 30 days", and one card per exercise that has records, sorted by the newest record: a trophy disc, the name, the best line ("Heaviest 62.5 kg × 8" or "Most reps 12"), the date, and a chevron. A record from the last 7 days gets a NEW tag. Tapping a card opens the details sheet. Hidden exercises are not listed (**PROPOSED**). Empty state (**PROPOSED** copy): "No records yet. Finish an exercise and your bests show up here."
- **PR-9. The details sheet** (screen 109). The exercise name and "Personal records", then one row per record type: **Heaviest weight**, **Best set volume**, **Estimated one-rep max** (with the line "A guide worked out from your best sets of 12 reps or fewer, with a standard formula."), each with its date and "was" value. A Reps only exercise shows **Most reps** only. **No buttons**: each row opens the exercise's History tab at the session that set the record (scrolled to it, with the set highlighted for a moment), and the sheet closes by swiping down, tapping outside or pressing back. The History tab must be able to reach an old session that is not among the most recent ones.
- **PR-10. The Tools tile** (screen 108). Tools has a sixth tile, **Records** ("Personal bests"), between Statistics and History. It fills the empty cell, so the order is Calendar, Weight, Statistics, Records, History, Import / Export.
- **PR-11. Units.** Records are shown in the exercise's own unit (kg or lb), with the same rounding rules as elsewhere.
- **PR-12. Backups.** Nothing is stored for records. After an import they are simply derived again.
- **PR-13. Performance.** Compute per exercise on demand and cache the result until that exercise's sessions change.
- **PR-14. Looks.** The trophy and marks use `primary` in dark palettes and `primaryText` in light ones. The sheets sit above the banner and keep 24 dp of bottom padding. Every control has a TalkBack label (the rows, the marks, the tile).
- **ANIM-11. The record sheet motion.** The sheet slides up in 300 ms, and the trophy pops (scale 1.15 to 1.0, 300 ms), using the shared motion rules (ANIM-10). Reduced motion: a simple fade.

## G. Streak reminders

- **REM-1. One reminder.** Only the **streak saver**. There is no weekly schedule.
- **REM-2. The Settings card** (screens 110, 112). A REMINDERS card (after the Units and training card, **PROPOSED** position) with one row: the title "Streak saver", the line "A reminder 3 days and 1 day before your streak would end, if you haven't trained that week.", and a switch. It is **off by default**. There are no schedule rows, because the times are fixed.
- **REM-3. When.** At **18:00** local time, on the day 3 days before and the day 1 day before the last day of the week. For a week that starts on Monday that is Thursday and Saturday. For a week that starts on Sunday it is Wednesday and Friday. The time is fixed (**PROPOSED**).
- **REM-4. Conditions.** Send only if the user has **no finished workout** (strength or cardio) in the current week **and** the streak counted up to last week is **2 weeks or more**. Training on any day cancels the rest of the week's reminders.
- **REM-5. The texts** (screen 113). The first: "Your N-week streak is at risk" / "No workout yet this week. Train by Sunday to keep it going." The second: "Your streak ends tomorrow night" / "One workout keeps all N weeks. Even a short one counts." N is the real streak, and "Sunday" is the real last day of the user's week. **PROPOSED** copy.
- **REM-6. Channel.** A separate notification channel, "Streak reminders", so the user can mute it in Android. The rest timer keeps its own.
- **REM-7. Permission** (screens 111, 112). Turning the switch on first shows the question "Allow reminders?" ("To remind you before a streak ends, Workout Tracker needs permission to show notifications. You can turn reminders off any time."). **Continue** opens Android's own prompt (Android 13 and later). **Not now** leaves the switch off. If notifications are refused, the switch is disabled and the card says "Notifications are off for Workout Tracker. Turn them on in Android settings to use reminders." with a button "Open Android settings". **CHECK** how the app already handles notification permission for the rest timer, and reuse it.
- **REM-8. No exact alarms.** Do **not** use the exact-alarm permission. Inexact scheduling is fine: a delay of a few minutes does not matter. **CHECK** the notifications package in use.
- **REM-9. Scheduling horizon.** Plan the next 14 days. Re-plan when the app opens, when a workout is finished, when the switch or the week start changes, and when the time zone changes. A phone restart may drop scheduled notifications until the app next opens (**CHECK** whether a restart receiver is already present; add one only if it needs no new permission).
- **REM-10. A pure function** decides what to schedule: (now, week start, last workout date, streak) returns a list of notifications. Unit-test it across time zones, daylight saving changes and both week starts.
- **REM-11. Storage.** A per-install setting `streakReminders` (default false). It is not part of the backup.
- **REM-12. Not built.** The weekly schedule, a reminder time setting, and a Home hint inviting users to turn reminders on.

## H. Privacy and release

- **PRIV-7. The policy's permissions text.** The rest timer already posts notifications, so the policy sentence that the app asks for no special permission may be wrong. **CHECK**, and change section 4 of `PRIVACY_POLICY.md` to name notifications (for the rest timer and the streak reminders) if the app uses them. The owner updates the hosted page. Also update the Data safety answer if needed (no data is collected either way).
- **REL-14. Version.** **0.7.0**. The build number must be higher than the last upload (the owner states it).
- **REL-15. Uploads.** Upload separate builds to the closed test after X1 (the fixes), after X5 (themes, icons and records) and after X7 (the last). The release notes mention: ads on from the first launch, the reminders (and that they ask for notification permission), and, if it applies, that the ads switch was reset once.

## I. Both looks and light mode

- **LOOK-6.** Every screen works with and without ads, in all **eight** palettes (sprint 5's both-looks rule and THEME-11). The sheets and dialogs of this sprint sit above the banner.
- **LIGHT-4.** Neon light follows THEME-15 (marks in `primaryText`). All other palettes follow THEME-12.
