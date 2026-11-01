# Sprint 6 data model notes

Sprint 6 needs **no schema change**. It adds two settings and removes none. The backup stays **v3**. Never edit shipped v1 to v4 definitions.

## 1. Per-install state

Store these in the same settings store as the earlier per-install state (`firstRunDone`, `hintsSeen`, `lastExportAt`, `adsRemoved`, `rewardedCount` and the others).

| Key | Type | Meaning | Default |
|---|---|---|---|
| `themeId` | `cobalt`, `blush` or `forest` | The selected theme (THEME-1) | `cobalt` |
| `modeSetting` | `light`, `dark` or `system` | The Mode (THEME-2). Replaces the old dark/light setting | `system` for a fresh install |
| `iconThemeApplied` | same ids, optional | The launcher icon alias that was last enabled (ICON-4, ICON-5). Used to detect a mismatch after a failed switch | none |

Notes:
- **Migration of the old setting.** **CHECK** its name and values in W0. A stored dark becomes `modeSetting = dark`, a stored light becomes `light`, nothing stored becomes `system`. An upgraded install gets `themeId = cobalt` and keeps its mode. Keep the old key readable for one version, then drop it.
- The mock banner's session height is **not stored**. It lives in memory for the process and is chosen once (ADS-15).
- These keys are **not** part of the backup file. A restore on a new phone starts with Cobalt and System (the first-run flow decides).
- All "now" values come from the injected Clock. Nothing about ads or purchases changes here.

## 2. Palettes

`palettes.json` is the data for the six palettes. The app loads it as constants, not at runtime from a file the user can edit. The roles are in `PALETTES.md`. A test loads the JSON and checks every contrast pair (THEME-5).

## 3. The app icon

- The icon aliases are manifest entries, not data. One per theme, named after the theme id.
- `iconThemeApplied` is compared with `themeId` at startup. If they differ (for example the switch was interrupted), switch again at the next safe moment, never during a screen transition.

## 4. Motion

- All animation durations and curves are constants in one file (ANIM-10). Reduced motion is read once from the system setting and exposed to every animation.
- The perfect streak loops (ANIM-4) hold no state beyond the animation controllers, and dispose them when the sheet closes.

## 5. Tests to write first

- Palette contrast for all six palettes, with the targets in THEME-5, loaded from `palettes.json`.
- Mode migration: dark to Dark, light to Light, none to System. An upgrade gives Cobalt.
- System mode resolves to the phone's brightness, and changes when it changes.
- The first-run step: the default is Cobalt and System, tapping a theme recolours, Skip keeps the defaults.
- The icon alias logic: exactly one alias enabled, the choice follows the theme and never the mode, nothing switches during live preview.
- The mock banner: one height per session across page changes and a simulated resume, and 56 dp in tester builds (ADS-15). The creative at 50, 56 and 90 dp (ADS-16).
- The menu hides the banner while open and restores it on close (ADS-14).
- Finish animation durations, that they stop above the ad strip, and the reduced-motion behaviour (ANIM-1, ANIM-2).
- The perfect streak loop starts on open and is disposed on close (ANIM-4).
- No hard-coded colour in feature code (THEME-3), as a lint or a test.
