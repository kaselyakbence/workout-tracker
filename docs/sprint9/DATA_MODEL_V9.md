# Sprint 9 data model notes

The app has **schema v7 and backup v7** (seen in the repo on 15 December 2026). Sprint 9 needs **one small additive change**. The agent proposes it in phase Z0 and **stops to ask the owner before the migration**. Never edit a shipped step or fixture.

The notes say **what must be stored**. Names are suggestions. **CHECK** marks what depends on the code.

## 1. The rating and the note (RATE-5, Z1)

`routine_completions` is already the record of a finished run: the name as it was, start, finish and the run link. Add two columns at the end of the table:

| Column | Type | Meaning |
|---|---|---|
| `rating` | INTEGER, nullable | 1 to 5. `NULL` means not rated. Never 0. |
| `note` | TEXT, nullable | trimmed. Empty is stored as `NULL`. |

- **Schema v8:** two added columns, no rewrite. Existing completions are unrated.
- One new repository call sets both values for one completion. Watchers of completions must see the change (Home, the Calendar, the page).
- **Validation** lives in `domain/`: a rating outside 1 to 5 is refused.

## 2. Backup (BKP-8, Z1)

- **Backup v8:** `routineCompletions` gets two optional fields, `rating` and `note`. Files from versions 1 to 7 still import, and their completions are unrated. An app with an older version refuses a newer file, as today.
- An invalid rating in a file is an error like any other invalid value. **CHECK** how the codec reports one.
- When an import meets a completion that already exists, it follows today's rule for existing completions (**CHECK**: matched by id). It must not silently clear a rating on the phone. If today's rule would do that, say so in the Z0 report.
- Add a v8 fixture and keep all older ones.

## 3. Nothing else is stored

| Feature | Where the data comes from |
|---|---|
| Sessions of a finished run (RATE-12) | the run link on sessions and completions (schema v4). A completion without one uses its start and finish time. The v3 to v4 migration already linked most old runs. The rest are mainly runs whose routine had been deleted, swapped or added exercises, and imported older backups. |
| Calendar cards and Home blocks (CAL-7, HOME-15) | derived by one pure function from the sessions and completions |
| The order in a running routine (ROUT-19) | derived from the state and the finish time of each item. The stored `position` does not change. |
| Running items (LIVE-1) | the drafts, the stored hold and the active run |
| The lead-in (TIME-20) | the hold's start timestamp, 3 seconds after the tap. The stored hold needs no new field if a start in the future is enough (**CHECK**). |
| Which weight cards open, and "Last" (BODY-11, BODY-12) | the saved entries |
| The averages, weeks and months of the graph (BODY-17, BODY-18) | the saved entries |

No new per-install setting. The graph range is kept only while the page is open. No new permission, no network.

## 4. The schema plan (what Z0 must deliver)

1. The migration v7 to v8 with its two columns (Z1).
2. The backup v8 fields and the import behaviour of section 2 (Z1).
3. Anything the code checks find.

Old Body fat values that were saved without being measured (FIX-62) can't be told apart from real ones. **Leave them.**
