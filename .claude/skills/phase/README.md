# /phase skill

A Claude Code skill that runs one phase of the sprint plan the way the
continue prompt describes, while reading far less. It works only in this
repo (it lives in `.claude/skills/`).

## Using it

In a new Claude Code session in this repo, type:

```text
/phase Y1
/phase Y2 Y1 fix approved as written. Q85: one migration in Y2. Q90: option (a). Build number N.
/phase review
```

- `/phase Y<N>` does that phase and stops with the six-part report, as before.
  Put your answers, corrections, the schema decision (Q85), new test notes
  (from #59) and the next build number after the phase id, in place of the
  "My answers and feedback" line of the continue prompt.
- `/phase Y1` is the Home investigation (N58): it reports in the 8-point
  format and changes no app code. Y2 fixes it after your answer.
- `/phase review` does a review round (sprint 8's prompts ask for one after Y5 and Y8).
- One phase per session still holds: start a new session (or `/clear`) for
  each phase.

You don't need to paste the continue or review prompt. The kickoff prompt of
a *new* sprint is still worth writing by hand, because it sets the scope.

## What makes it cheaper

| Before | Now |
|---|---|
| The agent re-reads about 520 KB of docs per phase | `brief.py Y<N>` prints the phase's plan section, rule texts, test notes and DECISIONS rows: 3.5 to 16 KB in sprint 8 |
| DECISIONS (over 200 KB) opened to find the next D number or the end of the log | `brief.py next` prints the next D/Q/A/note numbers and the line each section ends on |
| Big docs read to find where to insert | `brief.py map PRODUCT_SPEC` prints headings with line ranges |
| The review prompt and the TEST_NOTES file read whole | `brief.py review`: the checklist, the phase commits, one line per fixed note |
| Wireframe files read whole (a wrapper board means two files) | `wf.py <Board>` follows the wrapper and hides the branches that board doesn't show |
| Raw `flutter test` output | `check.sh` prints one line per step, plus the failures |
| Full-size emulator screenshots | `shot.sh` saves a half-size copy to read first, and crops for detail |

## Files

- `SKILL.md`: the procedure Claude follows (the continue and review prompts,
  condensed), the token rules, a short "Sprint 8 rules" section and the Y1
  investigation procedure.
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
   first test note number, and the "Sprint N rules" section (take it from
   the new continue prompt; keep it short).
2. Check the briefs: `brief.py <X>0` to `<X>N`. Look for "no definition
   found" and for "an older rule with the same id" lines.
