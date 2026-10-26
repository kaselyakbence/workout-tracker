"""Print a wireframe's markup without the noise.

  python .claude/skills/phase/scripts/wf.py HomeStreak        # compact markup
  python .claude/skills/phase/scripts/wf.py Main --grep pill  # matching lines only
  python .claude/skills/phase/scripts/wf.py --list            # board titles

Thin wrappers (a board that only imports another board with flags, e.g.
HomeStreak -> Main sheet=true) are followed automatically: the flags are
printed first, then the imported board. Other imports (Drawer) are listed,
not inlined; pass their name to read them.

What is removed: <head>, <helmet> (font links), SVG path data (the size,
stroke and fill stay; icon paths live in AppIcons already), blank lines,
and <sc-if> blocks whose flag is false in this board's state (the board's
logic script is run with node to get the flags; --all keeps every branch).
Inline styles that repeat are replaced with short names (S1, S2, ...) and
listed once at the top. Everything else is kept verbatim: values, copy,
template tags (sc-if / sc-for) and the logic script that sets the flags.
"""

import collections
import glob
import json
import os
import re
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), *[".."] * 4))
WF = os.path.join(ROOT, "docs", "wireframes")

sys.stdout.reconfigure(encoding="utf-8")


def find(name):
    name = re.sub(r"(\.dc)?\.html$", "", name)
    for path in glob.glob(os.path.join(WF, "*.dc.html")):
        if os.path.basename(path)[: -len(".dc.html")].lower() == name.lower():
            return path
    sys.exit(f"No board named {name!r} in docs/wireframes (try --list)")


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read().replace("\r\n", "\n")


def title(text):
    m = re.search(r"<title>(.*?)</title>", text)
    return m.group(1) if m else "?"


def body(text):
    m = re.search(r"<x-dc>(.*)</x-dc>", text, re.S)
    return m.group(1) if m else text


def script(text):
    m = re.search(r"(<script type=\"text/x-dc\".*?</script>)", text, re.S)
    return m.group(1) if m else ""


def imports(markup):
    return re.findall(r"<dc-import\s+name=\"([^\"]+)\"([^>]*)>", markup)


def is_wrapper(markup):
    stripped = re.sub(r"<dc-import[^>]*>\s*</dc-import>", "", markup)
    stripped = re.sub(r"</?div[^>]*>", "", stripped)
    return len(imports(markup)) == 1 and not stripped.strip()


NODE_EVAL = r"""
const {code, props} = JSON.parse(require('fs').readFileSync(0, 'utf8'));
class DCLogic { constructor(p) { this.props = p; this.state = undefined; } setState() {} }
const Component = new Function('DCLogic', code + '; return Component;')(DCLogic);
const vals = new Component(props).renderVals();
const out = {};
for (const [k, v] of Object.entries(vals)) if (typeof v !== 'function') out[k] = !!v;
console.log(JSON.stringify(out));
"""


def board_props(text, attrs):
    """Defaults from data-props, overridden by a wrapper's import attributes."""
    props = {}
    m = re.search(r"data-props='([^']*)'", text)
    if m:
        try:
            for key, spec in json.loads(m.group(1)).items():
                if isinstance(spec, dict) and "default" in spec:
                    props[key] = spec["default"]
        except ValueError:
            pass
    for key, value in re.findall(r'([\w-]+)="([^"]*)"', attrs):
        camel = re.sub(r"-(\w)", lambda m: m.group(1).upper(), key)
        expr = re.fullmatch(r"\{\{\s*(.*?)\s*\}\}", value)
        if expr is None:
            props[camel] = value
        elif expr.group(1) in ("true", "false"):
            props[camel] = expr.group(1) == "true"
        else:
            props.pop(camel, None)  # bound to the parent's state: unknown here
    return props


def flag_values(text, props):
    """Truthiness of each renderVals() value, or {} if it cannot be evaluated."""
    m = re.search(r'<script type="text/x-dc"[^>]*>(.*?)</script>', text, re.S)
    if not m:
        return {}
    try:
        run = subprocess.run(
            ["node", "-e", NODE_EVAL],
            input=json.dumps({"code": m.group(1), "props": props}),
            capture_output=True, text=True, encoding="utf-8", timeout=20,
        )
        return json.loads(run.stdout) if run.returncode == 0 else {}
    except (OSError, ValueError, subprocess.TimeoutExpired):
        return {}


