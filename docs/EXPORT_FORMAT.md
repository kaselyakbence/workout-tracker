# Backup file format, version 3

**This file is meant to replace `docs/EXPORT_FORMAT.md`** (which holds `EXPORT_FORMAT_V2.md`'s content after sprint 2). The owner copies it over; the agent does not edit the format document.

Why version 3: cardio has a new shape (fields and one set of values per session instead of the unused sprint 2 intervals) and routine completions are new. The app **exports version 3** and **imports versions 1, 2 and 3**.

General rules (unchanged): UTF-8 JSON; weights in kilograms, lengths in centimetres, distances in metres, speeds in km/h for preset cardio fields (custom field values as typed); instants as ISO 8601 with a numeric offset; **drafts and active routine runs are never exported**.

## Version 8 (sprint 9, phase Z1)

The app **exports version 8** and **imports versions 1 to 8**. Version 8 is version 7 plus:

- **routineCompletions:** `rating`, null or a whole number from 1 to 5 (RATE-5; null is unrated, 0 is refused), and `note`, null or text (trimmed; blank reads as null). Both optional; absent reads as null.

An import never changes a completion that is already on the phone (matched by id): a rating is neither cleared nor replaced. Why a new version: a version 7 app would drop the ratings without a word. Files of versions 1 to 7 import with unrated runs. Fixture: `test/fixtures/backup_v8.json`.

## Version 7 (sprint 8, phase Y7)

The app **exports version 7** and **imports versions 1 to 7**. Version 7 is version 6 plus:

- **entries:** `supersetKey`, a string shared by the entries finished together as one superset (SSET-8), or null; absent reads as null.
- **routines:** `linkedWithNext`, a list of exercise ids of the routine, each linked to the exercise after it (SSET-1); never the routine's last exercise. Absent or empty: nothing linked.

Why a new version: a version 6 app would drop the links and the keys. Files of versions 1 to 6 import with nothing linked. Fixture: `test/fixtures/backup_v7.json`.

## Version 6 (sprint 8, phase Y6)

The app **exports version 6** and **imports versions 1 to 6**. Version 6 is version 5 plus:

- **cardioFields:** a custom field has `scope`, `"interval"` or `"session"` (INT-6); a preset's is null (its scope is fixed); null or absent on a custom field reads as `"interval"`.
- **entries (cardio):** `cardioIntervals`, a list in order of `{"durationSeconds": 60, "values": [{"fieldId": "...", "value": 6}]}` (each duration at least 1 second, each field one of the activity's); when the list is not empty its durations must add up to the entry's `durationSeconds`. `cardioValues` holds the whole-session values (all values for a session without intervals). An empty or absent list is a session without intervals (INT-12: read as one interval).

Why a new version: a version 5 app would ignore the intervals and lose the per-interval values. Files of versions 1 to 5 import as before (custom fields per interval, sessions without intervals). Fixture: `test/fixtures/backup_v6.json`.

## Version 5 (sprint 8, phase Y4)

The app **exports version 5** and **imports versions 1 to 5**. Version 5 is version 4 plus:

- **exercises:** `type` may be **`timed`** (Count = Time, TIME-1 (sprint 8)); `useWeight` (true or false; never true for `cardio`; absent means the type's old meaning: true for `repsWeight`, else false); `timeGoalSeconds` (null, or 0 to 3599 for a `timed` exercise only; 0 = no target).
- **entries.sets:** a set of a `timed` exercise is `{"durationSeconds": 45, "weightKg": 10}` (1 to 3599 seconds, `weightKg` null or a weight, **no `reps`**); a set of a Reps exercise must not have `durationSeconds`. Since Use weight can change (TIME-3), a Reps set may have a weight or none whatever the type.

Why a new version: a version 4 app would refuse the type `timed` and sets without reps. Files of versions 1 to 4 import as before: Use weight by type, no goal, and the old weight rules per type (a weight required on `repsWeight`, refused on `repsOnly`). Fixture: `test/fixtures/backup_v5.json`.

## Version 4 (sprint 8, phase Y2)

The app **exports version 4** and **imports versions 1 to 4**. Version 4 is version 3 plus:

- **entries:** `runId` (null or a UUID): the routine run the session belongs to (HOME-1 (sprint 8)). Optional; absent means null.
- **routineCompletions:** `runId` (null or a UUID): the finished run's id, the same as its sessions'. Optional.
- **exercises:** `restSeconds` is null or **0 to 3599** (0 = no rest, any second; POP-2, POP-4). A version 1 to 3 file still allows only 15 to 600.

Why a new version: a version 3 app would refuse a rest time of 0 or above 600 and would drop the run links without a word. Files of versions 1 to 3 import as before, with no links (they group by time, HOME-5 (sprint 8)); a `runId` in a version 3 file is ignored. Fixture: `test/fixtures/backup_v4.json`.

## What changed from version 2

**exercises:** the sprint 2 `cardioMetrics` field is **removed** (it was always `null`). A cardio exercise (`type: "cardio"`) gets a new array:

```json
"cardioFields": [
  { "id": "…", "kind": "preset", "presetKey": "level",    "name": null, "unit": null, "step": null, "position": 1, "hidden": false },
  { "id": "…", "kind": "preset", "presetKey": "calories", "name": null, "unit": null, "step": null, "position": 2, "hidden": false },
  { "id": "…", "kind": "custom", "presetKey": null, "name": "Floors", "unit": "floors", "step": 1, "position": 3, "hidden": false }
]
```

| Field | Rule |
|---|---|
| `kind` | `preset` or `custom` |
| `presetKey` | one of `distance`, `speed`, `incline`, `level`, `heart`, `calories` for presets; `null` for custom |
| `name` | custom only, 1 to 30 characters, unique within the exercise (case-insensitive); `null` for presets |
| `unit` | custom only, up to 12 characters or `null` |
| `step` | custom only: 0.1, 1, 5 or 10; `null` for presets |
| `position` | integer, display order |
| `hidden` | boolean |

Non-cardio exercises have `cardioFields: []` (or omit it). A cardio exercise (a **cardio activity** in the app) always has `categoryId: null`; a file that gives one a category is invalid.

**entries:** a cardio entry has **no `sets`**. It has:

```json
{ "id": "…", "exerciseId": "…", "performedAt": "2026-10-11T18:05:00+02:00",
  "finishedAt": "2026-10-11T18:30:00+02:00", "notes": null,
  "durationSeconds": 1500,
  "values": [ { "fieldId": "…", "value": 8 }, { "fieldId": "…", "value": 280 }, { "fieldId": "…", "value": 52 } ] }
```

`durationSeconds` is an integer >= 1 (required for cardio entries, absent otherwise). `values` lists only the fields that have a value; each `fieldId` must exist in the exercise's `cardioFields`. Preset values are in canonical units. A strength or reps-only entry keeps `sets` and has neither `durationSeconds` nor `values`.

**routineCompletions** (new top-level array, may be empty):

```json
"routineCompletions": [
  { "id": "…", "routineId": "…or null", "routineName": "Core day",
    "startedAt": "2026-10-12T09:50:00+02:00", "finishedAt": "2026-10-12T10:40:00+02:00" }
]
```

`routineId` may be `null` (the routine was deleted); if it is set and the routine is not in the file or the app, it is stored as `null`. `routineName` is required.

**settings** (informational): unchanged; `distanceUnit` is now meaningful. *(Sprint 4: `weekStart` is `"mon"` or `"sun"`. A U6 build could write `"sat"` before Saturday was cut (D84); like any unknown value it reads as the default. The file stays version 3: the block is informational and ignored on import.)*

**Unchanged:** categories, bodyMeasurements, routines and their rules.

## Import algorithm

1. Parse; wrong `format` or invalid JSON: "This is not a Workout Log backup."
2. `schemaVersion` greater than 3: refuse ("This backup was made by a newer version of the app."). Versions 1, 2 and 3 are accepted. A version 1 or 2 file is read as version 3 with every new field absent. **Version 2 files cannot contain cardio data** (the sprint 2 app never created any); if a version 2 file has `type: "cardio"` exercises or `intervals`, refuse with a clear message rather than guessing.
3. **Validate everything first** (required fields, types, UUID shapes, ranges, referential integrity inside the file, `sets` for non-cardio and `durationSeconds` plus `values` for cardio, `fieldId`s resolve, unique custom names per exercise, cardio exercises have no category). Collect errors; if any, abort showing the first few.
4. **Preview** the counts split into new and already present: exercises, categories, logged exercises (entries), sets, cardio sessions, body measurements, routines, routine completions.
5. **Apply in one transaction**, never updating or deleting existing rows:
   - Items whose `id` exists are skipped.
   - **Merge by name** (as in version 2, D23 and D31): an exercise matching an existing one by name (case-insensitive) **and type** is merged: its entries attach to the existing exercise and the existing exercise's own settings are kept. A match with a different type is imported separately with a `" (2)"` suffix.
   - **Cardio fields on a merged exercise:** incoming values are mapped to the existing exercise's fields by `presetKey`, or by custom name (case-insensitive). A field the existing exercise lacks is **added to it as a hidden field**, so no value is lost.
   - Routine completions: matched by id; `routineId` is remapped through the routine merge map.
   - Imported entries are `finished`.
6. Report "Imported N new items, skipped M that were already there."

Properties that MUST hold and be tested:
- Importing the same file twice is a no-op the second time.
- Export, then import into an empty database, reproduces all data (round trip), including cardio fields (preset and custom, hidden), cardio sessions with their values, routine completions, per-exercise units and rest times, hidden items, routines.
- **Version 1 and version 2 fixtures** (unmodified sprint 1 and sprint 2 exports) import into a v3 database with all data intact.
- A failed import leaves the database unchanged.
- Merging never overwrites an existing exercise's rest time, unit or fields.

## Versioning

- Additive optional fields keep `schemaVersion`; older importers ignore unknown fields.
- Breaking changes bump `schemaVersion` and keep importers for every version the app has exported.
- Keep fixtures in `test/fixtures/`: one real-shaped file per schema version (versions 1, 2, 3 and 4).
