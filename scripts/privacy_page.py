"""Builds the hosted privacy policy page from docs/PRIVACY_POLICY.md.

    python scripts/privacy_page.py <out_dir>      # writes <out_dir>/privacy.html

Only the page text (between the first two `---` lines) is used; the owner's
notes below it are never published. It knows the little Markdown the policy
uses (headings, paragraphs, `- ` lists, **bold**, <links>) and stops on
anything else, so a page that would look wrong is not published. Standard
library only. `.github/workflows/privacy.yml` runs it; `release.py store`
compares its output with the hosted page.
"""
import html
import re
import sys
from pathlib import Path

SOURCE = Path(__file__).resolve().parent.parent / "docs" / "PRIVACY_POLICY.md"

TEMPLATE = """<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{title}</title>
<style>
:root {{ color-scheme: light dark; }}
body {{ max-width: 44rem; margin: 0 auto; padding: 2rem 1.25rem 4rem;
  font: 1rem/1.6 system-ui, -apple-system, "Segoe UI", Roboto, sans-serif;
  color: #1c2430; background: #fff; overflow-wrap: break-word; }}
h1 {{ font-size: 1.75rem; line-height: 1.25; }}
h2 {{ font-size: 1.2rem; margin-top: 2rem; }}
li {{ margin: .35rem 0; }}
a {{ color: #2453d6; }}
@media (prefers-color-scheme: dark) {{
  body {{ color: #e8edf5; background: #0f1319; }}
  a {{ color: #9db2ff; }}
}}
</style>
</head>
<body>
<main>
{body}
</main>
</body>
</html>
"""


def page_text(text: str) -> str:
    """The page text of PRIVACY_POLICY.md: between the first two `---` lines."""
    parts = re.split(r"(?m)^---[ \t]*$", text.replace("\r\n", "\n"))
    if len(parts) < 3:
        raise ValueError("PRIVACY_POLICY.md: no page text between two `---` lines")
    return parts[1].strip()


def inline(text: str) -> str:
    """Escaped text with **bold**, <https://...> and email addresses as links."""
    out = []
    for part in re.split(r"(\*\*[^*]+\*\*|<https://[^>\s]+>|[\w.+-]+@[\w-]+(?:\.[\w-]+)+)", text):
        if part.startswith("**") and part.endswith("**") and len(part) > 4:
            out.append(f"<strong>{html.escape(part[2:-2])}</strong>")
        elif part.startswith("<https://"):
            url = html.escape(part[1:-1])
            out.append(f'<a href="{url}">{url}</a>')
        elif re.fullmatch(r"[\w.+-]+@[\w-]+(?:\.[\w-]+)+", part):
            out.append(f'<a href="mailto:{part}">{part}</a>')
        elif re.search(r"[*`\[\]<>|\\]", part):
            raise ValueError(f"unsupported Markdown in: {text}")
        else:
            out.append(html.escape(part, quote=False))
    return "".join(out)


def render(markdown: str) -> str:
    """The whole page for a policy text."""
    body, title = [], None
    for block in re.split(r"\n\s*\n", markdown.strip()):
        lines = [line.rstrip() for line in block.split("\n")]
        heading = re.fullmatch(r"(#{1,2}) (.+)", lines[0])
        if heading and len(lines) == 1:
            level = len(heading[1])
            if level == 1:
                title = title or heading[2]
            body.append(f"<h{level}>{inline(heading[2])}</h{level}>")
        elif all(line.startswith("- ") for line in lines):
            items = "\n".join(f"<li>{inline(line[2:])}</li>" for line in lines)
            body.append(f"<ul>\n{items}\n</ul>")
        elif any(re.match(r"\s|#|[-+>] |\d+\. ", line) for line in lines):
            raise ValueError(f"unsupported Markdown block: {block}")
        else:
            body.append(f"<p>{inline(' '.join(lines))}</p>")
    if title is None:
        raise ValueError("the policy has no `# ` title")
    return TEMPLATE.format(title=html.escape(title), body="\n".join(body))


def main() -> None:
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    page = render(page_text(SOURCE.read_text(encoding="utf-8")))
    (out / "privacy.html").write_text(page, encoding="utf-8", newline="\n")
    print(f"wrote {out / 'privacy.html'}")


if __name__ == "__main__":
    main()
