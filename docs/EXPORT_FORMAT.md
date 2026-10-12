# Backup file format

The app's own, versioned JSON backup. It is the user's only safety net (there is no cloud copy), so it must be reliable, human-inspectable and stable. It is also the **target format of the future old-app migration script** (`OLD_APP_MIGRATION.md`), so keep it exactly as specified.

- File type: UTF-8 JSON, extension `.json`.
- Suggested file name: `workoutlog-backup-YYYYMMDD-HHmm.json`.
- All weights are **kilograms**, all lengths **centimetres**, regardless of the user's display setting.
- All instants are **ISO 8601 with a numeric offset**, e.g. `2026-10-12T09:56:00+02:00`. The offset carries `utc_offset_minutes` (PRODUCT_SPEC TIME-1/2).

## Example

```json
{
  "format": "workoutlog-backup",
  "schemaVersion": 1,
  "exportedAt": "2026-10-12T17:30:00+02:00",
  "app": { "name": "Workout Log", "version": "0.1.0" },
  "settings": {
    "theme": "dark",
    "weightUnit": "lb",
    "restSeconds": 105,
    "draftRetentionDays": 3,
    "weekStart": "mon"
  },
  "categories": [
    { "id": "6f1c0b6e-0a4e-4a0e-9d57-3f1f4b6a0001", "name": "Chest", "hidden": false,
      "createdAt": "2026-09-14T20:00:00+02:00" }
  ],
  "exercises": [
    { "id": "6f1c0b6e-0a4e-4a0e-9d57-3f1f4b6a0101", "name": "Bench Press", "type": "repsWeight",
      "categoryId": "6f1c0b6e-0a4e-4a0e-9d57-3f1f4b6a0001", "hidden": false,
      "createdAt": "2026-09-14T20:00:00+02:00" }
  ],
  "entries": [
    {
      "id": "6f1c0b6e-0a4e-4a0e-9d57-3f1f4b6a0201",
      "exerciseId": "6f1c0b6e-0a4e-4a0e-9d57-3f1f4b6a0101",
      "performedAt": "2025-11-21T11:56:00+01:00",
      "finishedAt": "2025-11-21T11:56:00+01:00",
      "notes": null,
      "sets": [
        { "reps": 8, "weightKg": 39.916 },
        { "reps": 8, "weightKg": 39.916 },
        { "reps": 6, "weightKg": 39.916 }
      ]
    }
  ],
  "bodyMeasurements": [
    {
      "id": "6f1c0b6e-0a4e-4a0e-9d57-3f1f4b6a0301",
      "measuredAt": "2026-03-25T16:45:00+01:00",
      "weightKg": 63.5,
      "bodyFatPercent": 11,
      "notes": null,
      "values": [
        { "kind": "waist_cm", "name": null, "unit": null, "value": 80 }
      ]
    }
  ]
}
```

(The sample numbers are illustrative only.)

## Field rules

**Top level**

| Field | Rule |
|---|---|
| `format` | must equal `"workoutlog-backup"` |
| `schemaVersion` | integer, `1` for now |
| `exportedAt`, `app` | informational |
| `settings` | optional object; on import it is ignored in the MVP (settings are not part of "add data") but exported so a future restore can use it |
| `categories`, `exercises`, `entries`, `bodyMeasurements` | arrays, each may be empty, never missing |

**categories**: `id` (UUID), `name`, `hidden` (bool), `createdAt`.

**exercises**: `id`, `name`, `type` (`repsWeight` | `repsOnly`), `categoryId` (UUID or `null`), `hidden`, `createdAt`.

**entries** (finished entries only; drafts are never exported)
`id`, `exerciseId` (must exist in `exercises`), `performedAt`, `finishedAt`, `notes` (string or null), `sets` (at least 1). A set is `{ reps (int >= 1), weightKg (number >= 0 or null) }`. Set order in the array is the set position. `weightKg` is `null` for `repsOnly`.

**bodyMeasurements**: `id`, `measuredAt`, `weightKg` (required), `bodyFatPercent` (number or null), `notes`, `values[]` of `{ kind, name, unit, value }` where `kind` is one of `muscle_mass_percent`, `water_percent`, `waist_cm`, `chest_cm`, `custom`; `name` and `unit` are used only for `custom`.

Numbers: write `weightKg` and `value` with up to 6 decimal places. Integers stay integers.

## Import algorithm

1. Read and parse; if it is not valid JSON or `format` is wrong, fail with "This is not a Workout Log backup."
2. If `schemaVersion` is greater than the app supports, fail with "This backup was made by a newer version of the app."
3. **Validate everything** before touching the database: required fields, types, UUID shapes, ranges, referential integrity (every `exerciseId` and `categoryId` resolves inside the file), and sets >= 1 per entry. Collect errors; if any, abort and show the first few.
4. **Preview:** for each collection, count items `new` (id not present) vs `existing` (id present, will be skipped). Show the numbers; the user confirms or goes back.
5. **Apply in one transaction:**
   - Insert categories and exercises whose ids are new. If the `name_key` collides with a different existing id, import with a `" (2)"`, `" (3)"`... suffix.
   - Insert entries (with sets) and body measurements whose ids are new, as `finished`.
   - Never update or delete existing rows.
6. Report: "Imported N new items, skipped M that were already there."

Properties that MUST hold (and be tested): importing the same file twice is a no-op the second time; an export followed by an import into an empty database reproduces the same data (round trip); a failed import leaves the database unchanged.

## Versioning

- Additive changes (new optional fields) keep `schemaVersion`; older apps ignore unknown fields.
- Breaking changes bump `schemaVersion` and require an importer for the old version to be kept.
- Keep a small set of fixture files in `test/fixtures/` (one per schema version) for round-trip and migration tests.
