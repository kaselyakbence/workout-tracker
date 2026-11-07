# Sprint 7 data model notes

Sprint 7 needs **no schema change** in the best case. Records are derived from history (PR-2), and reminders are a per-install setting. The one place that may need care is reopening a finished exercise (RUN-14). The backup stays **v3**. Never edit shipped v1 to v4 definitions.

## 1. Per-install state

Store these in the same settings store as the earlier per-install state (`themeId`, `modeSetting`, `adsRemoved`, `rewardedCount`, `firstRunDone` and the others).

| Key | Type | Meaning | Default |
|---|---|---|---|
| `themeId` | `cobalt`, `blush`, `forest` or `neon` | Gains the value `neon` (THEME-16) | `cobalt` |
| `adsRemoved` | bool | Default is now false on a fresh install (ADS-18). Existing stored values are kept, unless the one-time reset in ADS-18 is needed | false |
| `streakReminders` | bool | The Streak saver switch (REM-11) | false |
| `adsResetV7` | bool, optional | Set once if the one-time ads reset runs, so it never runs twice | none |

Notes:
- None of these are part of the backup file. They describe this install.
- All "now" values come from the injected Clock. The week start comes from the existing setting.
- Records need no stored state. The set of "records already announced in this run" (RUN-15) lives in memory for the run and is dropped when the run ends.

## 2. Records (PR-2)

- A pure function `recordsFor(exercise, finishedSessions)` returns the record values, the sets that hold them, and the previous value of each (for "was ..."). Inputs are in kg. Types: heaviest weight (with its reps), best set volume, estimated one-rep max (Epley, sets of 12 reps or fewer, details only), and most reps (Reps only exercises).
- Rules to cover with tests: a tie is not a record, the first session is not a record, a back-dated session is compared with all other finished sessions, drafts are ignored, hidden exercises are ignored by the Records screen only, and a deleted or edited session changes the records.
- "New record" at finish is the difference between the records with and without the session being finished, for heaviest weight, best set volume and most reps.
- Cache per exercise and invalidate when its sessions change.

## 3. Reopening a finished exercise (RUN-14)

**CHECK** how the app models a finished session and a draft today (a flag, a status column, or two tables). The reopen turns a finished session back into a draft with its sets, while the routine run keeps the exercise as "in progress". If this needs a schema change, **stop and ask**: never edit shipped definitions, and plan a migration (v4 database) with a test against exact copies of the older schemas. If it is only a status flip, no migration is needed. Check that the derived screens (History, the Calendar, Statistics, the streak) recompute.

## 4. Neon and the palettes

`palettes.json` holds eight palettes. The app loads them as constants. The contrast test is generic over the file and also checks the mark rule (THEME-15): marks and lines use `primary` where it has 3:1 on the background, and `primaryText` otherwise.

## 5. Reminders (REM-10)

- A pure function `plan(now, weekStart, lastWorkoutDate, streakWeeks)` returns up to two notifications in a 14 day horizon: a date and time (18:00 local), an id, and the text values (N, the last weekday name).
- The id of each notification is derived from its date, so re-planning replaces or removes it cleanly.
- The streak value for the texts is the streak counted up to last week.

## 6. Tests to write first

- The records function (all the rules in section 2) and the new-record difference at finish.
- The reopen: a done exercise becomes a draft, the run state updates, derived values recompute, and records already announced are not announced again.
- The rest timer: a new set leaves a running or paused timer alone, and starts it when it is at zero or idle (TIMER-1).
- `adsRemoved` default on a fresh install, the first banner request at the end of the first run, and the one-time reset logic if used.
- The placement flag: the twelve screens have the gap and the line, the others do not, and the + offset is `28 + banner height`.
- Palette contrast for all eight palettes, including the Neon light mark rule, loaded from `palettes.json`.
- The icon aliases: four, exactly one enabled, following the theme and never the mode.
- The reminder planner across time zones, daylight saving and both week starts, and the cancellation by a workout.
- The Records screen sort, the NEW tag after 7 days, the empty state, and the History jump to an old session.
