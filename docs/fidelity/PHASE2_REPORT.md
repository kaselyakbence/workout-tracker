# Phase 2 fidelity comparison

**Setup.** Emulator AVD `WorkoutTracker_390x844`: 1080 × 2340 px at 443 dpi, which is 390 × 845 dp, in the Europe/Berlin timezone. App built from `lib/debug/main_debug.dart`, with the fixed clock at Mon 12 Oct 2026 17:00, en_GB formatting, unit lb, and the seeder profiles from `docs/WIREFRAME_SAMPLE_DATA.md`. Positions were measured on the screenshots (2.769 px per dp) and checked against `docs/fidelity/PHASE2_VALUES.md`.

**Present on every screen, by design.** The Android status bar (24 dp) sits above the 64 dp app bar, and the gesture bar sits at the bottom. The wireframe artboards have neither, so content starts 24 dp lower than on the artboard. Every measurement below is relative to the app's own top edge.

**Reference.** The comparisons use the HTML markup, not the PDF. The PDF is an older render: for example it shows `6 × 88 lb` and a different Exercises order.

| # | Screen / state | Result | Differences remaining (reason) |
|---|---|---|---|
| 2 | Drawer (open) | Match | Panel 303 dp, header at 28, items 52 high with a 4 gap, active item on `raised`, LATER label, Routines with the "Soon" tag, Settings below a divider. The app name reads "Workout Tracker" (owner decision D19). |
| 3 | Exercises | Match | Search at y 68 and 47 high; chips at y 130 and 43 high; rows 72 high with a 10 gap; mono top set; FAB 20 from the right and 28 from the bottom. *Data only:* never-logged exercises are listed below (EX-8), and the chips include "Biceps" because EX-9 lists every visible category alphabetically (the wireframe sample omits it). |
| 4 | New exercise sheet | Match | Handle, title, 52 high field on `bg`, sunken segmented control, 44 high picker chips plus the dashed "+ New", buttons 28 below. The wireframe pre-selects "Chest" as sample state; the app starts with no category. |
| 5 | Categories | Match | Tiles 112 high, 12 gap, name and count within 1–2 dp of the markup, dots button, dashed New tile, footnote. |
| 13 | Settings | Match | All four cards, segmented controls, 64 high training rows, stepper buttons, 60 high data rows with chevrons. The theme hint for Light reads "Dark is the default." The wireframe's "Light is on. This screen previews it." describes the wireframe's own preview, but in the app the theme applies globally. |
| 16 | Exercises (empty) | Match | Centred icon box, title, text and the 56 high button with a plus icon. The block sits about 11 dp higher because the system insets shorten the body. |
| 17 | Categories (empty) | Match | As for 16. |
| 26 | Edit exercise | Match (after fix) | **Fixed:** the bottom bar now runs to the screen edge (the system inset sits inside it). The locked type box, "None" chip and selected "Chest" chip now match. |
| 26 | Hide confirmation | Match | Dialog size, padding, type and buttons match. It is vertically centred, about 13 dp lower than the wireframe's fixed `top: 270`, because the dialog height varies with text and font scale. |
| 27 | Edit category sheet | Match | Title gap 18, hint, buttons 22 below, divider 22/16, 52 high Hide button, note. |
| 28 | Hidden items | Match (after fix) | **Fixed:** the list showed visible exercises (a query bug, now covered by a test). Dates follow the locale: en_GB gives "2 Feb 2022" where the wireframe shows "02 Feb 2022" (TIME-7). |
| 28 | Hidden items, restored | Match | Muted "Restored" pill and meta; the row keeps its place. |
| – | New category dialog | No wireframe | Uses the wireframe dialog frame, with a field on `bg` and Cancel / Save. |

## Robustness checks (not fidelity targets)

| Check | Result |
|---|---|
| 360 dp, 1.3× text: Settings | **Fixed:** "01:45" wrapped inside its fixed 64 dp box; the value now has a minimum width instead. Labels such as "Unfinished sets" wrap without clipping. |
| 360 dp, 1.3× text: Exercises, New exercise sheet, Categories, Drawer | No overflow. Long names wrap, chips wrap onto more rows, and the drawer still fits. |
| 412 dp: Categories, Hidden items | Layout scales; no issues. |
| Light mode: Settings, Exercises, New exercise sheet, Edit exercise, Hidden items | Legible. Accent-coloured text uses `accentText` (#4D6B00). Selected picker chips have a lime outline plus olive bold text, so the state never depends on colour alone. The light scrim is 0.40. Settings matches the light colours in the wireframe's own preview. |

## Not yet comparable

- The white splash screen with the Flutter logo is the default Android launch theme. The launch icon and splash are Phase 9 work.
