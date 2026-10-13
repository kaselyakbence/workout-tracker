# Phase 7 fidelity report: Import / Export modal, rest-timer hint

## Setup

- **Emulator:** `WorkoutTracker_390x844` (390×844 dp), run from `D:\AndroidAVD`.
  - The modal was checked with the screenshot build (fixed clock, `base` profile, dark, lb).
  - Export and import with real files, and the background timer, were checked with the normal build: real clock, real alarms.
- **Comparison:** side by side with wireframe PDF page 15 (Import / Export, idle step).
  - The preview step exists only as a script state in `ImportExport.dc.html`, so it was compared against the markup values and measured in `test/fidelity/layout_test.dart`.
  - Preview counts use the WIREFRAME_SAMPLE_DATA `import` profile's numbers (104 / 8 / 2,545 / 11,294 / 3), stubbed in `test/fidelity/capture_test.dart`.

## Values used (from the markup)

| Element | Value |
|---|---|
| Dialog | inset 20, padding 20, `surface`, 1 px `line`, radius 24, scrim 0.7; title 22/700; close X 44 (icon 20 at stroke 2.2, margin −8) |
| Idle step: sections | EXPORT / IMPORT labels 12/700 at 0.08em (+16 / +20); body 14 at 1.5 `muted` (+6) |
| Idle step: buttons | Export backup primary 52, radius 16, 15/700 (+12); divider 1 px `line` (+22); Choose file… outlined 52, `lineStrong`, 15/600 (+12) |
| Preview: intro and table | intro 13 `muted` (+14); table +12: `bg` fill, 1 px `line`, radius 16, padding 4/16, rows 44 (+ hairline from the 2nd), label 14 `muted`, value mono 15 |
| Preview: note and buttons | note 13 at 1.5 `muted` (+12); Back / Import 52, gap 10 (+16) |

## Per-screen result

| Screen | State | Result | Differences |
|---|---|---|---|
| 24 Import / Export | idle, dark | Match | Vertically centred instead of the drawn `top: 150` (the Phase 2 rule for all dialogs). |
| 24 Import / Export | preview, dark | As markup | When some items are already present a row reads "12 new · 104" (not wireframed). A type clash adds one note line. |
| 24 | error | Not wireframed | Red message under "Choose file…", with up to three problems. |
| 24 | both steps, light | Legible | — |
| 7 Log, timer hint | dark | Not wireframed | One 12 pt `muted` line above the timer row, only while a timer runs with limited background alerts. |

## Measured positions (dp; dialog-relative, tolerance 1.5)

| Step | Element | Markup | App |
|---|---|---|---|
| Idle | Dialog height | 387.8 | 387.8 (within 1.5) |
| Idle | Title | +21 | +21 |
| Idle | Export backup | +143.4 / 52 | +143 / 52 |
| Idle | Choose file… | +314.8 / 52 | +314 / 52 |
| Preview | Dialog height | 468.8 | within 1.5 |
| Preview | Intro line | +65.1 | +65 |
| Preview | Import | +395.8 / 52 | +397 / 52 |

## Robustness

- **Widths and text scale:** at 360 and 412 dp, at 1.0× and 1.3× text, the modal (idle, error and preview steps) and the Log screen with the "may be late" hint show no overflow (`phase7_robustness_test.dart`).
- **Accessibility:** tap targets, labels and contrast pass on the modal (idle and preview) in dark and light (`a11y_guidelines_test.dart`).

## Not matched

- **Dialog position:** centred, an existing decision.
