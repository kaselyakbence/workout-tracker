# Backup file format, version 2

**This file is meant to replace `docs/EXPORT_FORMAT.md`** (the owner copies it over; the agent does not edit the format document). It also corrects the import rules that were out of date after sprint 1 (merge by name instead of suffixing, D23 and D31).

Why version 2: sprint 2 adds a new exercise type (cardio) with a new entry shape, a rest time and weight unit per exercise, and routines. Version 1 importers cannot interpret a cardio exercise, so this is a **breaking** change and `schemaVersion` becomes **2**. The app **exports version 2** and **imports versions 1 and 2**. A version 2 file opened by a sprint 1 app is refused with its "made by a newer version" message, which is the intended behaviour.

General rules (unchanged from version 1):

- UTF-8 JSON, extension `.json`; suggested name `workoutlog-backup-YYYYMMDD-HHmm.json`.
- Weights in **kilograms**, lengths in **centimetres**, distances in **metres**, speeds in **km/h**, regardless of display settings.
- Instants are **ISO 8601 with a numeric offset** (`2026-10-12T09:56:00+02:00`); the offset carries `utc_offset_minutes`.
- Drafts and active routine runs are **never exported**.

## Example (abridged)

```json
{
  "format": "workoutlog-backup",
  "schemaVersion": 2,
  "exportedAt": "2026-10-20T18:00:00+02:00",
  "app": { "name": "Workout Tracker", "version": "0.2.0" },
  "settings": {
    "theme": "dark", "weightUnit": "kg", "distanceUnit": "km",
    "restSeconds": 105, "autoStartRestTimer": true,
    "draftRetentionDays": 3, "weekStart": "mon"
  },
  "categories": [
    { "id": "…", "name": "Legs", "hidden": false, "createdAt": "2026-09-14T20:00:00+02:00" }
  ],
  "exercises": [
    { "id": "…", "name": "Bench Press", "type": "repsWeight", "categoryId": "…", "hidden": false,
      "createdAt": "2026-09-14T20:00:00+02:00",
      "restSeconds": 120, "weightUnit": "lb", "cardioMetrics": null },
    { "id": "…", "name": "Stairmaster", "type": "cardio", "categoryId": "…", "hidden": false,
      "createdAt": "2026-09-20T18:00:00+02:00",
      "restSeconds": null, "weightUnit": null, "cardioMetrics": ["level", "calories"] }
  ],
  "entries": [
    { "id": "…", "exerciseId": "…(Bench Press)", "performedAt": "2025-11-21T11:56:00+01:00",
      "finishedAt": "2025-11-21T11:56:00+01:00", "notes": null,
      "sets": [ { "reps": 8, "weightKg": 39.916 } ] },
    { "id": "…", "exerciseId": "…(Stairmaster)", "performedAt": "2026-10-11T18:05:00+02:00",
      "finishedAt": "2026-10-11T18:25:00+02:00", "notes": null,
      "intervals": [
        { "durationSeconds": 1200, "distanceM": null, "speedKmh": null, "inclinePercent": null,
          "level": 6, "heartRateBpm": null, "caloriesKcal": 210 },
        { "durationSeconds": 300, "distanceM": null, "speedKmh": null, "inclinePercent": null,
          "level": 8, "heartRateBpm": null, "caloriesKcal": 70 }
      ] }
  ],
  "bodyMeasurements": [ /* unchanged from version 1 */ ],
  "routines": [
    { "id": "…", "name": "Push day", "createdAt": "2026-10-14T10:00:00+02:00",
      "exerciseIds": ["…", "…"] }
  ]
}
```

## What changed from version 1

**exercises** gain three fields, all optional on import (absent means `null`):

| Field | Type | Rule |
|---|---|---|
| `restSeconds` | integer or null | 15 to 600; `null` = use the Settings default |
| `weightUnit` | `"kg"`, `"lb"` or null | `null` = follow Settings; always `null` for cardio |
| `cardioMetrics` | array of strings or null | for `type: "cardio"`: a non-null array with keys from `distance`, `speed`, `incline`, `level`, `heart`, `calories` (may be empty), in catalog order; `null` for other types |

`type` may now be `repsWeight`, `repsOnly` or `cardio`.

**entries**: a strength entry has `sets` (at least 1, as before). A **cardio entry has `intervals` instead of `sets`** (at least 1). An entry never has both. An interval is:

| Field | Type | Rule |
|---|---|---|
| `durationSeconds` | integer | >= 1, required |
| `distanceM` | number or null | >= 0 |
| `speedKmh` | number or null | >= 0 |
| `inclinePercent` | number or null | |
| `level` | number or null | >= 0 |
| `heartRateBpm` | integer or null | >= 0 |
| `caloriesKcal` | number or null | >= 0 |

Interval order in the array is its position. Values for metrics that are not currently tracked are still exported and imported.

**routines** (new top-level array, may be empty, never missing in version 2 files): `id`, `name`, `createdAt`, `exerciseIds` (ordered, each id must exist in `exercises`, no repeats, at least 1).

**settings** (informational, ignored on import in the app today): two new keys, `distanceUnit` (`km`|`mi`) and `autoStartRestTimer` (boolean).

**Unchanged:** categories, bodyMeasurements and their rules.

## Import algorithm

1. Parse; wrong `format` or invalid JSON: "This is not a Workout Log backup."
2. `schemaVersion` greater than 2: refuse ("This backup was made by a newer version of the app."). Versions 1 and 2 are accepted. A version 1 file is read as version 2 with every new field absent (`null`) and no routines.
3. **Validate everything first** (required fields, types, UUID shapes, ranges, referential integrity inside the file, `sets` xor `intervals` matching the exercise type, routine items resolve). Collect errors; if any, abort showing the first few.
4. **Preview** the counts, split into new and already present: exercises, categories, logged exercises (entries), sets, intervals, body measurements, routines. Nothing changes until the user confirms.
5. **Apply in one transaction**, never updating or deleting existing rows:
   - **Ids first:** an item whose `id` already exists is skipped.
   - **Merge by name (current behaviour, D23 and D31, verify against the code before relying on this text):** an exercise whose name matches an existing exercise case-insensitively **and has the same type** is merged into it: the file's entries are attached to the existing exercise; the existing exercise's own fields (category, rest time, unit, metrics) are kept. A name match with a **different type** is imported as a separate exercise with a suffix `" (2)"`, `" (3)"`... Categories merge by name the same way (no type to clash).
   - **Routines:** matched by id; a routine with the same name (case-insensitive) but a different id is imported with a `" (2)"` suffix. Routine items are resolved through the exercise merge map, so a merged exercise keeps its place.
   - Imported entries are `finished`.
6. Report "Imported N new items, skipped M that were already there."

Properties that MUST hold and be tested:
- Importing the same file twice is a no-op the second time.
- Export, then import into an empty database, reproduces all data (a round trip), including cardio intervals, per-exercise units and rest times, hidden items, routines.
- A **version 1 fixture** (an unmodified sprint 1 export) imports into a v2 database with all data intact.
- A failed import leaves the database unchanged.
- Merging by name never overwrites the existing exercise's rest time, unit or metrics.

## Versioning

- Additive optional fields keep `schemaVersion`; older importers ignore unknown fields.
- Breaking changes bump `schemaVersion` and keep importers for all older versions the app has ever exported.
- Keep fixtures in `test/fixtures/`: one real-shaped file per schema version (the version 1 file must stay).
