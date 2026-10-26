# /phase skill

A Claude Code skill that runs one phase of the sprint plan the way the
continue prompt describes, while reading far less. It works only in this
repo (it lives in `.claude/skills/`).

## Using it

In a new Claude Code session in this repo, type:

```
/phase U2
/phase U3 Q34: go with option A. New note: the pill overlaps the title at 1.3x.
/phase review
```

- `/phase U<N>` does that phase and stops with the six-part report, as before.
  Put your answers, corrections and new test notes after the phase id, in
  place of the "My answers and feedback" line of the old continue prompt.
- `/phase review` does a review round (the old review prompt).
- One phase per session still holds: start a new session (or `/clear`) for
  each phase.

You don't need to paste the continue prompt any more. The kickoff prompt of
a *new* sprint is still worth writing by hand, because it sets the scope.

## What makes it cheaper

| Before | Now |
|---|---|
| The agent re-reads about 520 KB of docs per phase | `brief.py U<N>` prints the phase's plan section, rule texts, test notes and DECISIONS rows: 4 to 10 KB |
| Wireframe files read whole (a wrapper board means two files) | `wf.py <Board>` follows the wrapper and hides the branches that board doesn't show: Main goes from 18 KB to 8 KB |
| Raw `flutter test` output | `check.sh` prints one line per step, plus the failures |
| Full-size emulator screenshots | `shot.sh` saves a half-size copy to read first, and crops for detail |

## Files

- `SKILL.md`: the procedure Claude follows (your continue and review prompts, condensed).
- `scripts/brief.py`: phase brief, or look up any rule, note or decision (`brief.py FIX-29 N33 D68`).
- `scripts/wf.py`: compact wireframe markup (`--list`, `--grep`, `--all`).
- `scripts/check.sh`: format, analyze and test with short output; logs in `build/check/`.
- `scripts/shot.sh`: emulator screenshot to `D:/AndroidAVD/shots/`.

The scripts read the docs as they are, so they keep working as the docs
change. They expect the same layout: rule ids like `FIX-29` at the start of
a bullet or heading, TEST_NOTES items as `## 28. Title`, and the plan's
phase table with columns Phase | Title | Rules | TEST_NOTES. For a new
sprint they pick the highest-numbered `docs/sprint*/SPRINT*_PLAN.md`.
