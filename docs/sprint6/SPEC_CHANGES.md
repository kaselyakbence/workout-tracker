# Sprint 6 spec changes (behaviour contract)

Wins over `PRODUCT_SPEC.md` and the sprint 3 to 5 spec files where they conflict. Rule IDs continue the earlier scheme. `TEST_NOTES` 41 to 49 map to `FIX-41` to `FIX-49`. Sizes are dp at 390 dp wide, read from the wireframe markup. Screen numbers are in `SCREENS_SPRINT6.md`. Colour values are in `PALETTES.md` and `palettes.json`.

Marks: **decided** is the default. **CHECK** means the answer depends on the code (phase W0). **PROPOSED** means a suggestion that is not yet agreed: build it as written and list it in the design notes.

**Scope.** Sprint 6 contains the findings from the Google Play closed test, **selectable themes** (Cobalt, Blush, Forest, each in light and dark mode, with Mode renamed from the old dark/light choice), a theme step in the first-run flow, one app icon per theme, and a set of animations. The ads stay **mock**. **Out of scope (sprint 7):** real ads (ads software, consent form, ad unit IDs, permissions), the one-time purchase, Play billing, and the legal and tax steps they need (`GO_LIVE.md`). The lime look is dropped. There is no free colour picker.

## A. Closed-test findings

### FIX-41 The extra line above the ad
- **FIX-41a.** The separator line and its text above the ad are removed on every screen except the two logging screens (the exercise Log and the cardio Log). There the gap holds a plain line with **no text**.
- **FIX-41b.** The 24 dp gap stays on every screen, empty. Controls keep their distance and the + button keeps its place, 28 dp above the gap.
- **FIX-41c.** The words "Sample ad" move into the ad's corner badge. When real ads go live the badge reads "Ad" and the label rule in `GO_LIVE.md` applies.
- **FIX-41d.** This amends ADS-6 and ADS-8. Board 75 and 76 show the line, boards 79 to 81 show the empty gap.

### FIX-42 Perfect streak sparkles move
- **FIX-42.** The sparkles in the perfect streak sheet are no longer still. They twinkle and drift while the sheet is open (ANIM-4). Reduced motion keeps the still state.

### FIX-43 Privacy policy on GitHub Pages
- **FIX-43.** The privacy policy is hosted on GitHub Pages (PRIV-5, PRIV-6).

### FIX-44 Finish animations
- **FIX-44.** Finishing an exercise runs a light streak around the screen edge (ANIM-1). Finishing the last exercise of a routine runs a bigger version (ANIM-2).

### FIX-45 Remove ads above the line
- **FIX-45.** The Remove ads row sits right above the line over Settings (RM-6).

### FIX-46 The banner over the menu
- **FIX-46.** The banner does not show over the side menu: it is hidden while the menu is open (ADS-14).

### FIX-47 Replay tutorial removed
- **FIX-47.** "Replay tutorial" is removed from Settings in release builds, together with its Help card. It stays as a **debug-only** entry so the first run can still be retested. This amends RUN-8.

### FIX-48 More animations
- **FIX-48.** The animations in ANIM-5 to ANIM-9 are added, under the shared rules in ANIM-10. The streak pill does not bump (the owner declined it).

### FIX-49 The mock banner grows
- **FIX-49.** A tester saw the mock banner at two different heights within a minute, after closing and reopening the app. The mock must keep one height for the whole session, and the creative must lay out at any height (ADS-15 to ADS-17). **CHECK** the cause first.

### FIX-40 Swipes feel clumsy sometimes (still parked)
- **FIX-40.** The owner rechecks it during W8. Do not change gesture thresholds.

## B. Themes and Mode

