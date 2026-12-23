"""Print only the documentation a phase (or a set of rules) needs.

  python .claude/skills/phase/scripts/brief.py W2             # phase brief
  python .claude/skills/phase/scripts/brief.py THEME-5 NAV-12  # rules
  python .claude/skills/phase/scripts/brief.py N49 D68 Q34     # notes, decisions
  python .claude/skills/phase/scripts/brief.py review          # review round brief
  python .claude/skills/phase/scripts/brief.py next            # next D/Q/A/note numbers
  python .claude/skills/phase/scripts/brief.py map PRODUCT_SPEC SCREENS   # headings + lines

A phase brief is: the phase section of the current sprint plan, the
definition of every rule the phase lists, its TEST_NOTES items and the
DECISIONS rows that mention any of them. Rule definitions come from the
current sprint's SPEC_CHANGES.md first (it wins, and a sprint may reuse an
old id: sprint 5's LOG-1 to LOG-3 are not PRODUCT_SPEC's), then
docs/PRODUCT_SPEC.md, then older sprints. An older rule with the same id
is pointed at in one line, not printed.

A review brief is: the current sprint's review prompt (the "Review prompt"
section of docs/sprint*/SPRINT*_PROMPTS.md), the phase commits so far and
the TEST_NOTES items fixed in this sprint, one line each.
"""

import glob
import os
import re
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), *[".."] * 4))
DOCS = os.path.join(ROOT, "docs")
MAX_LINE = 400  # DECISIONS rows and mentions can be very long; trim them (never a rule's own text)
MAX_MENTIONS = 12

sys.stdout.reconfigure(encoding="utf-8")


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read().replace("\r\n", "\n").split("\n")


def rel(path):
    return os.path.relpath(path, ROOT).replace(os.sep, "/")


def trim(line):
    return line if len(line) <= MAX_LINE else line[:MAX_LINE] + " …"


def sprint_files(pattern):
    """docs/sprint*/<pattern>, newest sprint first."""
    files = glob.glob(os.path.join(DOCS, "sprint*", pattern))
    return sorted(files, key=lambda p: -int(re.search(r"sprint(\d+)", p).group(1)))


def current_plan():
    return sprint_files("SPRINT*_PLAN.md")[0]


def rule_sources():
    changes = sprint_files("SPEC_CHANGES.md")
    return changes[:1] + [os.path.join(DOCS, "PRODUCT_SPEC.md")] + changes[1:]


def merged(path):
    """True for a sprint SPEC_CHANGES.md that PRODUCT_SPEC says is merged."""
    m = re.search(r"(sprint\d+)[\\/]SPEC_CHANGES\.md$", path)
    if not m:
        return False
    spec = "\n".join(read(os.path.join(DOCS, "PRODUCT_SPEC.md"))[:40])
    return f"docs/{m.group(1)}/SPEC_CHANGES.md` are merged" in spec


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
    """[(path, defs, mentions)] up to the first source that defines the rule,
    and [(path, line numbers)] of later sources that define the same id."""
    sources = rule_sources()
    found, older = [], []
    for k, path in enumerate(sources):
        defs, mentions = definitions(path, rule, shown)
        if defs or mentions:
            found.append((path, defs, mentions))
        if defs:
            # A merged copy of the rule (same text, or an older sprint's
            # change record that PRODUCT_SPEC has merged) is not an older rule.
            copies = {gist(l) for _, block in defs for l in block} - {""}
            for later in sources[k + 1:]:
                if merged(later):
                    continue
                lines = read(later)
                hits = [i + 1 for i, l in enumerate(lines) if is_definition(l, rule)
                        and not any(gist(b) in copies for b in lines[i:block_end(lines, i)])]
                if hits:
                    older.append((later, hits))
            break
    return found, older


def gist(line):
    """A definition line without markup, for spotting merged copies."""
    s = re.sub(r"[*_#|`]", "", line).strip().lstrip("- ")
    return re.sub(r"\s+", " ", s).lower()[:80]


