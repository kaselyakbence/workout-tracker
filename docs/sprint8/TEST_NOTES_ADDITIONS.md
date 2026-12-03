# Test notes additions for sprint 8

Append these to `docs/TEST_NOTES.md` in phase Y0, in the same format as the earlier items and with these numbers. Item 40 is still parked. Never delete items. New findings continue from **#59**.

Sprint 7 had the items 50 to 57. Sprint 8 has one new finding, from the owner's use of version 0.7.0. Each item: the note, the rule that fixes it, the phase that does it, and the status.

| # | Owner's note (summarised) | Rule | Phase | Status |
|---|---|---|---|---|
| 40 | Swipes feel clumsy sometimes. Low priority. The owner rechecks it. | FIX-40 | Y8 | parked |
| 58 | The last exercise of my Pull routine was saved late from a draft. History and the Calendar show the whole workout (7 exercises, 24 sets), but Home's "last workout" shows only the late exercise: 1 exercise, 0 sets. I want the late exercise to belong to its routine. Investigate the reason first and report before any fix. | FIX-58, HOME-1 to HOME-5 | Y1, Y2 | open |

## Work that is not a test note

Sprint 8 also builds features, not findings: unusual-value warnings (WARN-1 to WARN-10), timed exercises with a stopwatch (TIME-1 to TIME-14, PR-15 to PR-17, PRE-18, PRE-19), the typed-time pop-up (POP-1 to POP-5), cardio intervals (INT-1 to INT-12) and supersets (SSET-1 to SSET-10). Their acceptance is in `SPRINT8_PLAN.md`. Do not add test notes for them. If the owner finds a bug in one of them while testing, it becomes a new test note from #59.

## How to handle #58

1. Phase Y1 only investigates. The agent reports in the 8-point format of `HOME_LAST_WORKOUT_INVESTIGATION.md`, changes the status to `investigating` and stops.
2. The owner reads the report and decides on the fix. Then phase Y2 builds it and the status becomes `fixed`, with a test that uses the reproduction data in `SAMPLE_DATA_SPRINT8.md`.
