# /phase skill

A Claude Code skill that runs one phase of the sprint plan the way the
continue prompt describes, while reading far less. It works only in this
repo (it lives in `.claude/skills/`).

## Using it

In a new Claude Code session in this repo, type:

```text
/phase Z0
/phase Z1 S9-Q2: schema plan approved. New test notes: none.
/phase review
```

- `/phase Z<N>` does that phase and stops with the six-part report, as before.
  Put your answers, corrections, the schema decision (S9-Q2), new test notes
  (from #63) and the next build number after the phase id, in place of the
  "My answers and feedback" line of the continue prompt.
- `/phase Z0` merges the sprint 9 docs, answers the twelve code checks and
  proposes the schema plan. It changes no app code. Z1 waits for your decision.
- `/phase review` does a review round (sprint 9's prompts ask for one after Z3 and Z8).
- Uploads (after Z3, Z5 and Z8) are a separate step: type `/release`.
- One phase per session still holds: start a new session (or `/clear`) for
  each phase.

You don't need to paste the kickoff, continue or review prompt of sprint 9:
the skill holds their rules. The kickoff prompt of a *new* sprint is still
worth writing by hand, because it sets the scope.

## What makes it cheaper

| Before | Now |
|---|---|
| The agent re-reads about 520 KB of docs per phase | `brief.py Z<N>` prints the phase's plan section, full rule texts, test notes and DECISIONS rows: 4 to 7 KB in sprint 9 before the merge (Z0: 23 KB) |
| DECISIONS (about 450 KB) opened to find the next D number or the end of the log | `brief.py next` prints the next D/Q/A/note numbers and the line each section ends on |
| Big docs read to find where to insert | `brief.py map PRODUCT_SPEC` prints headings with line ranges |
| The review prompt and the TEST_NOTES file read whole | `brief.py review`: the checklist, the phase commits, one line per fixed note |
| Wireframe files read whole (a wrapper board means two files) | `wf.py <Board>` follows the wrapper and hides the branches that board doesn't show |
| Raw `flutter test` output | `check.sh` prints one line per step, plus the failures |
| Full-size emulator screenshots | `shot.sh` saves a half-size copy to read first, and crops for detail |

## Files

- `SKILL.md`: the procedure Claude follows (the continue and review prompts,
  condensed), the token rules, the boards per phase and a short "Sprint 9
  rules" section. (Sprint 8's investigation procedure is in git: `c74bbad`.)
- `scripts/brief.py`: phase brief, rule/note/decision lookup, `next`, `map`,
  `review`.
- `scripts/wf.py`: compact wireframe markup (`--list`, `--grep`, `--all`).
- `scripts/check.sh`: format, analyze and test with short output; logs in `build/check/`.
- `scripts/shot.sh`: emulator screenshot to `D:/AndroidAVD/shots/`.

The scripts read the docs as they are, so they keep working as the docs
change. They expect the same layout: rule ids like `FIX-29` at the start of
a bullet or heading, TEST_NOTES items as `## 28. Title`, the plan's phase
table with columns Phase | Title | Rules | TEST_NOTES, and `docs/sprintN/`
folders. They pick the highest-numbered sprint folder by themselves.

Rule lookup order: the current sprint's `SPEC_CHANGES.md` (it wins, and it
may reuse an old id, like sprint 5's LOG-1 to LOG-3), then `PRODUCT_SPEC.md`,
then older sprints that `PRODUCT_SPEC.md` doesn't say are merged. Before the
first phase merges the new test notes, they are read from the sprint's
`TEST_NOTES_ADDITIONS.md`.

## For a new sprint

1. In `SKILL.md`: the phase letter in the frontmatter and the arguments, the
   first test note number, the boards per phase, the review labels and the
   "Sprint N rules" section (take it from the new kickoff and continue
   prompts; keep it short).
2. Check the briefs: `brief.py <X>0` to `<X>N`. Look for "no definition
   found" and for "an older rule with the same id" lines.
