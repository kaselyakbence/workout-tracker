# Sprint 4 decisions, assumptions and open questions

IDs are sprint-local (`S4-D1`, ...). In phase U0, merge them into `docs/DECISIONS.md` with the next free `D` numbers and keep this file as the source. The sprint scope is owner decision **S4-D1**.

## 1. Decisions

| ID | Decision | Reason |
|---|---|---|
| S4-D1 | Sprint 4 contains the nine phone-note items (TEST_NOTES 25 to 33, plus 34), the sprint 3 open-question decisions, the static header, the streak pill and sheet, the first-run flow, presets, six hints and the backup reminder. Ads, billing and release items are sprint 5. | Testers (15 on Google Play, closed test) get an app they can pick up cold. Ads change every layout, so they follow once the screens are settled. |
| S4-D2 | Q23: add "Discard changes?" to Edit exercise, Edit routine, Edit weight entry and Edit cardio activity. | The new edge-swipe convention makes accidental loss of an edit easier. |
| S4-D3 | Q28: an expired routine run with finished exercises records a completion, dated the day of the last finished exercise. | The work was done, and Home then matches reality. The day of the last exercise avoids a completion landing on the next day. |
| S4-D4 | Q25 unchanged (routine line on the Finish workout day). Q24 accepted (routine deleted mid-workout continues as "Workout"). | Rare cases, the smallest behaviour wins. |
| S4-D5 | Q22: Reset behaviour unchanged. The label is "Reset to start" when the exercise already has sets. | "Now" would silently move earlier sets. The label should say what it does. |
| S4-D6 | Q26: Statistics y labels on their grid lines, like the exercise graph. | The two charts should behave the same. |
| S4-D7 | Q19 dropped, Q27 closed. | No data to import, no cardio rows from sprint 2 exist. |
| S4-D8 | kg and lb conversions are rounded to one decimal; the stored value is not changed by display rounding. | Gym weights read better, and the round trip must not drift. |
| S4-D9 | Suggestion (FIX-29) comes from the last record's original number and unit. | Consistent with S4-D8: the original is the truth and the display is derived. |
| S4-D10 | The Cardio chip is built in, user categories cannot be named "Cardio", and a category chip hides cardio in the picker. | Avoids an ambiguous chip and keeps cardio out of normal categories. |
| S4-D11 | The swipe loop is Home, Exercises, Cardio, Routines, Tools. Settings and sub-screens are outside it. | The five pages share the header and the + button. |
| S4-D12 | The header (menu button, title, pill) and the + button are static while swiping. Only the title text and the body change. | Feels like one app shell, and a sliding + looks glitchy. |
| S4-D13 | A five-segment page bar under the header replaces five dots. The pill reads "N week streak" with the green flame icon, not an emoji. | Chosen by the owner from three drawn options. The text says "week" without opening the sheet, the icon renders the same on every phone. |
| S4-D14 | The streak moves out of Statistics into a header pill that opens a bottom sheet. The pill is hidden at streak 0. The Home streak banner is dropped. | One place for the streak, and no floating element competing with the later ad strip. |
| S4-D15 | The streak sheet shows the last 12 weeks as dots (trained: accent, missed: gray, this week: outline until trained). Dots are static. The best streak is a number and may lie outside the window. | Owner decision. The Calendar already has details. |
| S4-D16 | Editing a set uses the existing steppers: the pencil loads the set, Add set becomes Save set N with a Cancel. | Reuses the inputs, no new dialog. |
| S4-D17 | The first-run flow is three skippable steps (Welcome, Units, Start). "Replay tutorial" lives in Settings under Help and is kept for testing. | Units matter for testers in several countries. The empty states already explain a lot, so the replay entry may go later. |
| S4-D18 | Presets are packs (Gym basics, Bodyweight, Cardio machines, Routines). Loaded items are ordinary. Names are unique across exercises and cardio, so duplicates are skipped. English only. | Keeps lists uncluttered, safe to load twice, no preset flags to maintain. |
| S4-D19 | Hints are in-screen cards and callouts, shown once. Six hints. The empty Home needs none. | Overlays break when layouts change. |
| S4-D20 | The backup reminder gives the privacy reason, shows after 10 finished exercises or 14 days, repeats when the last export is older than 12 weeks, and "Got it" snoozes it for 4 weeks. Tools and Import / Export show "Last exported". | The app is local-only, so a lost phone loses everything. |
| S4-D21 | Chips are 44 dp, the Type row is removed from Edit cardio activity, the cardio button reads "Finish session" and the Settings hint reads "Used by cardio activities". | Resolves the sprint 3 wireframe and spec conflicts and the cardio wording. |

## 2. Assumptions (log any you change)

- **A1.** The pill and page bar are only on the five swipe pages, not on sub-screens.
- **A2.** The streak sheet has the old Statistics card's content plus the 12 weeks, nothing more.
- **A3.** The first-run flow appears only on a fresh install. An upgraded install keeps `firstRunDone = true` (see `DATA_MODEL_V4.md`).
- **A4.** Region-based defaults for units and week start (RUN-4) are proposed.
- **A5.** One hint per screen visit and the Home order H3, H4, H5, H6 are proposed (HINT-2).
- **A6.** The "Last exported" wording for days and weeks is proposed (BKP-6).
- **A7.** The preset lists in `PRESETS.md` are a draft that the owner has not approved yet. Build the loader against them, but treat the names as changeable data.
- **A8.** Per-install state is not part of the backup file (`DATA_MODEL_V4.md` section 1).

## 3. Open questions for the owner

| ID | Question | Status |
|---|---|---|
| S4-Q1 | Position of the Categories row in Settings: wireframe order (Import / Export, Categories, Hidden items, Load presets) or the old rule CAT-5 (top of Data)? | **Open.** Build the wireframe order and flag it. |
| S4-Q2 | Approve the preset lists (`PRESETS.md`). | Open |
| S4-Q3 | Keep or cut Saturday as a week-start option. | Open (it is in the wireframe) |
| S4-Q4 | After a restore on a new phone, should the first-run flow and hints show again? | Open (see `DATA_MODEL_V4.md`) |
| S4-Q5 | Which one wins when H1 and H2 are both due? | Proposed: H1 first, H2 on the next Log visit |

## 4. Parked (not this sprint)

Ads, rewarded "support the developer" ads, the paid remove-ads version, consent message, a Remove ads entry in Settings, final app name, package id and icon, privacy policy URL, Play listing, translated preset names, personal records and Analysis, light-mode artboards, a "Never exported" wireframe, tappable streak dots.