- **THEME-1. Three themes.** **Cobalt** (the default), **Blush** and **Forest**. Names are by mood and the same for everyone. Each has a light and a dark palette, six in all. The lime look is removed.
- **THEME-2. Mode.** The old dark/light setting is renamed **Mode** with three choices: Light, Dark and **System** (the default). System follows the phone. **Migration:** a stored dark becomes Dark, a stored light becomes Light, nothing stored becomes System. An upgraded install gets the Cobalt theme and keeps its mode. **CHECK** the name and values of the current setting.
- **THEME-3. Tokens.** Colours come from named roles only: `bg`, `surface`, `border`, `border2`, `divider`, `track`, `text`, `muted`, `tint`, `primary`, `onPrimary`, `primaryText`. No hex values in feature code. Use `primary` for fills and marks, `onPrimary` for text on a primary fill, and `primaryText` for small text or links in the primary colour.
- **THEME-4. Palettes.** The values are in `PALETTES.md` and `palettes.json`. They win over the boards if the two differ.
- **THEME-5. Contrast.** Text on `bg` and `surface` 4.5:1, `muted` text 4.5:1, `primary` as a mark or line 3:1, `onPrimary` on `primary` 4.5:1, `primaryText` on `bg` and `tint` 4.5:1. An automated test checks all six palettes against these, and fails the build if a pair drops below.
- **THEME-6. Applying.** A theme or mode change applies at once with a 220 ms cross-fade (ANIM-5). The status bar and navigation bar icon brightness follow the mode. **PROPOSED:** the navigation bar colour follows `bg`.
- **THEME-7. Settings.** Settings has an Appearance card at the top with **Theme** (three cards, as in screen 87) and **Mode** (a Light, Dark, System switch). It reuses the first-run components. Not wireframed (see `SCREENS_SPRINT6.md`).
- **THEME-8. Persistence.** `themeId` (`cobalt`, `blush`, `forest`) and `modeSetting` (`light`, `dark`, `system`) are stored on the phone, per install. They are not in the backup file.
- **THEME-9. What is themed.** Every screen, sheet and dialog, the menu, the first-run screens, charts, the streak sheet, the hints, the page bar and the pill. **Not themed:** the mock ad creative and its badge (a neutral placeholder), and the app icon (ICON-1).
- **THEME-10. The perfect streak.** The ring, sparkles and star use `primary` in dark palettes and `primaryText` in light ones (FIX-39d).
- **THEME-11. Both looks.** Themes and ads combine. Home, Log, Exercises, Settings and the menu are tested in all six palettes with ads on and off (LOOK-4 from sprint 5).
- **THEME-12. Generalised rule.** The sprint 3 rule D26 (lime only for fills, a deeper colour for lines) and LIGHT-1 and LIGHT-2 become this: every palette defines `primary`, `onPrimary` and `primaryText`, and screens use the right role. There is no per-colour rule.

## C. First-run theme step

- **RUN-9.** The first-run flow gets a new **step 2 of 4, "Pick your look"**, right after Welcome (screens 87, 88). Units and Start become steps 3 and 4, and the progress bar has four segments.
- **RUN-10.** The step shows the title "Pick your look" and the line "You can change this any time in Settings." Then **THEME**: three cards (Cobalt with a DEFAULT tag, Blush, Forest), each with a split preview (a light half and a dark half) and a mood line ("Clear and cool", "Soft and warm", "Calm and natural"). The selected card has a primary border and a check. Then **MODE**: Light, Dark, System (System selected) and the line "System follows your phone's light or dark setting." Button "Continue".
- **RUN-11.** Tapping a theme or mode recolours the screen at once, so the choice is visible before Continue. Skip keeps Cobalt and System. Welcome (step 1) is shown in Cobalt and System.
- **RUN-12.** The app icon is changed once, **at the end of the first-run flow**, not while the user taps themes (ICON-5).

## D. App icon per theme

- **ICON-1.** One launcher icon per theme (Cobalt, the default, then Blush and Forest). It is the **same in light and dark mode**: the icon never changes with Mode.
- **ICON-2.** Each tile is the theme's **dark-mode** `primary` with its dark `onPrimary` glyph: Cobalt `#6C8CFF`, Blush `#E87FA5`, Forest `#6CAC8C` (screen 95). Cobalt is the default.
- **ICON-3.** The design is the existing app icon recoloured. The owner supplies the file, best as a vector or as adaptive-icon layers. Until then the boards show a placeholder glyph. **CHECK** the real icon's structure (flat or layered) and which parts follow the theme.
- **ICON-4. Method.** Each icon is an alias of the launcher entry, and exactly one alias is enabled. The main activity has no launcher entry of its own. Switching enables the chosen alias and disables the others with the "don't kill the app" flag. Only icons bundled in the build can be used.
- **ICON-5. When it changes.** The icon changes when the **theme** is confirmed, never for a mode change and never during live preview taps. In the first run, it changes once at the end of the flow. In Settings, it changes when the user leaves the Theme choice. The first switch may close the app on some phones, so save all state first.
- **ICON-6. Notice (PROPOSED copy).** Before the first switch in Settings: "Your home screen icon will change to match. The app may close and the icon can take a moment to update." As far as known, on some launchers an icon placed on the home screen can disappear and must be re-added from the app drawer. Put this in the release notes.
- **ICON-7.** The Play Store listing icon stays one static icon (Cobalt). It cannot follow the theme.
- **ICON-8. PROPOSED:** add a monochrome layer to each adaptive icon, so Android 13 and later can recolour it with the wallpaper. That is separate from the themes.

