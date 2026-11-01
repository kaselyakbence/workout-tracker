# Sprint 6 decisions, assumptions and open questions

IDs are sprint-local (`S6-D1`, ...). In phase W0, merge them into `docs/DECISIONS.md` with the next free `D` numbers and keep this file as the source. The sprint scope is owner decision **S6-D1**.

## 1. Decisions

| ID | Decision | Reason |
|---|---|---|
| S6-D1 | Sprint 6 contains the closed-test findings (41 to 49), selectable themes with light and dark palettes and Mode, a first-run theme step, one app icon per theme, and a set of animations. Real ads and the purchase are sprint 7. | The closed test is running and its findings come first. The legal side of real revenue is not settled. |
| S6-D2 | Three themes: **Cobalt** (the default), **Blush** and **Forest**. Names are by mood and the same for everyone. The original lime look is dropped. There is no free colour picker. | Chosen by the owner from many drawn options. A free picker would allow colours that fail contrast. |
| S6-D3 | The old dark/light choice becomes **Mode**: Light, Dark and System (the default). | The owner's request. System is the standard behaviour on phones. |
| S6-D4 | Each theme has a light and a dark palette (six in all). Values are in `PALETTES.md`. Blush light's muted text was darkened from `#7B6F63` to `#74695E` for contrast. | The palettes were chosen on the canvas. The correction keeps every pair above its target. |
| S6-D5 | Colours come from named roles, including `primaryText` for small text in the primary colour. The sprint 3 rule D26 becomes general. | Light palettes need a deeper colour for text than for fills. |
| S6-D6 | The first run gets a theme step as step 2 of 4, with an instant preview. Cobalt and System are the defaults. | The owner's request, so new users see the look at once. |
| S6-D7 | One app icon per theme, the same in light and dark mode. Each uses the theme's dark-mode primary with the dark glyph. The original icon design is kept. | Mode can change by itself with System, and switching an icon that often is risky. The dark-mode primaries stay visible on most wallpapers. |
| S6-D8 | The icon changes when the theme is confirmed, never during preview and never for Mode. | The first switch may close the app on some phones. |
| S6-D9 | The privacy policy is on GitHub Pages: `https://kaselyakbence.github.io/<repo-name>/privacy`. | The owner's choice. The repository name is a placeholder. |
| S6-D10 | The line above the ad is removed except on the two logging screens, where it is a plain line without text. The "Sample ad" wording is in the corner badge. The 24 dp gap stays. | The owner finds the line unneeded on most screens. The gap keeps controls at a distance from the ad. |
| S6-D11 | The Remove ads row sits right above the line over Settings. The banner is hidden while the menu is open. | The owner's findings from the closed test. |
| S6-D12 | "Replay tutorial" leaves release builds and stays in debug builds. | The empty states already explain a lot. The first run must stay testable. |
| S6-D13 | The mock banner keeps one height per session (56 dp in tester builds), and the creative lays out at any height. The cause of the growth is investigated first. | A real banner does not change height between loads. The change moved the layout under a tester's finger. |
| S6-D14 | Animations: the finish streak (a bigger one for a routine), the perfect streak twinkle and drift, the theme fade, a new set sliding in, switches and buttons, a title cross-fade, and row collapse. Not the streak pill bump. All share one set of rules. | The owner's request for a smoother feel. |
| S6-D15 | Loops run only while visible, nothing animates in the ad strip, and reduced motion is respected everywhere. | Battery, ad policy, and accessibility. |
| S6-D16 | The animations are the first thing cut if the sprint runs long. | They are the most separable part. |
| S6-D17 | Builds are uploaded separately after W1, W4 and W8. | A theme regression should be easy to place. |

## 2. Assumptions (log any you change)

- **A1.** The repository name for the privacy policy page is a placeholder until the owner creates it.
- **A2.** The old dark/light setting is migrated as in THEME-2. Its real name is found in W0.
- **A3.** The icon notice copy (ICON-6) and the monochrome icon layer (ICON-8) are proposed.
- **A4.** The navigation bar colour following `bg` (THEME-6) is proposed.
- **A5.** The numbers in the animations (800 and 1,400 ms, 40 ms, 6 dp, 1.4 to 2.6 s) are proposed and easy to change.
- **A6.** The real app icon replaces the placeholder glyph when the owner supplies the file. Until then screen 95 stands in.

## 3. Open questions for the owner

| ID | Question | Status |
|---|---|---|
| S6-Q1 | The real app icon file (vector or adaptive layers). | Open. Needed for W5, or the placeholder stays. |
| S6-Q2 | The GitHub repository name for the privacy policy, and creating the page. | Open. A placeholder is used. |
| S6-Q3 | The legal situation for real ad revenue (business and tax, Impressum, EU trader status, an AdMob payments profile). It gates sprint 7, not sprint 6. | Open. See `GO_LIVE.md`. |
| S6-Q4 | The build number of the last closed-test upload. | Open. Needed for W1. |
| S6-Q5 | The swipe problem (FIX-40): which page, which direction, what the finger was doing. | Open. |
| S6-Q6 | Final names for the themes (Cobalt, Blush, Forest). | Open. Used as working names. |

## 4. Parked (not this sprint)

Real ads and consent, the one-time purchase, the Remove ads sheet and Restore purchase, Play billing, a Remove ads row in Settings, a theme-aware ad creative, per-mode icons, a free colour picker, the streak pill bump, the swipe tuning (FIX-40), tappable streak dots, store graphics and listing.
