# Sprint 6 plan

Phases are named W0 to W8 (the letter after sprint 5's V). Do them **in order**, one per session (two small ones at most). Every phase ends with `dart format .`, `flutter analyze` and `flutter test` clean, a commit "phase W<N>: <summary>", updated statuses in `docs/TEST_NOTES.md`, and the six-part report.

**Goal.** Fix what the closed test found, add selectable themes (Cobalt, Blush, Forest, each in light and dark mode) with a theme step in the first run and one app icon per theme, and add a set of animations. The ads stay mock. **Out of scope (sprint 7 and `GO_LIVE.md`):** real ads (ads software, consent form, ad unit IDs, permissions), the one-time purchase, Play billing, and the legal and tax steps they need. Log requests in the parked list in `docs/DECISIONS.md`.

| Phase | Title | Rules | TEST_NOTES |
|---|---|---|---|
| W0 | Documents, code checks and owed items (no code) | all | all (added) |
| W1 | Quick fixes (first upload) | FIX-41, FIX-43, FIX-45, FIX-46, FIX-47, FIX-49, RM-6, ADS-14, ADS-15, ADS-16, ADS-17, PRIV-5, PRIV-6, REL-11, REL-12, REL-13 | 41, 43, 45, 46, 47, 49 |
| W2 | Theme foundation, no visual change | THEME-3, THEME-12, LIGHT-3 | |
| W3 | Palettes, Mode and the Settings Appearance card | THEME-1, THEME-2, THEME-4, THEME-5, THEME-6, THEME-7, THEME-8, ANIM-5 | |
| W4 | First-run theme step and the pass over all screens (review after this phase, second upload) | RUN-9, RUN-10, RUN-11, THEME-9, THEME-10, THEME-11, LOOK-5 | |
| W5 | The app icon per theme | ICON-1 to ICON-8, RUN-12 | |
| W6 | Motion foundation and the finish animations | ANIM-10, ANIM-1, ANIM-2, FIX-44 | 44 |
| W7 | The streak sheet and the other animations | ANIM-3, ANIM-4, ANIM-6, ANIM-7, ANIM-8, ANIM-9, FIX-42, FIX-48 | 42, 48 |
| W8 | Closed-test retest, polish and final review (review after this phase, last upload) | FIX-40 (owner recheck) | 40 |

W1 is independent. W2 comes before W3, and W3 before W4. W5 needs W3 (the themes exist) and the owner's icon file (or the placeholder). W6 and W7 need nothing from the themes but are placed after them, so that the animations use the final tokens. The animations are the first thing to cut if the sprint runs long.

**Upload rhythm.** Upload a separate build to the closed test after W1 (the quick fixes), after W4 (the themes) and after W8. A theme regression is then easy to place. Every upload needs a higher build number (REL-11).

## W0. Documents, code checks and owed items (no code changes)

**Work**
1. Merge `docs/sprint6/*` into `docs/PRODUCT_SPEC.md`, `docs/DATA_MODEL.md`, `docs/SCREENS.md`, `docs/DESIGN_TOKENS.md` (replace the lime token set by `PALETTES.md`), `docs/DECISIONS.md` (sprint 6 decisions get the next free `D` numbers), `docs/TEST_NOTES.md` (items 41 to 49 from `TEST_NOTES_ADDITIONS.md`), `docs/WIREFRAME_SAMPLE_DATA.md` (sprint 6 appendix from `SAMPLE_DATA_SPRINT6.md`) and `docs/wireframes/README.md` (screens 87 to 99 and the changed screens). Update `CLAUDE.md`. Keep the meaning identical. `EXPORT_FORMAT.md` stays at v3. Replace `PRIVACY_POLICY.md` and `PRIVACY_POLICY_LIVE.md` with the sprint 6 versions and keep `GO_LIVE.md`.
2. Answer these read-only code checks, each with a recommendation:
   1. How are colours defined today (a theme class, constants, hard-coded hex in widgets)? Count the hard-coded colours in feature code. (THEME-3)
   2. What is the current dark/light setting called, where is it stored and what values does it have? (THEME-2)
   3. How is the ad slot built: where is the banner created, once in the shell or once per page, and where is its height chosen? What happens on a resume? Explain the growing banner in the two screenshots (about 85 dp on Home, about 47 dp on Cardio). (ADS-15, ADS-17)
   4. How is the side menu built, and can the banner be hidden while it is open? (ADS-14)
   5. What is the real app icon: a flat image or adaptive layers, and what do the manifest and launcher entry look like today? (ICON-3, ICON-4)
   6. Which animations exist today, how are they driven, and is there a global reduced-motion check? (ANIM-10)
   7. Which screens use charts, custom painters or images with fixed colours that would not follow a theme? (THEME-9)
   8. Where is "Replay tutorial" built, and can it be debug only? (FIX-47)
3. List anything ambiguous or contradictory in the sprint 6 documents.

**Acceptance:** a list of changes per file, the check findings (the growing banner explained), and no code diff. Stop so the owner can read it. If a check changes the scope, ask first.

## W1. Quick fixes (first upload)

**Work:** FIX-41, FIX-43, FIX-45, FIX-46, FIX-47, FIX-49 with their rules.

**Acceptance**
- The line and text above the ad are gone on every screen except the exercise and cardio logging screens, which keep a plain line. The 24 dp gap stays. The corner badge reads "Sample ad". The + keeps its place (screens 75, 76, 79, 80, 81).
- The menu order is nav items, Remove ads, the line, Settings (screens 85, 86). The banner is hidden while the menu is open, and the menu uses the full height.
- Settings has no Help card in release builds. A debug build still has Replay tutorial.
- The mock banner keeps one height per session (56 dp in tester builds) across ten page changes and a simulated resume. The creative looks right at 50, 56 and 90 dp. The cause of the growth is reported.
- The policy URL is the GitHub Pages constant. About still opens it.
- The version is 0.6.0 with a higher build number, and the permission list is unchanged.

**Device check (owner):** close and reopen the app a few times and watch the ad strip; open the menu; look at Settings. Upload the build to the closed test.

## W2. Theme foundation, no visual change

**Work:** THEME-3, THEME-12, LIGHT-3. Move every colour in feature code to the named roles, with the current look as the only palette (mapped to the roles). No visual change.

**Acceptance**
- No hard-coded colour remains in feature code, except the ad creative placeholder. A test or a lint rule fails on new ones.
- Screenshot tests of the key screens show **no difference** from before the refactor, in dark and light.
- The roles are the ones in `PALETTES.md`, including `primaryText`.

## W3. Palettes, Mode and the Settings Appearance card

**Work:** THEME-1, THEME-2, THEME-4 to THEME-8, ANIM-5.

**Acceptance**
- Six palettes exist as data, equal to `palettes.json`. A test checks every contrast pair in THEME-5 for all six and fails below target.
- Mode has Light, Dark and System. The old setting migrates as specified, and a fresh install is Cobalt plus System. An upgrade becomes Cobalt and keeps its mode.
- Settings has the Appearance card with Theme and Mode. Changing either cross-fades the colours in 220 ms and persists. The status bar and navigation bar icons follow the mode.
- The lime look no longer exists.

**Device check (owner):** switch through all six combinations and restart.

## W4. First-run theme step and the pass over all screens (review after this phase, second upload)

**Work:** RUN-9, RUN-10, RUN-11, THEME-9, THEME-10, THEME-11, LOOK-5. Add the step, and check every screen in every palette.

**Acceptance**
- The first run has four steps with the "Pick your look" step second (screens 87, 88). Tapping a theme or mode recolours the screen at once. Skip keeps Cobalt and System. The progress bar has four segments.
- Every screen, sheet, dialog, the menu, charts, the streak sheet and its perfect state, hints and the page bar use the tokens and look right in all six palettes, with ads on and off. Boards 89 to 94 show Home in each palette.
- Anything that stayed in the old colours is listed and fixed or reported.

**Device check (owner):** a clean install through the whole first run in two themes, then every main screen in each theme.

## W5. The app icon per theme

**Work:** ICON-1 to ICON-8, RUN-12.

**Acceptance**
- The build has three icons (Cobalt, Blush, Forest) as launcher aliases, with exactly one enabled. The icon follows the theme and never the mode (screen 95).
- In the first run the icon changes once at the end. In Settings it changes when the user leaves the theme choice, after the notice (ICON-6). State is saved before the switch.
- The real icon is used if the owner supplied it, otherwise the placeholder glyph. The Play listing icon is one static icon.

**Device check (owner):** switch themes in Settings and see whether the app closes, how long the icon takes to update, and whether a home screen icon survives. Report the launcher and phone.

## W6. Motion foundation and the finish animations

**Work:** ANIM-10, ANIM-1, ANIM-2, FIX-44.

**Acceptance**
- One motion constants file holds the durations and curves. One check handles reduced motion.
- Finishing an exercise runs the 800 ms streak, with a haptic tick, stopping above the ad (screen 97). Finishing the last exercise of a routine runs the bigger version with the check and the routine name (screen 98).
- Reduced motion shows the simpler behaviour. Neither animation blocks input or going back.

**Device check (owner):** finish an exercise and a routine, with and without the reduced-motion setting, and watch the ad strip.

## W7. The streak sheet and the other animations

**Work:** ANIM-3, ANIM-4, ANIM-6, ANIM-7, ANIM-8, ANIM-9, FIX-42, FIX-48.

**Acceptance**
- The perfect streak sheet fills its dots, pulses the ring once, then the sparkles twinkle and drift while it is open, and stop when it closes. Reduced motion shows the still state (screen 99).
- A new set slides in with ticking numbers, switches and segments slide, buttons press in, the title cross-fades, and a deleted row collapses. All use the shared durations.
- A frame-time check on a low-end phone shows no dropped frames in the loops, and loops do not run when the sheet is hidden.

**Device check (owner):** open the perfect streak sheet for a while, then close it, and look at the battery notes if you can.

## W8. Closed-test retest, polish and final review (review after this phase, last upload)

**Work:** retest every finding 41 to 49 on the device, a fidelity pass over every new and changed screen, and any new closed-test findings from #50. FIX-40 gets no code change: the owner reports whether the clumsy swipes recur.

**Acceptance**
- Every item 41 to 49 is marked `fixed` with proof. Any new finding is listed.
- All sprint 6 screens match their wireframes in each palette, at 360 and 412 dp, at font scale 1.3, above a 48 dp bottom inset, and with TalkBack on the new controls (the theme cards, the mode switch, the Remove ads row).
- The final report lists every PROPOSED item that was built and where the app differs from the boards.

## Coverage

Every TEST_NOTES item 40 to 49 and every rule ID in `SPEC_CHANGES.md` appears in a phase above.
