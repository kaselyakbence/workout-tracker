# Decisions, assumptions and open questions

A living document. The agent MUST update it whenever it deviates from the spec, resolves an ambiguity, or finds a gap. Newest entries go at the bottom of each "Log" section with a date and the phase.

## 1. Decided by the owner

| # | Decision |
|---|---|
| D1 | Flutter, Android first, iOS maybe later. |
| D2 | **Local only.** No cloud sync (not even planned for now), no accounts. Backup/restore via a JSON file is the safety net. |
| D3 | Dark mode first; a light theme must exist and apply everywhere. |
| D4 | Weights are stored in kg and displayed in the user's chosen unit (lb or kg). |
| D5 | Timestamps are stored as an instant plus UTC offset. |
| D6 | **Workout grouping:** consecutive finished entries more than 4 hours apart start a new workout. It only affects Home's "last workout" (Calendar is date-based). |
| D7 | Sets are saved only on **Finish exercise**; until then they live as a **draft** (persisted immediately so nothing is lost). Drafts expire automatically after N days (default 3, setting 1 to 14), with the user asked what to do with them via the Home banner and sheet. |
| D8 | **Exercises and categories are hidden, not deleted**; hidden items keep their history and can be restored (Settings > Hidden items). |
| D9 | Entries (sessions) and sets can be edited and deleted from History, with a confirmation dialog for deleting a session. |
| D10 | Steppers change by 1; values can be typed; weights accept up to 2 decimals. |
| D11 | Rest timer starts automatically on "Add set", plays a sound when done, and keeps running in the background. |
| D12 | The volume of an entry is the sum of reps x weight; the top set is the highest weight (ties: more reps). |
| D13 | Import/Export is a **modal**, not a screen. |
| D14 | Own export format (versioned JSON). The old-app migration is a separate one-off script, built later. |
| D15 | The database starts empty. Preset exercises/categories come after the MVP. |
| D16 | Ads (bottom banner) plus a paid "remove ads" purchase are planned for **after** the MVP. |
| D17 | The app will be released publicly. |
| D18 | *(2026-10-12)* **Default weight unit is kg** for every user; no region detection. Replaces assumption A1. |
| D19 | *(2026-10-12)* App display name **"Workout Tracker"** for now, application id `com.example.workouttracker`. The backup `format` id stays `workoutlog-backup` and the file name `workoutlog-backup-…` (EXPORT_FORMAT). |
| D20 | *(2026-10-12)* The wireframe PDF is committed in `docs/`. |
| D21 | *(2026-10-12)* Q8 accepted: steppers start from the draft's last set, else the last finished set, else 0. |
| D22 | *(2026-10-12)* Q9 accepted: future date/times are blocked in Log, Edit session and Weight. |
| D23 | *(2026-10-12)* Q10: on import, **merge exercises and categories by name** (case-insensitive) when that stays simple, instead of creating "Bench Press (2)". Phase 7. *IO-6 updated (D27).* |
| D24 | *(2026-10-12)* Q11 accepted: export `createdAt` with the device's current offset; imported entries get `created_at = finishedAt`. |
| D25 | *(2026-10-13)* GRAPH-6: option A. Each chart point gets at least 16 dp, so dots never overlap; the chart scrolls sooner than "about 30" (about 17 points at 390 dp). PRODUCT_SPEC GRAPH-6 updated. |
| D26 | *(2026-10-13)* In light mode, chart marks and accent outlines use `accentText` (`#4D6B00`); accent fills stay lime. DESIGN_TOKENS updated. |
| D27 | *(2026-10-13)* The owner asked the agent to apply the agreed wording: PRODUCT_SPEC UNIT-2 (default kg, D18), IO-6 (merge by name, D23), GRAPH-6 (D25), and the `log` profile's stepper value in WIREFRAME_SAMPLE_DATA (6, per D21). |

## 2. Assumptions made by the spec author (please confirm)

| # | Assumption | Spec rule |
|---|---|---|
| A1 | ~~Default weight unit follows the device region.~~ **Superseded by D18: default is kg.** | UNIT-2 |
| A2 | Length measurements follow the weight unit (cm with kg, inches with lb). | UNIT-8 |
| A3 | Initial stepper values on the Log screen come from the last set of the exercise's last finished entry, else 0. | LOG-3 |
| A4 | With several drafts, the Home banner shows the one that expires soonest, with "+k more". | DRAFT-5 |
| A5 | Hiding a category keeps the exercises' category link; restoring the category re-links them. (This replaces an earlier statement in chat that restoring would not re-assign.) | EX-11 |
| A6 | Exercise and category names are unique case-insensitively across hidden items too. | EX-2, EX-10 |
| A7 | Exercise types in the MVP are "Reps & weight" and "Reps only" (as in the wireframe). Time/distance/cardio types come later. | EX-1 |
| A8 | Weight is required for a body measurement; body fat and the extras are optional. Extras: Muscle mass %, Water %, Waist, Chest, Custom (name + unit). | BODY-2, BODY-3 |
| A9 | The theme default is Dark (not System). | SET-1 |
| A10 | The calendar offers months from the first entry through the current month + 3. | CAL-1 |
| A11 | The Home share button shares a plain-text summary. | HOME-5 |
| A12 | Discarding a draft needs a confirmation dialog (the wireframe sheet has none). | DRAFT-6 |
| A13 | App is locked to portrait for the MVP. | CLAUDE.md |
| A14 | Future date/times cannot be chosen when logging. | TIME-5 |

