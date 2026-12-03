# Sprint 8 data model notes

Sprint 8 **probably needs a schema change**, unlike sprint 7. The agent finds out in phase Y0 and **stops to ask the owner before any migration** (never edit shipped schema definitions, keep the old fixtures and tests). The backup stays **additive**: files from earlier versions still import, and a new backup carries the new optional fields. If the backup format version must change, say so in the Y0 report (`EXPORT_FORMAT.md` is changed only after the owner agrees).

The notes below say **what must be stored**, not how. Names are suggestions. **CHECK** marks what depends on the code.

## 1. Per-install state

No new per-install setting is expected. The warning has no switch (WARN-1). **PROPOSED (TIME-13):** the start timestamp of a running hold, so a hold survives the app being killed. It is per install and is not part of the backup.

## 2. Exercises: Count and Use weight (TIME-1, TIME-2)

| Field | Meaning | Default for existing exercises |
|---|---|---|
| Count mode | `reps` or `time`. Fixed at creation | `reps` |
| Use weight | bool. Free to change | true if the exercise has a weight, false for Reps only (**CHECK** how Bodyweight is stored today and map it) |
| Time goal | seconds, 0 means no goal. The last goal used, as the Reps card follows the last reps | none |

- Old sets are never rewritten. With Use weight on, a set with no weight reads as 0 (TIME-3, PR-16). With Use weight off, saved weights are kept and hidden.
- **CHECK** whether the exercise's weight unit and rest time need anything new (no).

## 3. Sets (TIME-4, TIME-14)

A set needs a **duration in seconds** for a timed exercise, next to the existing reps and weight. Reps is empty for a timed set. **CHECK** whether the existing set table can hold it (a nullable column) or whether reps is required. Volume and "kg lifted" totals skip timed sets (PR-17). The records function (PR-15) returns **Longest hold** from the duration. The weight-0 rule (PR-16) lives in the records function.

## 4. Unusual-value reference (WARN-4)

Derived, never stored. A pure function reads the last 5 finished sessions of the exercise (or activity, or body weight entries) and returns the reference and the verdict. Cache per exercise and invalidate when its sessions change, as for records. Hidden sessions and drafts are ignored. Compare in kg.

## 5. Cardio intervals (INT-1, INT-6, INT-10, INT-12)

| Piece | Meaning |
|---|---|
| Interval | belongs to a cardio session: position, duration, and the values of the per-interval fields |
| Whole-session values | the session's values for the whole-session fields (Calories, Floors, Distance, Heart rate average) |
| Field scope | per field of an activity: `interval` or `session`. Presets: Distance, Calories, Heart rate are `session`, the others `interval`. Custom fields choose, default `interval` |

- **Old sessions** read as one interval with their stored values. Their Distance and Calories count as whole-session values. Nothing is rewritten: either the reader handles a session without intervals, or the migration adds one interval per old session. The agent proposes one in Y0 (**CHECK**: how a cardio session and its field values are stored).
- Changing a field's scope later does not touch saved sessions: a saved value stays where it was entered.
- The History card's totals and duration-weighted averages are derived (sum of durations, sum of distance and calories, and sum of value times duration divided by total duration).
- An unfinished cardio session is a draft with its intervals (INT-10): **CHECK** how a cardio draft is stored today.
- **Backup:** exported intervals and scopes are additive. An old file imports as one interval per session. A new file imported by an older app is not supported (as in earlier sprints).

## 6. Supersets (SSET-1, SSET-8)

- **A routine item carries a link to the previous item** (or a group key). **CHECK** how routine items are stored and ordered. A group is 2 to 4 neighbours, so the link is stored as "grouped with the next one", and the group is derived. Dragging an exercise out clears its link and a group of one is dissolved.
- **Sessions carry a shared superset key**, the same for all members of one run of the group, so History can show "Superset with Pull-Up". It is empty for ordinary sessions. Nothing else changes: each member keeps its own sessions and sets, records and Calendar stay as they are.
- A routine run holds the group as one step in the UI, but the progress counts exercises.
- **Backup:** both fields are additive and optional.

## 7. The Home bug (FIX-58, HOME-1 to HOME-5)

The cause is unknown until phase Y1. The target is that a draft exercise saved later keeps its **routine run link** and that Home, Calendar and History group a workout by that link, not by time. **CHECK** in Y1: how a resumed draft is stored, which timestamp it gets, whether it keeps the routine run id, and what the "Reset to start" action in the date and time dialog changes. If the fix needs a schema change, **stop and ask**.

## 8. The schema plan (what Y0 must deliver)

One list, smallest first, each item with its migration and the phase that needs it:
1. Exercise: count mode, use weight, time goal (Y4).
2. Set: duration (Y4).
3. Cardio: intervals, whole-session values, field scope (Y6).
4. Routine item: link to the neighbour (Y7).
5. Session: superset key (Y7).
6. Anything the Y1 report finds (Y2).

Group them into **one migration if possible**, and say when each is needed. Keep the older fixtures (v1 to the current version) and add fixtures for the new version.