## E. Animations

- **ANIM-1. Finish exercise.** One light streak runs once, clockwise from the top-left, around the content edge in **800 ms** (ease-in-out): a 3 dp core in the primary colour with a soft glow. A short haptic tick at the start. It stops above the ad strip. Reduced motion: a single 200 ms outline flash. It never blocks input or going back (screen 97).
- **ANIM-2. Finish routine.** Finishing the last exercise of a routine: the same streak, thicker (5 dp), two laps, **1,400 ms**, then a soft edge glow and a check that pops in the middle (scale 1.18 to 1.0 over 300 ms) with the routine name ("Push day done"). A double haptic. It also stops above the ad strip. Reduced motion: the check and name fade in, with no streak (screen 98).
- **ANIM-3. Perfect streak, opening.** The dots fill left to right, 40 ms apart, then the ring pulses once (scale 1.00 to 1.06 and back, 300 ms). Once per opening.
- **ANIM-4. Perfect streak, loop.** Each of the seven sparkles twinkles (size and brightness) on its own rhythm of 1.4 to 2.6 s and drifts in a small loop of up to about 6 dp. The loop runs **only while the sheet is open and visible** and stops when it closes. Reduced motion: still (screen 99).
- **ANIM-5. Theme or mode change.** Colours cross-fade in 220 ms.
- **ANIM-6. New set.** The new row slides in from the right in 220 ms and its numbers tick in 150 ms.
- **ANIM-7. Switches, segments, buttons.** The knob and the highlight slide in 150 ms. Buttons press in to 0.97 over 100 ms.
- **ANIM-8. Page title.** A true cross-fade in 220 ms, replacing the fade out then in.
- **ANIM-9. Row delete.** The row collapses in 220 ms.
- **ANIM-10. Rules.** Three standard durations: 150, 220 and 300 ms (the celebrations are longer). Ease-out for things entering, ease-in-out for loops and the streak. All timings are defined once, in a motion constants file. One shared check for reduced motion (the system "remove animations" setting): no motion, or a simple fade. **Nothing animates in the ad strip.** Loops run only while visible. Animations never block input. Use GPU-friendly properties (transform and opacity). **CHECK** smoothness on a low-end phone (screen 96).

## F. Menu and mock ads

- **RM-6. Menu order.** Top to bottom: the navigation items, the **Remove ads** row, the divider line, and **Settings** at the very bottom (screens 85, 86). This amends RM-1.
- **ADS-14. The banner and the menu.** The banner is hidden while the menu is open, and the menu uses the full height. Sheets and dialogs still end above the banner. This amends ADS-10.
- **ADS-15. One height per session.** The mock banner's height is chosen **once per session** and kept. Page changes, refreshes and the app being closed and reopened within the process never change it. Tester builds use a fixed **56 dp**, like a real adaptive banner on this phone. The 50 and 90 dp cases remain debug scenarios only. This amends ADS-4.
- **ADS-16. The creative scales.** The mock creative lays out at any slot height of 50 dp or more: vertically centred, with the "Sample ad" badge not covering the icon.
- **ADS-17. Investigate the growth.** Find out why the height changed after reopening (screenshots: about 85 dp on Home and about 47 dp on Cardio, a minute apart). Check where the height is chosen (per request, per widget build or per session), whether the banner is created once in the shell or once per page, and what a resume does. Report the cause. Add tests: the height is constant across ten page changes and a simulated resume.

## G. Privacy policy location

- **PRIV-5. URL.** The policy URL constant becomes `https://kaselyakbence.github.io/<repo-name>/privacy`, with `<repo-name>` a placeholder until the owner creates the repository. The earlier `kaselyakbence.com/workout-tracker/privacy` is dropped.
- **PRIV-6. Hosting.** A public GitHub repository holds only the policy page, published with GitHub Pages. The text is `PRIVACY_POLICY.md`. The About card (PRIV-1) and, later, Play Console use the same URL. The page must stay public and must name the developer as the Play listing does. Changing the URL later needs a new build.

## H. Release

- **REL-11.** Version **0.6.0**. The build number must be higher than the last uploaded build (the owner states it).
- **REL-12.** The first sprint 6 upload is the build after W1 (the quick fixes), the second after W4 (the themes), the last after W8. Upload them as separate updates to the closed test.
- **REL-13.** The icon aliases need no new permission. The release manifest still adds no permission (REL-7).

## I. Both looks and light mode

- **LOOK-5.** Both looks (sprint 5) still apply: every screen works with and without ads, in every palette. The menu switch flips the ads.
- **LIGHT-3.** See THEME-12.