## 3. Not wireframed

Implement minimally, matching neighbouring screens, and note what you built here.

- Date and time pickers (use the platform pickers, themed).
- File picker and "save as" UI (system UI).
- Notification permission prompt and the "background alerts are off" hint.
- Snackbars / toasts after save, import, restore.
- Inline validation errors for invalid numbers and duplicate names.
- Unsaved-changes prompt when closing Edit session.
- Draft Discard confirmation.
- Editing and deleting a **body measurement** (BODY-6): tap a history card, open the Log form in edit mode with a Delete action behind a confirmation.
- Routines: drawer item is disabled with a "Soon" tag; no screen. *(Built in Phase 0, under a "LATER" label as drawn.)*
- App name, launch icon, splash screen.
- Behaviour when the database fails to open.

## 4. Open questions for the owner

| # | Question | Needed by |
|---|---|---|
| Q1 | Final app name, application id (package), launch icon. For now "Workout Tracker" / `com.example.workouttracker` (D19). | Phase 9 |
| Q2 | Ads: which SDK (later), and whether the remove-ads purchase is a one-off or a subscription. | post-MVP |
| Q3 | Privacy policy hosting (a public URL is required for the Play Store). | Phase 9 |
| Q4 | Play Store: confirm current testing requirements for new developer accounts before planning a release date. | before release |
| Q5 | Is the owner's historic **body weight** in kg or lb? (The old app labelled it lb.) Only matters for the later migration script. | migration |
| Q6 | Backup reminders ("export every N weeks")? Valuable because there is no cloud copy. | post-MVP |
| Q7 | ~~UNIT-2 region-derived default.~~ **Resolved by D18 (kg).** | – |
| Q8 | ~~LOG-3 + LOG-8: when a draft exists, where do the steppers start?~~ **Resolved by D21.** | – |
| Q9 | ~~TIME-5 says "when logging".~~ **Resolved by D22.** | – |
| Q10 | ~~IO-6: restoring a backup into a reinstall where the user already re-created "Bench Press" by hand yields "Bench Press (2)" and splits the history.~~ **Resolved by D23.** | – |
| Q11 | ~~EXPORT_FORMAT wants `createdAt` with an offset, but the DB stores `created_at` as UTC ms only.~~ **Resolved by D24.** | – |

## 5. Deviations and findings log (agent fills this in)

