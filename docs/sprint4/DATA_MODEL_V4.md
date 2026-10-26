# Sprint 4 data model notes

Sprint 4 adds mostly **per-install state** and one loader. The preferred outcome is **no schema change** beyond new settings entries. A schema v4 migration is only needed if a CHECK below fails, and then the owner decides before you build it. Never edit shipped v1, v2 or v3 definitions.

## 1. Per-install state (new settings entries)

Store these in the existing settings store (key and value). If settings are typed columns instead, adding columns is an additive migration step: ask the owner before doing it.

| Key | Type | Meaning | Default |
|---|---|---|---|
| `firstRunDone` | bool | The first-run flow ended or was skipped (RUN-7) | false on a fresh install. **True when upgrading an existing install** (so current users never see the flow) |
| `firstLaunchAt` | UTC timestamp | Set once, on first launch of a build that has this key. For an upgrade, set it to the time of the first launch after the upgrade | now |
| `weekStartsOn` | enum | Monday, Sunday or Saturday (STREAK-14, STREAK-15) | from the phone's region; an existing install keeps its current behaviour |
| `hintsSeen` | set of hint ids | `H1` to `H5` that were shown (HINT-1) | empty. For an upgrade, **mark nothing as seen** (existing users get the hints too), except where the condition cannot occur |
| `lastExportAt` | UTC timestamp, nullable | Set when an export completes (BKP-5, BKP-6). Never set by an import | null |
| `backupHintSnoozedUntil` | UTC timestamp, nullable | Set to now + 28 days when "Got it" is pressed on H6 | null |

Notes:
- Weight and distance units already exist in settings (RUN-3 writes them).
- **Not included in the backup file** (proposed): `firstRunDone`, `firstLaunchAt`, `hintsSeen`, `lastExportAt`, `backupHintSnoozedUntil`. They describe this install, not the data. After a restore on a new phone the user sees the first-run flow and hints again unless the code finds a reason to treat a restored database as "not new". Decide and log it.
- "Replay tutorial" (RUN-8) clears `hintsSeen` and `backupHintSnoozedUntil`, and re-opens the flow. It leaves `lastExportAt` alone.
- All "now" values come from the injected Clock.

## 2. Derived values (no storage)

- **Streak and the 12 weeks:** computed from finished sets and cardio sessions with the week boundary from `weekStartsOn` (STREAK-14). Add the window function (this week and the previous 11) next to the existing streak maths in `domain/`.
- **"10 finished exercises" for BKP-2:** count finished exercises in the database.
- **Backup reminder due:** a pure function of `lastExportAt`, `firstLaunchAt`, the finished-exercise count, `backupHintSnoozedUntil` and the Clock (BKP-2, BKP-3, BKP-5).

## 3. CHECK: original measurement (FIX-29)

Weights are stored in kg. FIX-29a needs the number the user originally typed and its unit.
- If the stored kg value keeps full precision and converting back to the original unit and rounding to one decimal reproduces what was typed, no change is needed.
- If it does not (for example the stored value was rounded), the original is not recoverable. Stop and ask the owner. The likely fix is two nullable columns on sets (`entered_value`, `entered_unit`), added in a v4 migration, with existing rows left null (they use the converted kg value).

## 4. Preset loader

- Presets ship as bundled data (`presets.json` is a neutral draft; map it to whatever the app can import).
- Loading is **add-only**. If the existing import can only replace the database, write a separate add-only path that uses the same validation and the same repositories as the UI. Do not call the replace-style import.
- Rules: PRE-3 to PRE-8 in `SPEC_CHANGES.md`. In one transaction: create missing categories, create exercises and cardio activities that do not exist, then create routines that point at the final exercise ids. A failure rolls back everything.
- The loader returns counts (new, skipped, categories created) for the preview and the optional confirmation.
- Cardio activities are created with Duration plus their listed fields, using the existing preset field keys.

## 5. Backup

- The backup stays **v3**. No new fields are required (see section 1).
- A completed export sets `lastExportAt`. Make sure a failed or cancelled export does not.
- Keep the v1, v2 and v3 fixtures and tests.

## 6. Migration tests (only if a migration is added)

- v3 database with data migrates to v4 with all rows intact.
- New columns or settings default correctly.
- A v1, v2 and v3 backup file still imports.

## 7. Tests to write first

- Week-window and streak maths for each week start, including a week boundary and the open this-week state.
- Rounding to one decimal and the round trip (8 kg to lb and back is exactly 8).
- Prefill from the original measurement (FIX-29).
- Reminder thresholds: 10 exercises, 14 days, 84 days, snooze 28 days, export clears.
- Preset loader: skipped duplicates, case-insensitive match, routine pointing at an existing exercise, Routines requiring Gym basics, loading twice, rollback on failure.
- Expired routine run: completion exists and is dated the day of the last finished exercise (RC-1, RC-2).