def print_rules(rules):
    """Prints the rules; returns the ids an older rule also uses."""
    shown = {}
    collected = [(r, *collect_rule(r, shown)) for r in rules]
    for rule, found, older in collected:
        if not any(defs for _, defs, _ in found):
            print(f"\n({rule}: no definition found)")
        for path, defs, mentions in found:
            for start, block in defs:
                print(f"\n[{rel(path)}:{start + 1}]")
                print("\n".join(block).rstrip())  # never trimmed: a rule is the contract
            # Mentions inside a block printed for any rule are not repeated.
            mentions = [m for m in mentions if not any(a <= m < b for a, b in shown.get(path, []))]
            if mentions:
                lines = read(path)
                print(f"\n  {rule} also in {rel(path)}:")
                for m in mentions[:MAX_MENTIONS]:
                    print(f"  {m + 1}: {trim(lines[m].strip())}")
        for path, hits in older:
            lines = ", ".join(map(str, hits[:6]))
            print(f"\n  {rule}: an older rule with the same id is at {rel(path)}:{lines} (the one above wins)")
    return {rule for rule, _, older in collected if older}


def plan_letter():
    """'W' for a plan whose phases are W0, W1, ..."""
    rows = (re.match(r"^\| *([A-Z])\d+ *\|", l) for l in read(current_plan()))
    return next((m.group(1) for m in rows if m), None)


def print_test_note(number):
    path = os.path.join(DOCS, "TEST_NOTES.md")
    lines = read(path)
    for i, line in enumerate(lines):
        if re.match(rf"^## {number}\. ", line):
            end = block_end(lines, i)
            print(f"\n[{rel(path)}:{i + 1}]")
            print("\n".join(lines[i:end]).rstrip())
            return
    # Until the sprint's first phase merges them, new items are rows of the
    # sprint's TEST_NOTES_ADDITIONS.md table.
    for extra in sprint_files("TEST_NOTES_ADDITIONS.md")[:1]:
        for i, line in enumerate(read(extra)):
            if re.match(rf"^\| *{number} *\|", line):
                print(f"\n[{rel(extra)}:{i + 1}] (not merged into TEST_NOTES.md yet)\n{line}")
                return
    print(f"\n(TEST_NOTES #{number}: not found)")


def print_decision_mentions(terms, reused=()):
    """Rows mentioning any term. A row that mentions only reused ids (an old
    rule has the same id) is kept only if it is from this sprint's phases."""
    path = os.path.join(DOCS, "DECISIONS.md")
    lines = read(path)
    pats = [id_pattern(t) for t in terms if t not in reused]
    old = [id_pattern(t) for t in reused]
    letter = plan_letter()
    this_sprint = re.compile(rf"\| *{letter}\d+ *\|") if letter else None

    def wanted(line):
        if any(p.search(line) for p in pats):
            return True
        return any(p.search(line) for p in old) and bool(this_sprint and this_sprint.search(line))

    hits = [i for i, l in enumerate(lines) if wanted(l)]
    if reused:
        print(f"\n(DECISIONS rows on the older {', '.join(sorted(reused))} are left out)")
    if not hits:
        return
    print(f"\n## DECISIONS.md rows mentioning {', '.join(terms)} ({len(hits)})")
    for i in hits[: MAX_MENTIONS * 2]:
        print(f"{i + 1}: {trim(lines[i].strip())}")
    if len(hits) > MAX_MENTIONS * 2:
        print(f"... {len(hits) - MAX_MENTIONS * 2} more (grep DECISIONS.md)")


def print_decision_rows(ids):
    """D68, Q34, A138 -> the table rows that define them."""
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

    reused = set()
    if rules:
        print(f"\n## Rules: {', '.join(rules)}")
        reused = print_rules(rules)
    if notes:
        print(f"\n## TEST_NOTES: {', '.join(notes)}")
        for n in notes:
            print_test_note(n)
    print_decision_mentions(rules + [f"N{n}" for n in notes], reused)


