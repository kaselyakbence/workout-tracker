"""Print only the documentation a phase (or a set of rules) needs.

  python .claude/skills/phase/scripts/brief.py U2             # phase brief
  python .claude/skills/phase/scripts/brief.py FIX-28 NAV-12   # rules
  python .claude/skills/phase/scripts/brief.py N33 D68 Q34     # notes, decisions

A phase brief is: the phase section of the current sprint plan, the
definition of every rule the phase lists, its TEST_NOTES items and the
DECISIONS rows that mention any of them. Rule definitions come from
docs/PRODUCT_SPEC.md (the merged spec); if a rule is missing there, the
sprint SPEC_CHANGES files are searched instead.
"""

import glob
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), *[".."] * 4))
DOCS = os.path.join(ROOT, "docs")
MAX_LINE = 400  # DECISIONS rows can be very long; trim them
MAX_MENTIONS = 12

sys.stdout.reconfigure(encoding="utf-8")


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read().replace("\r\n", "\n").split("\n")


def rel(path):
    return os.path.relpath(path, ROOT).replace(os.sep, "/")


def trim(line):
    return line if len(line) <= MAX_LINE else line[:MAX_LINE] + " …"


def current_plan():
    plans = glob.glob(os.path.join(DOCS, "sprint*", "SPRINT*_PLAN.md"))
    return max(plans, key=lambda p: int(re.search(r"sprint(\d+)", p).group(1)))


def sprint_spec_changes():
    files = glob.glob(os.path.join(DOCS, "sprint*", "SPEC_CHANGES.md"))
    return sorted(files, key=lambda p: -int(re.search(r"sprint(\d+)", p).group(1)))


def expand(text):
    """'NAV-19 to NAV-26, FIX-26' -> ['NAV-19', ..., 'NAV-26', 'FIX-26']."""
    ids = []
    for m in re.finditer(r"([A-Z]+)-(\d+)(?:\s+to\s+(?:[A-Z]+-)?(\d+))?", text):
        prefix, start, end = m.group(1), int(m.group(2)), m.group(3)
        for n in range(start, int(end) + 1 if end else start + 1):
            ids.append(f"{prefix}-{n}")
    return ids


def id_pattern(rule):
    # FIX-29 matches FIX-29, FIX-29a, FIX-29b, SET-8'' ... but not FIX-290.
    return re.compile(re.escape(rule) + r"(?![0-9])")


def heading_level(line):
    m = re.match(r"^(#{1,6}) ", line)
    return len(m.group(1)) if m else 0


def block_end(lines, i):
    """End (exclusive) of the block that starts at line i."""
    level = heading_level(lines[i])
    j = i + 1
    if level:
        while j < len(lines) and not (0 < heading_level(lines[j]) <= level):
            j += 1
        return j
    if lines[i].lstrip().startswith("|"):
        return i + 1
    indent = len(lines[i]) - len(lines[i].lstrip())
    while j < len(lines):
        line = lines[j]
        if not line.strip() or heading_level(line):
            break
        if len(line) - len(line.lstrip()) <= indent and line.lstrip()[:2] in ("- ", "| ", "* "):
            break
        j += 1
    return j


def is_definition(line, rule):
    """A heading, bullet or table row that starts with the rule id."""
    s = line.strip()
    s = re.sub(r"^(#{1,6} |[-*] |\| *)", "", s)
    s = s.lstrip("*_ ")
    return bool(re.match(re.escape(rule) + r"(?![0-9])", s))


def definitions(path, rule, shown):
    lines = read(path)
    pat = id_pattern(rule)
    out, mentions = [], []
    i = 0
    while i < len(lines):
        if pat.search(lines[i]):
            if is_definition(lines[i], rule):
                end = block_end(lines, i)
                if not any(a <= i < b for a, b in shown.get(path, [])):
                    shown.setdefault(path, []).append((i, end))
                    out.append((i, lines[i:end]))
                i = end
                continue
            mentions.append(i)
        i += 1
    return out, mentions


def collect_rule(rule, shown):
    """[(path, defs, mentions)] from the first source that defines the rule."""
    sources = [os.path.join(DOCS, "PRODUCT_SPEC.md")] + sprint_spec_changes()
    found = []
    for path in sources:
        defs, mentions = definitions(path, rule, shown)
        if defs or mentions:
            found.append((path, defs, mentions))
        if defs:
            break
    return found


