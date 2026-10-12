# Phase 4 fidelity report: History, Edit session, Graph

## Setup

- **Emulator:** AVD `WorkoutTracker_390x844` (1080×2340 px at 443 dpi = 390×844 dp), run from `D:\AndroidAVD`.
- **App build:** the debug entry point (`lib/debug/main_debug.dart`) with the fixed clock (Mon 12 Oct 2026 17:00), dark theme and lb.
- **Seeder profiles:**
  - `base`: screens 8 and 25 (Bench Press).
  - `graph`: screen 9 (Bench Press).
  - `logEmpty`: screens 19 and 20 (Incline Dumbbell Press).
- **Comparison:** emulator screenshots side by side with the wireframe PDF pages: 9 (history), 10 (graph), 16 (edit session), 21 (history empty) and 22 (graph empty).
- **Element positions:** checked against the markup in `test/fidelity/layout_test.dart`, which is part of the normal test suite.
- **Light mode:** rendered with `test/fidelity/capture_test.dart`.

## Values used (from the markup)

| Element | Value |
|---|---|
| History card | `surface`, 1 px `line`, radius 18, padding 14/16/8/16, 12 apart, first card 14 below the tabs |
| Card header | date 16/700; time mono 13 `muted`; edit button 44 dp with pencil 18 (margin −8); summary 13 `muted`, +3 |
| Stacked set row | min height 32 + 1 px `hairline` on top; badge 24 (`raised`, 12/700); gap 14; mono 14 |
| History empty | icon box 96 (radius 30), clock 44 at stroke 1.6, title 22/700, text 15 at 1.5, "Log a set" 56 high (no icon), bottom padding 60 |
| Edit session header | name 18/700; date/time chips 44 (time chip 96 wide); column labels 12/700 at 0.08em, 18 above and 6 below |
| Edit session set row | 60 + 1 hairline; badge 24; gap 10; fields 46 high, radius 12, `lineStrong` border on `surface`, mono 17 centred; X 44 with icon 16 `muted` |
| Edit session buttons | "+ Add set": 52 high, 1.5 dashed `lineDashed`, radius 14, 15/600, 10 above. Bottom bar: `surfaceDeep`, radius 22, padding 14/20/22; Save 54; Delete session 52 (`dangerLine` / `dangerText`) |
| Delete dialog | inset 20, padding 20, radius 24, scrim 0.7; title 20/700; body 14 at 1.5; Cancel and Delete 52 (Delete 15/700 danger) |
| Graph controls | metric chips 44 high, radius 22, padding 16 (selected: accent fill, 700; others: `lineStrong`, 400); range chips 44 high, radius 12, mono 14, "to" 14 `muted` |
| Chart card | radius 18, padding 16/16/12/12 (16 when empty), 250 high: plot 226, y labels 28 wide + 8 gap, mono 11, x labels in the bottom 20 |
| Chart drawing | dashed `line` at 0/25/50/75 %, solid `lineStrong` baseline; dot 14, stem 2 at 55 % opacity |
| Stat tiles | radius 16, padding 14, label 12/600 `muted`, value mono 22 (`mutedDim` when empty), 12 apart |

## Per-screen result

| Screen | State | Result | Differences |
|---|---|---|---|
| 8 Exercise history | `base`, dark | Match | Header pencil kept (see DECISIONS). Rows within 1 dp. |
| 19 History empty | `logEmpty`, dark | Match | On the device the block sits about 12 dp higher, because the gesture-bar inset shortens the body. The layout test, without device insets, measures the title at 430 (429.5 drawn). |
| 25 Edit session | `base`, dark | Match | The bottom bar sits above the device's navigation inset (device chrome). |
| 25 Delete dialog | `base`, dark | Match | Vertically centred, not `top: 280` (Phase 2 decision). |
| 9 Exercise graph | `graph`, dark | Match | The 95 and 85 y labels are centred on their gridlines (the wireframe has them about 3 dp off). |
| 20 Graph empty | `logEmpty`, dark | Match | None visible. |
| All of the above | light | Legible | Chart marks were 1.2:1 lime on white; they now use `accentText` (fixed). |

## Measured positions (dp, top / height; `layout_test.dart`, tolerance 1.5; Flutter snaps to whole pixels)

| Screen | Element | Markup | App |
|---|---|---|---|
| 8 | First card | 132 / 245.8 | 132 / 246 |
| 8 | Second card | 389.8 | 390 |
| 9 | "Max weight" chip | 132 / 44 | 132 / 44 |
| 9 | Range chip | 188 / 44 | 188 / 44 |
| 9 | Chart card | 248 / 280 | 248 / 280 |
| 9 | Stat tile | 540 / 79.4 | 540 / 79 |
| 25 | Exercise name | 64 | 64 |
| 25 | Date/time chips | 100.6 / 44 | 101 / 44 |
| 25 | Column labels | 162.6 | 163 |
| 25 | First set row | 185 / 61 | 185 / 61 |
| 25 | "+ Add set" | 500 / 52 | 500 / 52 |
| 25 | Bottom bar | 691 / 153 | 691 / 153 |
| 19 | Title | 429.5 | 430 |
| 19 | "Log a set" | 536.5 / 56 | 536 / 56 |

## Robustness

- **Widths and text scale:** 360 dp and 412 dp, each at 1.0× and 1.3× text, show no overflow on History, Graph (including wide volume labels) and Edit session (`phase4_robustness_test.dart`).
  - These tests found a Phase 3 overflow in the rest timer bar, now fixed.
- **Accessibility:** tap targets, labels and contrast pass in dark and light on History, History empty, Graph, Graph empty and Edit session (`a11y_guidelines_test.dart`).
- **Many points:** 210 points render without errors and scroll horizontally, opening at the newest end.

## Not matched

- **Device chrome:** status bar and gesture-bar inset.
- **Dash rhythm:** painted dashes differ slightly from Chrome's CSS dashes.