def prune(markup, flags):
    """Drop <sc-if value="{{x}}"> blocks whose flag x is false."""
    out, dropped, i = [], [], 0
    tag = re.compile(r'<sc-if value="\{\{(\w+)\}\}"[^>]*>|</sc-if>')
    stack = []  # (name, dropping) per open sc-if
    for m in tag.finditer(markup):
        if not any(d for _, d in stack):
            out.append(markup[i:m.start()])
        if m.group(0) == "</sc-if>":
            name, dropping = stack.pop() if stack else (None, False)
            if not dropping and not any(d for _, d in stack):
                out.append(m.group(0))
        else:
            name = m.group(1)
            dropping = flags.get(name) is False
            if dropping and not any(d for _, d in stack):
                dropped.append(name)
            if not dropping and not any(d for _, d in stack):
                out.append(m.group(0))
            stack.append((name, dropping))
        i = m.end()
    if not any(d for _, d in stack):
        out.append(markup[i:])
    return "".join(out), dropped


def compact_svg(m):
    keep = re.findall(r'\s(?:width|height|fill|stroke|stroke-width)="[^"]*"', m.group(1))
    return "<svg" + "".join(keep) + ">…</svg>"


def compact(markup):
    markup = re.sub(r"<helmet>.*?</helmet>", "", markup, flags=re.S)
    markup = re.sub(r"<svg([^>]*)>.*?</svg>", compact_svg, markup, flags=re.S)
    markup = re.sub(r'\s(?:aria-hidden="true"|hint-size="[^"]*"|hint-placeholder-val="[^"]*")', "", markup)

    styles = collections.Counter(re.findall(r'style="([^"]+)"', markup))
    names = {}
    for style, count in styles.most_common():
        if count > 1 and len(style) > 30:
            names[style] = f"S{len(names) + 1}"
    markup = re.sub(
        r'style="([^"]+)"',
        lambda m: f"style={names[m.group(1)]}" if m.group(1) in names else m.group(0),
        markup,
    )
    lines = [l.rstrip() for l in markup.split("\n") if l.strip()]
    legend = [f"{n}: {s}" for s, n in names.items()]
    return legend, lines


def show(name, grep=None, context=1, show_all=False, attrs="", depth=0):
    path = find(name)
    text = read(path)
    markup = body(text)
    print(f"# {os.path.basename(path)}: {title(text)}")

    if is_wrapper(markup) and depth < 3:
        target, target_attrs = imports(markup)[0]
        target_attrs = re.sub(r'\s*hint-size="[^"]*"', "", target_attrs).strip()
        print(f"Wrapper: imports {target} with {target_attrs or '(no flags)'}\n")
        show(target, grep, context, show_all, target_attrs, depth + 1)
        return

    if not show_all:
        markup, dropped = prune(markup, flag_values(text, board_props(text, attrs)))
        if dropped:
            print(f"Hidden (false in this state, --all shows them): {', '.join(dropped)}")
    legend, lines = compact(markup)
    others = imports(markup)
    if grep:
        pat = re.compile(grep, re.I)
        hits = [i for i, l in enumerate(lines) if pat.search(l)]
        keep = sorted({j for i in hits for j in range(max(0, i - context), min(len(lines), i + context + 1))})
        used = set(re.findall(r"style=(S\d+)", "\n".join(lines[j] for j in keep)))
        legend = [l for l in legend if l.split(":")[0] in used]
        lines = [f"{j + 1}: {lines[j]}" for j in keep]
    if others:
        print("Imports: " + "; ".join(f"{n}{a}" for n, a in others))
    if legend:
        print("Styles:\n" + "\n".join(legend))
    print("Markup:\n" + "\n".join(lines))
    if not grep:
        print("Logic:\n" + script(text))


def main(args):
    if not args:
        sys.exit(__doc__)
    if args[0] == "--list":
        for path in sorted(glob.glob(os.path.join(WF, "*.dc.html"))):
            text = read(path)
            wrap = imports(body(text))
            note = f"  -> {wrap[0][0]}" if is_wrapper(body(text)) else ""
            print(f"{os.path.basename(path)[:-8]}: {title(text)}{note}")
        return
    grep, context = None, 1
    show_all = "--all" in args
    args = [a for a in args if a != "--all"]
    if "--grep" in args:
        i = args.index("--grep")
        grep = args[i + 1]
        args = args[:i] + args[i + 2:]
    if "-C" in args:
        i = args.index("-C")
        context = int(args[i + 1])
        args = args[:i] + args[i + 2:]
    for name in args:
        show(name, grep, context, show_all)


if __name__ == "__main__":
    main(sys.argv[1:])