def review_brief():
    plan = current_plan()
    letter = plan_letter()
    print(f"# Review brief ({rel(plan)})")
    for path in sprint_files("SPRINT*_PROMPTS.md")[:1]:
        lines = read(path)
        start = next((i for i, l in enumerate(lines)
                      if heading_level(l) and "review prompt" in l.lower()), None)
        if start is None:
            print(f"\n(no review prompt in {rel(path)})")
        else:
            print(f"\n[{rel(path)}:{start + 1}]")
            print("\n".join(lines[start:block_end(lines, start)]).rstrip())
    if not letter:
        return
    log = subprocess.run(
        ["git", "log", "--oneline", "-E", f"--grep=^(phase |fix: ){letter}[0-9]"],
        cwd=ROOT, capture_output=True, text=True, encoding="utf-8")
    print(f"\n## Commits of phases {letter}<N> so far")
    print(log.stdout.strip() or "(none)")
    print(f"\n## TEST_NOTES fixed in phases {letter}<N> (brief.py N<n> prints an item)")
    title = None
    for i, line in enumerate(read(os.path.join(DOCS, "TEST_NOTES.md"))):
        if re.match(r"^## \d+\. ", line):
            title = line[3:]
        elif title and re.match(rf"^- Status: fixed.*phase {letter}\d", line):
            print(f"{i + 1}: #{title}: {trim(line[len('- Status: '):])}")


def doc_map(name):
    """Headings (levels 1 to 3) of a doc with their line ranges."""
    path = name if os.path.isfile(name) else os.path.join(DOCS, name if name.endswith(".md") else name + ".md")
    if not os.path.isfile(path):
        sys.exit(f"No doc {name!r}")
    lines = read(path)
    print(f"# {rel(path)} ({len(lines)} lines)")
    for i, line in enumerate(lines):
        if 0 < heading_level(line) <= 3:
            end = block_end(lines, i)
            while end > i + 1 and not lines[end - 1].strip():
                end -= 1
            print(f"{i + 1}-{end}: {line}")


def next_numbers():
    """Next free D/Q/A ids and TEST_NOTES number, and where DECISIONS
    sections end, so a phase can append without reading the docs."""
    path = os.path.join(DOCS, "DECISIONS.md")
    lines = read(path)
    for kind in "DQA":
        nums = [int(m.group(1)) for l in lines if (m := re.match(rf"^\| *{kind}(\d+) *\|", l))]
        print(f"next {kind}: {kind}{max(nums, default=0) + 1}")
    notes = [int(m.group(1)) for l in read(os.path.join(DOCS, "TEST_NOTES.md"))
             if (m := re.match(r"^## (\d+)\. ", l))]
    for extra in sprint_files("TEST_NOTES_ADDITIONS.md")[:1]:
        notes += [int(m.group(1)) for l in read(extra) if (m := re.match(r"^\| *(\d+) *\|", l))]
    print(f"next TEST_NOTES item: #{max(notes, default=0) + 1}")
    print(f"\n{rel(path)} sections (append a row after the section's last line):")
    for i, line in enumerate(lines):
        if heading_level(line) == 2:
            end = block_end(lines, i)
            while end > i + 1 and not lines[end - 1].strip():
                end -= 1
            print(f"{i + 1}-{end}: {line}")
            if lines[end - 1].lstrip().startswith("|"):
                print(f"    last row: {lines[end - 1][:160]} …")


def main(args):
    if not args:
        sys.exit(__doc__)
    if args == ["review"]:
        review_brief()
        return
    if args == ["next"]:
        next_numbers()
        return
    if args[0] == "map":
        for name in args[1:]:
            doc_map(name)
        return
    if len(args) == 1 and re.fullmatch(r"[A-Z]\d+", args[0]) and not re.fullmatch(r"[NDQA]\d+", args[0]):
        phase_brief(args[0])
        return
    rules = []
    for a in args:
        if re.fullmatch(r"N\d+", a):
            print_test_note(a[1:])
        elif re.fullmatch(r"[DQA]\d+", a):
            print_decision_rows([a])
        else:
            rules += expand(a) or [a]
    if rules:
        print_decision_mentions(rules, print_rules(rules))


if __name__ == "__main__":
    main(sys.argv[1:])