def print_rules(rules):
    shown = {}
    collected = [(r, collect_rule(r, shown)) for r in rules]
    for rule, found in collected:
        if not any(defs for _, defs, _ in found):
            print(f"\n({rule}: no definition found)")
        for path, defs, mentions in found:
            for start, block in defs:
                print(f"\n[{rel(path)}:{start + 1}]")
                print("\n".join(trim(l) for l in block).rstrip())
            # Mentions inside a block printed for any rule are not repeated.
            mentions = [m for m in mentions if not any(a <= m < b for a, b in shown.get(path, []))]
            if mentions:
                lines = read(path)
                print(f"\n  {rule} also in {rel(path)}:")
                for m in mentions[:MAX_MENTIONS]:
                    print(f"  {m + 1}: {trim(lines[m].strip())}")


def print_test_note(number):
    path = os.path.join(DOCS, "TEST_NOTES.md")
    lines = read(path)
    for i, line in enumerate(lines):
        if re.match(rf"^## {number}\. ", line):
            end = block_end(lines, i)
            print(f"\n[{rel(path)}:{i + 1}]")
            print("\n".join(lines[i:end]).rstrip())
            return
    print(f"\n(TEST_NOTES #{number}: not found)")


def print_decision_mentions(terms):
    path = os.path.join(DOCS, "DECISIONS.md")
    lines = read(path)
    pats = [id_pattern(t) for t in terms]
    hits = [i for i, l in enumerate(lines) if any(p.search(l) for p in pats)]
    if not hits:
        return
    print(f"\n## DECISIONS.md rows mentioning {', '.join(terms)} ({len(hits)})")
    for i in hits[: MAX_MENTIONS * 2]:
        print(f"{i + 1}: {trim(lines[i].strip())}")
    if len(hits) > MAX_MENTIONS * 2:
        print(f"... {len(hits) - MAX_MENTIONS * 2} more (grep DECISIONS.md)")


def print_decision_rows(ids):
    """D68, Q34 -> the table rows that define them."""
    path = os.path.join(DOCS, "DECISIONS.md")
    lines = read(path)
    for d in ids:
        rows = [i for i, l in enumerate(lines) if re.match(rf"^\| *{d} *\|", l)]
        for i in rows:
            print(f"\n[{rel(path)}:{i + 1}]\n{lines[i]}")
        if not rows:
            print(f"\n({d}: no row found)")


def phase_brief(phase):
    plan = current_plan()
    lines = read(plan)
    row = next((l for l in lines if re.match(rf"^\| *{phase} *\|", l)), None)
    start = next((i for i, l in enumerate(lines) if re.match(rf"^## {phase}\b", l)), None)
    if row is None or start is None:
        sys.exit(f"Phase {phase} not found in {rel(plan)}")
    cells = [c.strip() for c in row.strip().strip("|").split("|")]
    rules = expand(cells[2]) if len(cells) > 2 else []
    notes = re.findall(r"\d+", cells[3]) if len(cells) > 3 else []

    print(f"# Brief for phase {phase} ({rel(plan)})")
    print(row)
    end = block_end(lines, start)
    print(f"\n[{rel(plan)}:{start + 1}]")
    print("\n".join(lines[start:end]).rstrip())

    # Rules named in the phase text but not in the table (e.g. "CLN-4").
    for r in expand("\n".join(lines[start:end])):
        if r not in rules:
            rules.append(r)

    if rules:
        print(f"\n## Rules: {', '.join(rules)}")
        print_rules(rules)
    if notes:
        print(f"\n## TEST_NOTES: {', '.join(notes)}")
        for n in notes:
            print_test_note(n)
    print_decision_mentions(rules + [f"N{n}" for n in notes])


def main(args):
    if not args:
        sys.exit(__doc__)
    if len(args) == 1 and re.fullmatch(r"[A-Z]\d+", args[0]) and not re.fullmatch(r"[NDQ]\d+", args[0]):
        phase_brief(args[0])
        return
    rules = []
    for a in args:
        if re.fullmatch(r"N\d+", a):
            print_test_note(a[1:])
        elif re.fullmatch(r"[DQ]\d+", a):
            print_decision_rows([a])
        else:
            rules += expand(a) or [a]
    if rules:
        print_rules(rules)
        print_decision_mentions(rules)


if __name__ == "__main__":
    main(sys.argv[1:])
