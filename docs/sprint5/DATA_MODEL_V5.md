# Sprint 5 data model notes

Sprint 5 needs **no schema change**. It adds a small amount of per-install state and changes preset data. Never edit shipped v1 to v4 definitions. The backup stays **v3**.

## 1. Per-install state

Store these in the same settings store that holds the sprint 4 state (`firstRunDone`, `hintsSeen`, `lastExportAt`, `backupHintSnoozedUntil`).

| Key | Type | Meaning | Default |
|---|---|---|---|
| `adsRemoved` | bool | The Remove ads switch in the menu (RM-1 to RM-3). Decides "ads allowed" (ADS-1) | false |
| `rewardedCount` | int | Completed sample ads on `rewardedCountDate` (SUP-4) | 0 |
| `rewardedCountDate` | local date, `yyyy-MM-dd` | The local day the count belongs to. When today differs, treat the count as 0 | none |
| `adsDebugScenario` | debug builds only | Forces the mock's load delay, no-fill and banner height (ADS-4) | none |

Notes:
- Mock ads store nothing else. There is no consent state, because there is no ads software.
- These keys are **not** part of the backup file. They describe this install.
- All "now" values come from the injected Clock. The day boundary is the local midnight.
- Nothing about purchases or entitlement is stored in sprint 5. When the purchase arrives it plugs into the same "ads allowed" check.

## 2. Presets

- `presets.json` (this folder) replaces the sprint 4 file. The Bodyweight pack has 7 exercises and each has the type Reps only. Plank is removed (PRE-14, PRE-15).
- **CHECK** how the app represents the Reps only type, and map the `type` field of each preset exercise to it.
- Installs that already loaded the old pack keep their data (PRE-16).
- Counts: 24 gym exercises + 7 bodyweight = 31 exercises, 6 cardio activities, 4 routines, 7 categories.

## 3. Application id change (REL-2)

The id changes to `com.kaselyakbence.workouttracker`. Android treats this as a different app. The two installs have separate databases. The old install's data reaches the new one only through **export and import** (backup v3). Before any build with the new id is installed on the owner's phone, remind the owner to export a backup. Do not add any migration code for this.

## 4. Notes (LOG-1)

The session note stays where it is stored today. Only the way it is entered changes. **CHECK** the current storage in V0. If the note is stored per session, the note editor reads and writes that value. If a session has no note, nothing is stored.

## 5. The ads gateway (ADS-2)

Not data, but the main structure of this sprint. The interface has a banner part (request, a loaded ad with a height and a creative, no-fill) and a rewarded part (request, show, reward earned, closed early). The mock implements it with the delay, no-fill rate and heights in ADS-4, driven by the injected Clock and a seeded random source so tests are deterministic. A real implementation replaces it at go-live without changes to any screen (`GO_LIVE.md`).

## 6. Tests to write first

- Page-bar lit segment for each swipe offset, with the switch at the halfway point (FIX-37).
- Perfect streak detection: 12 of 12 including this week is perfect, 11 of 12 with an open this week is not (FIX-39). Uses the week window from sprint 4.
- `adsRemoved`: persists, flips "ads allowed", hides the slot and the Support row (RM-2).
- Rewarded counter: increments, resets at local midnight, survives a restart, caps at 3 (SUP-4).
- The mock: delay, no-fill rate, the three heights, retry wait, and that nothing leaves the phone (ADS-3, ADS-4).
- The placement list: hidden screens are hidden, every other screen is shown (ADS-12).
- Slot geometry: + offset `28 + 24 + banner height`, and a Finish panel with no bottom padding when the banner shows (ADS-8, ADS-9).
- Preset loader with the new Bodyweight pack: 7 items, Reps only, no Plank, loading twice adds nothing (PRE-15).