| Date | Phase | Rule / doc | What changed and why |
|---|---|---|---|
| 2026-10-12 | 0 | SCREENS.md numbering | The wireframe PDF (`docs/Workout Log – Dark wireframes v2.pdf`) is ordered differently from the `SCREENS.md` artboard numbers (e.g. PDF page 7 is Settings, #7 in SCREENS is Log). Screens are matched by title, not page number. |
| 2026-10-12 | 0 | PRODUCT_SPEC TIMER-9 vs MVP_PLAN | TIMER-9 says the timer spike is in "Phase 7"; MVP_PLAN puts it in Phase 8 (Phase 7 is import/export). Following MVP_PLAN. *Proposal for the owner: fix the phase number in TIMER-9.* |
| 2026-10-12 | 0 | SET-8 vs wireframe | SET-8 lists drawer items flat. The wireframe groups Routines under a "LATER" label and pins Settings at the bottom below a divider. Built per the wireframe (visuals precedence). |
| 2026-10-12 | 0 | DATA_MODEL "Workout" | The 48-hour query window for Home could truncate a workout whose entries chain every <= 4 h for more than 48 h. Phase 1 will widen the window until a > 4 h gap is found (correct and still cheap). |
| 2026-10-12 | 0 | Stack: go_router | Pinned to **17.5.x**, not 18.x. go_router 18 depends on `cupertino_ui`, which on Dart 3.12 forces `intl` 0.20.2 and conflicts with `intl` ^0.20.3. 18.0 only migrates to `material_ui` and raises the minimum SDK; no API change we rely on. Revisit when the Flutter SDK is upgraded. |
| 2026-10-12 | 0 | Stack: icons | `lucide_icons_flutter` 3.x (Lucide 1.x icon set, outline, tree-shaken in release). |
| 2026-10-12 | 0 | Stack: plugins timing | Only the packages needed now and in Phase 1 were added (riverpod, go_router, drift, drift_flutter, path_provider, intl, uuid, lucide). `file_picker`, `share_plus`, `audioplayers` and `flutter_local_notifications` are added in the phases that use them (3, 5, 7, 8), so no unused native plugins ship in between. `path_provider` is added because drift needs a database directory. |
| 2026-10-12 | 0 | Fonts | Manrope ships only as a variable font on Google Fonts. Static 400/500/600/700 instances were cut with `fonttools varLib.instancer`, because Flutter does not reliably map `FontWeight` to a variable `wght` axis. JetBrains Mono 500 is the official static file. OFL texts are in `assets/fonts/`. |
| 2026-10-12 | 0 | DESIGN_TOKENS light accent | Added token **`accentText`**: same as `accent` in dark; **`#4D6B00`** in light (5.3:1 on `raised`, 5.6:1 on `bg`, 6.1:1 on `surface`). The lime accent is 1.2:1 as text on light backgrounds. Used for stat values and accent-coloured text; the fill stays lime. All text tokens are checked for 4.5:1 in a unit test. |
| 2026-10-12 | 0 | Release config | Placeholder application id `com.example.workoutlog` (Q1), label "Workout Log", portrait locked in the manifest and in `main.dart`, version `0.1.0+1`. Release APK verified: no `INTERNET` permission. |
| 2026-10-12 | 0 | Navigation | All routes are nested under `/`, so going to a drawer screen builds [Home, Screen] and Android back returns to Home. Detail screens are pushed. Edit session lives at `/entries/:id/edit`. |
| 2026-10-12 | 0 | Theme toggle | Settings already has the real Theme control; the choice is held in memory until the settings store lands (Phase 1/2). *(Persisted since Phase 1.)* |
| 2026-10-12 | 1 | PRODUCT_SPEC UNIT-2 | **Spec change proposal (owner decision D18):** UNIT-2 should read "Default is `kg`." instead of deriving it from the device region. Implemented as kg; UNIT-2 updated (D27). |
| 2026-10-12 | 1 | Q8–Q11 | No answer yet; implemented/planned per the proposals in section 4 and still listed there. Q8 and Q9 land in Phase 3; Q10 and Q11 in Phase 7. |
| 2026-10-12 | 1 | UNIT-4 / TIME-7 | Weight display uses the **device locale's decimal separator** (`112,5` in Hungarian, `112.5` in English); there's no grouping inside a set weight. Totals use locale grouping. Input accepts both `.` and `,` (UNIT-5). |
| 2026-10-12 | 1 | UNIT-4 rounding | "Half up" means half away from zero; values are snapped to 6 decimals first so float noise (`1.005`) rounds as typed. Every typed value 0–9999 with up to 2 decimals round-trips in kg and lb (tested). |
| 2026-10-12 | 1 | UNIT-5 | Inputs like `88.` and `.5` are accepted; a leading `-` reports "negative"; `1e3` and thousands separators are invalid. As a last line of defence, the repository rejects stored weights above 9999 kg (the 9999 limit itself is checked in the display unit when the user types). |
| 2026-10-12 | 1 | FMT-2 | Singular "1 rep" (spec only shows plurals). |
| 2026-10-12 | 1 | FMT-1 | Months are whole calendar months (Nov 21 → Oct 12 = 10 months). 30+ days that span less than one calendar month show "1 month ago". Future dates show "today". |
| 2026-10-12 | 1 | DRAFT-4/7 | Retention days are fixed 24-hour spans from `createdAt` (not calendar days), so DST does not shift expiry. Purge deletes drafts with `createdAt <= now − N days`. The editable `performedAt` does not affect expiry. |
| 2026-10-12 | 1 | EX-3 | Besides the repository having no way to change the type, a SQLite trigger (`exercises_type_immutable`, created in schema v1) aborts any `UPDATE` of `exercises.type`. |
| 2026-10-12 | 1 | EX-8 | Equal `performedAt` ties are broken by entry id; never-logged exercises sort case-insensitively by name. |
| 2026-10-12 | 1 | HOME-1 / DATA_MODEL | Latest-workout query starts with a 48 h window and doubles it while the earliest loaded entry is within 4 h of an older one (tested with a 5-day chain). |
| 2026-10-12 | 1 | BODY-2/3 (validation) | Body weight must be > 0; body fat and percent extras 0–100; length/custom values 0–9999; a custom measurement needs a name (1–40 chars). Notes are trimmed; empty means none (same for entry notes). |
| 2026-10-12 | 1 | TIME-5 | Not enforced in the repository; the date/time pickers block future values (Phase 3). |
| 2026-10-12 | 1 | Settings | Theme is now persisted (supersedes the Phase 0 in-memory note). `main.dart` reads settings once before the first frame so a saved Light theme doesn't flash dark at launch. Invalid stored values fall back to defaults; rest seconds snap to the 15 s grid. |
| 2026-10-12 | 1 | Seed tool | `lib/data/dev/seed.dart` (`seedDemoData`) writes 100 exercises, 8 categories, 3,000 finished entries (~12,000 sets) and one draft, using generic names; it throws in release builds. A debug-only trigger in Settings follows in Phase 2. Host timings at that size: every main query ≤ 60 ms. |
| 2026-10-12 | 1 | Layering | `core/strings.dart` imports a few pure-Dart domain enums (name/number errors, draft expiry) to build messages. Both layers are Flutter-free, so the CLAUDE.md rule holds. |
| 2026-10-12 | 1 | Stack | `sqlite3` added as a **dev** dependency only (tests catch `SqliteException`); the app gets SQLite through `drift_flutter`. build_runner 2.15 dropped `--delete-conflicting-outputs`; the command is now `dart run build_runner build`. Generated `*.g.dart` files are committed. |
| 2026-10-12 | 2 | Repo hygiene | The owner's handoff (`docs/workout-log-handoff.zip`) had been unpacked partly by hand: the wireframes README had replaced the root README, and CLAUDE.md lost its Gotchas. Fixed: `docs/wireframes/` and `WIREFRAME_SAMPLE_DATA.md` added; project README restored; the owner's CLAUDE.md kept with the Gotchas, release check and working build_runner command merged back; the new kickoff prompt replaces the old one; the zip is git-ignored. |
| 2026-10-12 | 2 | Stack: icons | **Lucide removed.** The wireframes draw their own 24-grid outline icons (for example, the barbell logo is not Lucide's dumbbell). `AppIcons` holds the exact path data from the markup, drawn by a small `CustomPainter` with `path_parsing` (flutter.dev, pure Dart, no I/O). `flutter_svg` was rejected because it pulls in `http`. |
| 2026-10-12 | 2 | Type scale | The wireframes use the fonts' natural line height (CSS `normal`). Phase 0 forced 1.3; removed. Named styles now follow the markup sizes (`AppText`). |
| 2026-10-12 | 2 | Phase 0 widgets | Re-measured against the markup: chips are 44 high (not 36), segmented tracks have radius 14 and no border on screens, segments radius 10, inputs radius 14, empty states are centred, drawer metrics adjusted, app-bar gap 8. |
| 2026-10-12 | 2 | Debug tooling | The seeder now lives in `lib/debug/` (CLAUDE.md). `lib/debug/main_debug.dart` is a separate entry point: fixed clock (Mon 12 Oct 2026 17:00, advancing from there), en_GB, an in-memory database seeded with a `WIREFRAME_SAMPLE_DATA.md` profile (`base`, `log`, `graph`, `empty`, plus `perf`). Profile, theme and start route can also be set at launch through the Android `route` extra, so one APK covers every screenshot. The production `main.dart` never imports it; the release build was checked for its strings. Sample times use a built-in Europe/Berlin rule so offsets are right on any host. |
| 2026-10-12 | 2 | Routing | New `initialLocationProvider` (Home in production) with `overridePlatformDefaultLocation`, so the release app always starts at Home. |
| 2026-10-12 | 2 | TIME-7 | Hidden items shows "last logged" with the locale's medium date (`yMMMd`): en_GB gives "2 Feb 2022" against the wireframe's "02 Feb 2022". The locale rule wins. |
| 2026-10-12 | 2 | Settings copy | The theme hint reads "Dark is the default." for Dark and Light, and "Follows your phone setting." for System (both from the wireframe script). The wireframe's Light text "This screen previews it." describes its own preview; in the app the theme applies globally. |
| 2026-10-12 | 2 | Not wireframed | **New category dialog:** wireframe dialog frame, Name field, Cancel/Save, inline errors. **Import / Export row:** a short "arrives in a later build" dialog until Phase 7. **No search match:** "No exercises match." in muted text. **Empty Hidden items sections:** "No hidden exercises." / "No hidden categories.". **Inline name errors:** a red hint under the field with a red border. **Hide category:** no confirmation (none drawn; restore is one tap away). **"+ New" in pickers:** opens the New category dialog and selects the result. |
| 2026-10-12 | 2 | Pickers | New exercise has no "None" chip (as drawn); tapping the selected chip clears it. Edit exercise has the drawn "None" chip. If an exercise's category is hidden, no chip is selected and saving keeps the link (EX-11). |
| 2026-10-12 | 2 | Hidden items | A restored row stays on screen with the muted "Restored" state until the user leaves (as the wireframe script does). Exercise meta shows the category only while that category is visible (EX-11). |
| 2026-10-12 | 2 | Dialog position | Dialogs are vertically centred (about 13 dp lower than the drawn `top: 270`), because their height varies with text and font scale. |
| 2026-10-12 | 2 | Data layer | Every repository stream now uses `watchTables` (no drift `.watch()`), because drift's stream cache leaves a timer behind on cancel, which breaks widget tests. Behaviour is unchanged. |
| 2026-10-12 | 2 | Seed tool trigger | Planned in Phase 1 as a debug-only Settings row; replaced by the separate debug entry point, so no debug UI exists in the production app. |
| 2026-10-12 | 2 | Known gap | The launch screen is still Flutter's default white splash (Phase 9: launch icon and splash). |
| 2026-10-12 | 3 | Q8 / Q9 | No owner answer; implemented as proposed. Q8: steppers start from the draft's last set, else the last finished set, else 0 (`LogRules.initialValues`). Q9: future date/times are blocked by the pickers and clamped to now (with a "Future times can't be chosen." message); Edit session and Weight will reuse the same rule. |
| 2026-10-12 | 3 | WIREFRAME_SAMPLE_DATA (profile `log`) | The doc says the steppers show "8 and 88 (from the last set)", but the draft's last set is 6×88. Following LOG-3 / Q8, the app shows 6. *Corrected in WIREFRAME_SAMPLE_DATA (D27).* |
| 2026-10-12 | 3 | Wireframe 18 vs 7 | The empty Log header (18) has no pencil; the populated Log (7) and SCREENS.md do. The pencil is kept on both (consistency; Edit exercise must stay reachable). |
| 2026-10-12 | 3 | DESIGN_TOKENS | New token **`hairline`** (`#1F2328` from the set-row markup; light `#E4E6E1`, derived). New token **`barControl`** (round controls on bars): dark `raised` as drawn, light `surface`, because light `raised` equals `surfaceDeep` and the play button vanished. |
| 2026-10-12 | 3 | Typography | Every mono style pins `height: 1.32` (CSS `normal`); stepper cards had been 7 dp too tall. *Corrected in the review: the cause was not JetBrains Mono's Windows metrics but line-height inheritance; see the review entry.* |
| 2026-10-12 | 3 | TIMER-1..5 | `RestTimerState` (domain, unit-tested) is purely `endsAt`-based; an app-global Riverpod controller adds one completion `Timer` (sound) and a 250 ms repaint only while the bar is visible. Add set always restarts a full run. Minus/plus never move the time the wrong way at the limits (minus at 0:10 left stays 0:10). The duration follows a new Settings default only while idle and not adjusted. After it ends the timer shows 00:00 until Play (new run) or Reset. |
| 2026-10-12 | 3 | TIMER-6/8 (foreground) | Completion sound: `assets/sounds/rest_done.wav`, three synthesized beeps made for this project (CC0, licence file alongside), played with `audioplayers` 6.8 and `duckOthers` focus so music dips instead of stopping. audioplayers declares no Android permissions (release APK checked). The background notification is Phase 8. |
| 2026-10-12 | 3 | Not wireframed | **Pause icon:** two filled bars matching the play triangle. **Typed stepper input:** tapping the number opens the wireframe dialog frame with a numeric field and inline UNIT-5 errors. **Add set with 0 reps:** snackbar "Enter at least 1 rep." (the wireframe keeps Add set enabled at 0). **Pickers:** Material date/time pickers themed to the tokens. |
| 2026-10-12 | 3 | Pickers / locale | `flutter_localizations` can't be added yet: on Dart 3.12 it pins `intl` 0.20.2 against our ^0.20.3 (the same conflict that holds go_router at 17). The pickers therefore use Material's built-in English (US) strings and layout: Sunday-first calendar, and a 12-hour dial unless the device is set to 24-hour. App-formatted dates and times follow the locale (`12/10/2026`, `17:00`). Revisit with the Flutter upgrade (Phase 9 locale check). |
| 2026-10-12 | 3 | Notes (DRAFT-2) | Before the draft exists, the note is saved with the first set. Afterwards it is written 400 ms after typing stops, and flushed when the screen closes. |
| 2026-10-12 | 3 | LOG-5 a11y | Each set row is one semantics node ("1, 8 reps × 88 lb") with a separate "Delete set N" action; before this, the texts merged into the delete button's label. |
| 2026-10-12 | 3 | Bug fixed in review | Stepper and Add set handlers read build-time values, so two taps inside one frame counted once and Add set could save stale values. Both now read the current state. Covered by widget tests. |
| 2026-10-12 | 3 | Build | `android/gradle.properties`: `kotlin.incremental=false`. Kotlin's incremental caches fail when the project (D:) and the pub cache (C:) are on different drives (audioplayers' Kotlin sources). |
| 2026-10-12 | 3 | Debug tooling | New profile `logEmpty` (`empty` plus "Incline Dumbbell Press", the state screen 18 asks to create in the app). Routes `/exercises/@Name/...` open an exercise by name in the debug entry point, because ids are random. |
| 2026-10-12 | Review 1 | Typography | Unset `TextStyle.height` inherited Material 3's 1.43 through `DefaultTextStyle`, which made every text box taller than the markup. Every `AppText` style now pins CSS `normal`: Manrope 1.366, JetBrains Mono 1.32. Settings drifted 3–7 dp before the fix; it is now within 1 dp. Full table: `docs/fidelity/REVIEW_1.md`. |
| 2026-10-12 | Review 1 | Borders (border-box) | The markup's 1 px borders sit inside the box, but Material shape borders take no space, so cards were 2 dp short. `AppSize.border` is added to the padding of `AppCard`, `PillChip`, `AppBottomSheet`, `BottomActionBar` and `AppDialog`. |
| 2026-10-12 | Review 1 | Text fields | Material's outlined decorator adds 4 dp horizontally, so `contentPadding` horizontal is 11 to put text at the drawn 15 dp. The notes field uses 11/13 to stay 48 dp tall. |
| 2026-10-12 | Review 1 | DESIGN_TOKENS placeholder | Placeholders use `muted`, not `mutedDim`: light `mutedDim` on white is 3.98:1. *Proposal for the owner: note it in DESIGN_TOKENS.* |
| 2026-10-12 | Review 1 | Theme bug | Text built directly in a `ListView.builder` callback kept the previous theme's colour after a switch. Such text is now its own widget (Categories footnote). |
| 2026-10-12 | Review 1 | Touch targets | The Week starts on segments (drawn 40 dp) borrow the track padding for a 44 dp hit area; the drawn size is unchanged. Tap targets, labels and contrast are now checked on six screens in both themes (`a11y_guidelines_test`). |
| 2026-10-12 | Review 1 | Layering | EX-8 ordering moved from the drift repository to `domain/exercise_order.dart`. Settings stepper limits moved to `RestTimerLimits.step` / `DraftPolicy.stepRetentionDays`. The drift row class `SetRow` was renamed `WorkoutSetRow` (it clashed with the widget). Categories and Hidden items are now lazy. |
| 2026-10-12 | Review 1 | DRAFT-4 | `purgeExpiredDrafts` is implemented and tested but not called yet; the launch/resume/Home trigger is Phase 5 per MVP_PLAN. Until then, expired drafts stay in the database. |
| 2026-10-12 | Review 1 | Fidelity tooling | `test/fidelity/layout_test.dart` (in the suite) checks element rects against markup values. `test/fidelity/capture_test.dart` (skipped unless `CAPTURE_DIR` is set) renders dark and light PNGs at 390×844 with the real fonts. The debug entry point seeds on a background isolate; seeding on the UI thread had caused ANRs on the emulator. |
| 2026-10-12 | 4 | GRAPH-3 | "The last 3 months" is implemented as **90 days ending today** (`GraphBuilder.defaultRangeDays`), which gives the wireframe's and WIREFRAME_SAMPLE_DATA's 14/07/2026 to 12/10/2026; calendar months would give 12/07. The range and metric reset when the user leaves the Graph tab (not persisted). The To date can't pass today; From can't pass To. |
| 2026-10-12 | 4 | GRAPH-2 axis | Always 5 y ticks (the wireframe's 4 dashed bands) with steps of 1, 2 or 5 × 10ⁿ (minimum 1). Spare steps go below the data first, never below 0, so 88..99 gives 80–100 as drawn. Labels are centred on their gridlines; the wireframe's CSS `space-between` puts 95 and 85 about 3 dp off their lines. The label column widens beyond 28 dp only when labels need it (large volumes). The dot's top edge marks the value, as drawn. |
| 2026-10-12 | 4 | GRAPH-6 | The chart scrolls when a slot would be narrower than **16 dp** (a 14 dp dot plus a gap): about 17 points at 390 dp, not "about 30", because at 30 points the 14 dp dots would overlap. It opens scrolled to the newest end. One constant (`LolliChart.minSlotWidth`) to change. *Owner chose this (D25).* |
| 2026-10-12 | 4 | GRAPH-4/7 (not wireframed) | Best shows the metric in its unit: `99 lb` (max weight, up to 2 decimals), `2,970 lb` (volume, whole number with separators), `10 reps` (reps metrics). Graph values are computed in the display unit, so switching kg/lb redraws immediately. |
| 2026-10-12 | 4 | DESIGN_TOKENS (charts) | Chart dots and stems use `accentText`: the lime in dark mode, as drawn; `#4D6B00` in light mode, where the lime on white is about 1.2:1, under the 3:1 that graphical marks need. *Added to DESIGN_TOKENS (D26).* |
| 2026-10-12 | 4 | Wireframes 8, 9, 19, 20 | They have no pencil (Edit exercise) in the header; SCREENS.md (header for all tabs) and wireframe 7 do. Kept on every tab: it's one shared header, and it matches the Phase 3 decision for 18. |
| 2026-10-12 | 4 | Not wireframed (Edit session) | **Invalid values:** red field outline and the UNIT-5 message under the row (reps 0 → "Enter at least 1 rep."), plus a snackbar "Fix the highlighted values first."; nothing is saved. **No sets (HIST-3):** snackbar "A session needs at least one set. To remove it, use Delete session." **Unsaved changes (HIST-5):** dialog "Discard changes?" with Keep editing / Discard, for the close button and system Back. **+ Add set** copies the last row's values (like the Log steppers keeping values, LOG-3); empty if there are no rows. **Reps-only:** no weight column. **Notes:** the wireframe has no notes field; existing notes are kept unchanged. |
| 2026-10-12 | 4 | UNIT-6/7 (Edit session) | A weight field the user didn't touch keeps its stored kg exactly. Re-parsing the rounded display value would change data entered in the other unit (40 kg → 88.18 lb → 39.997 kg). |
| 2026-10-12 | 4 | HIST-4 | The dialog's date uses the entry header format (`Fri, 21 Nov 2025`, FMT-3), and its set count is the stored session's, not the edited form's. The Delete button is the bold danger variant (wireframe 25). Dialogs stay centred (Phase 2 decision). |
| 2026-10-12 | 4 | MVP_PLAN Phase 4 task 4 | The Exercises list's top set and "last completed" had already been read from finished entries since Phase 2 (`watchSummaries` watches entries and sets). Phase 4 adds widget tests proving edits and deletes show up there immediately. |
| 2026-10-12 | 4 | Bug fixed (Phase 3) | The rest timer bar overflowed on narrow phones with large text (found by the new 360 dp / 1.3× tests). The time now scales down instead. |
| 2026-10-12 | 4 | Accessibility | `IconSquareButton` is now its own semantics node. Inside a list item, its label merged into the item's node: the History card's "Edit session" label covered the whole card. |
| 2026-10-12 | 4 | Layout (CSS content-box) | Stacked set rows are `min-height: 32px` plus a 1 px top border (content-box), so 33 dp each; `StackedSetRow` adds `AppSize.border` to its min height. |
| 2026-10-12 | 4 | Tooling | The emulator now runs entirely from D: (owner request): `ANDROID_AVD_HOME=D:\AndroidAVD` (the AVD pointer `.ini` is copied there) and the emulator's temp files go to `D:\AndroidAVD\tmp`. With the emulator using about 4.8 GB, stop the Gradle daemon after building (`android/gradlew --stop`), or the guest's low-memory killer restarts the app. |
| 2026-10-13 | 5 | DRAFT-4 | Expired drafts are purged on launch and on every resume (`DraftExpiryWatcher` at the app root) and whenever Home loads (`HomeScreen.initState`). The purge reads the retention setting from the store, because at launch the in-memory settings may not have loaded yet; the first build used the default 3 days, and a widget test caught it. The banner also skips drafts that are past expiry but not yet purged, so it never offers one. |
| 2026-10-13 | 5 | DRAFT-5 (multi-draft) | The banner shows the soonest-expiring draft; " · +N more" counts the others. The sheet acts on that draft; afterwards the banner moves to the next one. Other drafts are also reachable from their exercise's Log tab. |
| 2026-10-13 | 5 | Not wireframed (Home) | **Banner on first run:** a draft can exist before anything is finished, so the banner also shows above the first-run content. **First run:** no share button and no "+" (wireframe 15 has neither). **"Add your first exercise"** opens the New exercise sheet over Home and stays there, as the Exercises screen does; Home then offers "Log an exercise". "No exercises" means no visible exercises. **"Import a backup"** opens the shared `showImportExport` placeholder until Phase 7. **Discard confirmation:** "Discard this unfinished exercise?" / "This deletes {exercise} and its {n} sets. This can't be undone.", Cancel / Discard (bold danger), like Delete session. |
| 2026-10-13 | 5 | HOME-2/3 | The day label and date come from the newest entry in the workout (a workout past midnight shows the later day). Tile labels go singular at 1 ("1 exercise", "1 set", "1 rep"). Large values shrink to fit their tile rather than overflow. |
| 2026-10-13 | 5 | HOME-5 | Share text: `Workout · {date}`, the stats line, a blank line, then `{exercise} ({time}): 8 × 88, 8 × 88 lb` per exercise, newest first like the screen (reps-only: `12, 10 reps`). `share_plus` 13.3.1 was added for the system share sheet. Its Android part declares no permissions; its `url_launcher` dependencies are desktop and web only. The release APK was checked: no `INTERNET`, only AndroidX's app-private `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`. Sharing goes through `ShareService` so tests use a fake. |
| 2026-10-13 | 5 | TIME-7 (sheet dates) | The sheet's dates use the locale's short weekday date: en_GB gives `Sun 11 Oct` / `Wed 14 Oct`, the wireframe `Sun, 11 Oct`. The locale wins, as with `2 Feb 2022`. |
| 2026-10-13 | 5 | DESIGN_TOKENS (banner) | The banner's dashed outline uses `accentText`: lime as drawn in dark mode, `#4D6B00` in light, where lime dashes vanish on white. This matches the chart decision in Phase 4. |
| 2026-10-13 | 5 | LOG-6 | Finish exercise already went to Home (`context.go`); it now lands on the real Home. A widget test checks that the finished entry appears there. |
| 2026-10-13 | 6 | Wireframe 11 | History (all)'s app bar has a "More options" (⋮) button, but no spec gives it actions. It is left out rather than inventing a menu. |
| 2026-10-13 | 6 | Not wireframed (History all) | The default range is the last 7 days through today (`HistoryRange`, 05/10 to 12/10/2026 as drawn). The From/To chips (shared `DateRangeChips`, also used by the exercise Graph) keep `from ≤ to ≤ today`. Entries exist but none in range: "Nothing in this date range" / "Try a wider date range.", without a button. No entries at all: wireframe 21, whose "Log an exercise" opens Exercises. |
| 2026-10-13 | 6 | CAL-1 vs wireframe 22 | With no entries the pills run from the current month (Oct 2026 to Jan 2027) per CAL-1; wireframe 22 also shows Sep 2026. Behaviour follows the spec. With entries, the row opens scrolled so the month before the selected one sits at the left edge, as drawn. The pills are built eagerly (a handful per year) so that scroll works. |
| 2026-10-13 | 6 | Not wireframed (Calendar) | **Selected day** (other than today): 1.5 dp `muted` outline; today keeps its accent outline. Adjacent-month days can be selected too. A day without entries shows a "No workouts" card without a chevron (CAL-4). Weekday headers are the locale's short names cut to two letters (`Mo`…`Su`). Cells grow taller with large text instead of overflowing; at normal size they are exactly 56 dp. The grid keeps showing the previous data while a new month, week start or day loads, instead of blanking. |
| 2026-10-13 | 6 | TIME-7 (month names) | intl's current en_GB data abbreviates September as `Sept` (`Sept 2026`, `28 Sept 2026`); the wireframe writes `Sep`. The locale wins. |
| 2026-10-13 | 6 | DESIGN_TOKENS (D26) | The calendar's dumbbell markers and today's outline use `accentText` (lime in dark mode, olive in light), like the other accent marks and outlines. |
| 2026-10-13 | 6 | Not wireframed (Weight Log) | **Extra measurements:** tapping "+ Muscle mass" etc. adds a labelled field ("Muscle mass (%)", "Waist (in)") with an X to remove it, and hides that chip (one per kind). "+ Custom" can be used several times; each adds Name, Unit and Value fields, and the name is required. Lengths are typed in cm or in and stored in cm (UNIT-8). **Weight required:** "Enter a weight above 0." **Body fat:** shows `–` until set; + from `–` gives 1. **Save entry** switches to History. A new entry starts from the latest weight and body fat (BODY-2); on a fresh install, weight shows a dimmed 0. |
| 2026-10-13 | 6 | BODY-4 vs wireframe 12 | BODY-4 asks for deltas "signed, 1 decimal"; the wireframe shows weight deltas with 1 decimal (`−0.7`) but body fat without (`−2`, `+1`). Implemented as drawn: weights and lengths always 1 decimal; percentages and custom values drop a trailing `.0`. The change tile reads `−2.0 lb` / `−1 pt` (percentage points). *Proposal for the owner: confirm, or ask for 1 decimal everywhere.* |
| 2026-10-13 | 6 | BODY-5 | The Weight graph has no range control in the wireframe, so "change since first entry in range" uses all entries: `Since {first date}` (`Since 24 Feb`). Chips: Weight and Body fat always, then extra metrics that have data. With fewer than two weight entries, the Graph tab shows wireframe 23's "No data" state ("Add your first entry" only when there are no entries). A chosen metric with fewer than two points shows the chart's "No data" with "A trend needs at least two entries." Y labels are right-aligned, as drawn. |
| 2026-10-13 | 6 | GRAPH-2 axis vs wireframe 12 | The two graph wireframes place the spare axis step on opposite sides: 88–99 drawn as 80–100 (spare below), 63.5–65.5 drawn as 63–67 (spare above). One rule serves both graphs (spare steps below first), so weight shows 62–66. The point positions relative to each other are unchanged. |
| 2026-10-13 | 6 | BODY-6 (not wireframed) | Tapping a History card opens "Edit entry": the Log form with Save changes and Delete entry (confirmation: "Delete this entry?" / "This permanently removes the measurements from {date}. This can't be undone."). Untouched values keep their stored numbers exactly. Edit entry has no unsaved-changes prompt (BODY-6 doesn't ask for one). |
| 2026-10-13 | 6 | Shared pieces | `NotesField` moved to shared widgets (Log and Weight). `showNumberEntryDialog` takes a `parse` hook for limits (weight > 0, percent ≤ 100). `DateRangeChips` and `LolliChart(yLabelsRight:)` are shared by the two graphs and History (all). New routes: `Routes.toolsHistoryRange(from, to)` (`?from=yyyy-MM-dd&to=…`, parsed with `LocalDate.tryParse`) and `Routes.editMeasurement(id)`. |

## 6. Feature requests parked for later

Routines; cardio/time/distance types; preset exercise library; backup reminders; ads and remove-ads purchase; iOS build; localisation; widgets; cloud sync (explicitly not planned).
