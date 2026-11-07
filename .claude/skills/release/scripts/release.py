"""Release helper for /release: version, checks of the built APK, notes input, tags.

Run from anywhere; paths are resolved from the repo root.

  python .claude/skills/release/scripts/release.py status
  python .claude/skills/release/scripts/release.py bump [--name 0.7.0] [--code N]
  python .claude/skills/release/scripts/release.py verify [path/to/app-release.apk]
  python .claude/skills/release/scripts/release.py notes
  python .claude/skills/release/scripts/release.py store
  python .claude/skills/release/scripts/release.py tag [--at <commit>] [--code N] [--name X.Y.Z]

Uploaded builds are marked with annotated tags `play/<versionCode>`; the
highest one is "the last upload". Exit code 1 when a blocker is found.
"""

from __future__ import annotations

import argparse
import os
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
PUBSPEC = ROOT / "pubspec.yaml"
APP_INFO = ROOT / "lib" / "core" / "app_info.dart"
TEST_NOTES = "docs/TEST_NOTES.md"
APK = ROOT / "build" / "app" / "outputs" / "flutter-apk" / "app-release.apk"
AAB = ROOT / "build" / "app" / "outputs" / "bundle" / "release" / "app-release.aab"
TAG_PREFIX = "play/"

# docs/RELEASE.md section 4. Anything else means a dependency added it.
EXPECTED_PERMISSIONS = {
    "android.permission.POST_NOTIFICATIONS",
    "android.permission.SCHEDULE_EXACT_ALARM",
    "android.permission.VIBRATE",
    "com.kaselyakbence.workouttracker.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION",
}
LAUNCHER_ALIASES = {".LauncherCobalt", ".LauncherBlush", ".LauncherForest", ".LauncherNeon"}


def git(*args: str, check: bool = True) -> str:
    out = subprocess.run(
        ["git", *args], cwd=ROOT, capture_output=True, text=True, encoding="utf-8"
    )
    if check and out.returncode != 0:
        sys.exit(f"git {' '.join(args)} failed: {out.stderr.strip()}")
    return out.stdout.strip()


def read(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def write(path: Path, text: str) -> None:
    # Keep the file's own line endings (core.autocrlf=true: CRLF on disk).
    raw = path.read_bytes().decode("utf-8")
    nl = "\r\n" if "\r\n" in raw else "\n"
    path.write_bytes(text.replace("\r\n", "\n").replace("\n", nl).encode("utf-8"))


def pubspec_version() -> tuple[str, int]:
    m = re.search(r"^version:\s*(\d+\.\d+\.\d+)\+(\d+)\s*$", read(PUBSPEC), re.M)
    if not m:
        sys.exit("pubspec.yaml: no `version: X.Y.Z+N` line")
    return m.group(1), int(m.group(2))


def app_info_version() -> tuple[str | None, int | None]:
    text = read(APP_INFO)
    name = re.search(r"static const version = '([^']+)';", text)
    build = re.search(r"static const build = (\d+);", text)
    return (name.group(1) if name else None, int(build.group(1)) if build else None)


def play_tags() -> list[tuple[int, str]]:
    """(versionCode, tag) for every play/<code> tag, highest last."""
    tags = []
    for t in git("tag", "--list", f"{TAG_PREFIX}*").splitlines():
        code = t[len(TAG_PREFIX):]
        if code.isdigit():
            tags.append((int(code), t))
    return sorted(tags)


def last_tag() -> tuple[int, str] | None:
    tags = play_tags()
    return tags[-1] if tags else None


def next_code(current: int) -> int:
    last = last_tag()
    if last is None or current > last[0]:
        return current
    return last[0] + 1


def tracked_changes() -> list[str]:
    # Not through git(): stripping would eat the first line's leading status space.
    out = subprocess.run(
        ["git", "status", "--porcelain"], cwd=ROOT, capture_output=True, text=True, encoding="utf-8"
    ).stdout
    return [l for l in out.splitlines() if l and not l.startswith("??")]


# --- status ---------------------------------------------------------------


def cmd_status(_: argparse.Namespace) -> int:
    blockers: list[str] = []
    name, code = pubspec_version()
    info_name, info_build = app_info_version()
    last = last_tag()

    print(f"pubspec:        {name}+{code}")
    print(f"AppInfo:        {info_name} ({info_build})")
    if (info_name, info_build) != (name, code):
        blockers.append("AppInfo.version/build differ from pubspec (run `bump`)")

    if last is None:
        print("last upload:    none tagged (tag the last uploaded build first, `tag --at`)")
        blockers.append("no play/<code> tag: the notes have no baseline")
    else:
        msg = git("tag", "-l", "--format=%(contents:subject)", last[1])
        commit = git("rev-list", "-n", "1", last[1])[:7]
        count = git("rev-list", "--count", f"{last[1]}..HEAD")
        print(f"last upload:    {last[1]} at {commit} ({msg}); {count} commits since")
        if code <= last[0]:
            print(f"versionCode:    {code} is used; `bump` sets {last[0] + 1}")
        else:
            print(f"versionCode:    {code} is unused (higher than {last[0]}); no bump needed")

    changes = tracked_changes()
    print(f"working tree:   {'clean' if not changes else f'{len(changes)} tracked changes'}")
    if changes:
        blockers.append("uncommitted tracked changes: " + ", ".join(c[3:] for c in changes[:5]))

    if (ROOT / "android" / "key.properties").exists():
        print("signing:        android/key.properties present")
    else:
        blockers.append("android/key.properties missing: the bundle would be debug-signed")

    url = re.search(r"privacyPolicyUrl =\s*'([^']+)'", read(APP_INFO))
    if url:
        print(f"privacy URL:    {url.group(1)}")
        if "<" in url.group(1):
            blockers.append("AppInfo.privacyPolicyUrl still has a placeholder (Q66)")

    for b in blockers:
        print(f"BLOCKER: {b}")
    return 1 if blockers else 0


# --- bump -----------------------------------------------------------------


def cmd_bump(args: argparse.Namespace) -> int:
    name, code = pubspec_version()
    new_name = args.name or name
    new_code = args.code if args.code is not None else next_code(code)
    last = last_tag()
    if last is not None and new_code <= last[0]:
        sys.exit(f"versionCode {new_code} is not above the last upload ({last[0]})")
    if not re.fullmatch(r"\d+\.\d+\.\d+", new_name):
        sys.exit(f"version name {new_name!r} is not X.Y.Z")

    pub = re.sub(
        r"^version:.*$", f"version: {new_name}+{new_code}", read(PUBSPEC), count=1, flags=re.M
    )
    write(PUBSPEC, pub)
    info = read(APP_INFO)
    info = re.sub(r"static const version = '[^']+';", f"static const version = '{new_name}';", info)
    info = re.sub(r"static const build = \d+;", f"static const build = {new_code};", info)
    write(APP_INFO, info)
    print(f"{name}+{code} -> {new_name}+{new_code} (pubspec.yaml, lib/core/app_info.dart)")
    return 0


# --- verify ---------------------------------------------------------------


def build_tool(name: str) -> str:
    sdk = os.environ.get("ANDROID_HOME") or os.environ.get("ANDROID_SDK_ROOT")
    if not sdk:
        sdk = str(Path(os.environ.get("LOCALAPPDATA", "")) / "Android" / "Sdk")
    tools = Path(sdk) / "build-tools"
    versions = sorted(
        (d for d in tools.iterdir() if d.is_dir()),
        key=lambda d: [int(p) if p.isdigit() else 0 for p in d.name.split(".")],
    ) if tools.is_dir() else []
    for d in reversed(versions):
        for candidate in (d / f"{name}.exe", d / f"{name}.bat", d / name):
            if candidate.exists():
                return str(candidate)
    sys.exit(f"{name} not found under {tools}")


def run(*cmd: str) -> str:
    out = subprocess.run(list(cmd), capture_output=True, text=True, encoding="utf-8", errors="replace")
    if out.returncode != 0:
        sys.exit(f"{Path(cmd[0]).name} failed: {(out.stderr or out.stdout).strip()[:400]}")
    return out.stdout


def flag(attrs: str, attr: str) -> bool | None:
    """A boolean android: attribute; aapt2 prints `=true` or `=(type 0x12)0x...`."""
    m = re.search(rf"android:{attr}\([^)]*\)=(true|false|\(type 0x12\)(0x[0-9a-f]+))", attrs)
    if not m:
        return None
    return m.group(1) == "true" if m.group(2) is None else int(m.group(2), 16) != 0


def enabled_aliases(xmltree: str) -> tuple[set[str], set[str]]:
    """(enabled, all) activity-alias names from `aapt2 dump xmltree` output."""
    enabled, seen = set(), set()
    # One block per element, so a block holds only that element's attributes.
    for attrs in re.split(r"\n\s*E: ", xmltree):
        if not attrs.startswith("activity-alias"):
            continue
        name = re.search(r'android:name\([^)]*\)="([^"]+)"', attrs)
        if not name:
            continue
        alias = name.group(1)
        alias = alias[alias.rfind("."):] if "." in alias else alias
        seen.add(alias)
        if flag(attrs, "enabled") is True:
            enabled.add(alias)
    return enabled, seen


def cmd_verify(args: argparse.Namespace) -> int:
    apk = Path(args.apk) if args.apk else APK
    problems: list[str] = []
    if not apk.exists():
        sys.exit(f"{apk} not found: run `flutter build apk --release` first")
    aapt2 = build_tool("aapt2")
    name, code = pubspec_version()

    badging = run(aapt2, "dump", "badging", str(apk))
    m = re.search(r"versionCode='(\d+)' versionName='([^']+)'", badging)
    built = (m.group(2), int(m.group(1))) if m else (None, None)
    print(f"apk version:    {built[0]} ({built[1]})")
    if built != (name, code):
        problems.append(f"APK is {built[0]}+{built[1]}, pubspec is {name}+{code}: rebuild")

    perms = {
        l.split("name='")[1].split("'")[0]
        for l in run(aapt2, "dump", "permissions", str(apk)).splitlines()
        if "uses-permission" in l and "name='" in l
    }
    print("permissions:    " + ", ".join(sorted(p.rsplit(".", 1)[-1] for p in perms)))
    if "android.permission.INTERNET" in perms:
        problems.append("INTERNET is declared")
    if perms - EXPECTED_PERMISSIONS:
        problems.append("new permissions: " + ", ".join(sorted(perms - EXPECTED_PERMISSIONS)))
    if EXPECTED_PERMISSIONS - perms:
        print("note: expected but absent: " + ", ".join(sorted(EXPECTED_PERMISSIONS - perms)))

    tree = run(aapt2, "dump", "xmltree", "--file", "AndroidManifest.xml", str(apk))
    backup = flag(tree, "allowBackup")
    print(f"allowBackup:    {'not set' if backup is None else str(backup).lower()}")
    if backup is not False:
        problems.append("allowBackup is not false")

    enabled, seen = enabled_aliases(tree)
    print(f"launcher alias: enabled {sorted(enabled)} of {sorted(seen)}")
    if seen != LAUNCHER_ALIASES or len(enabled) != 1:
        problems.append("expected the four launcher aliases (one per theme, ICON-9) with exactly one enabled")

    certs = run(build_tool("apksigner"), "verify", "--print-certs", str(apk))
    dn = re.search(r"certificate DN: (.+)", certs)
    print(f"signer:         {dn.group(1).strip() if dn else 'unknown'}")
    if not dn or "Android Debug" in dn.group(1):
        problems.append("signed with the debug key")

    if AAB.exists():
        print(f"bundle:         {AAB.relative_to(ROOT)} ({AAB.stat().st_size / 1e6:.1f} MB)")
        if AAB.stat().st_mtime + 600 < apk.stat().st_mtime:
            problems.append("the .aab is older than the APK: rebuild the bundle")
    else:
        problems.append("no .aab: run `flutter build appbundle --release`")

    for p in problems:
        print(f"PROBLEM: {p}")
    return 1 if problems else 0


# --- notes ----------------------------------------------------------------


def test_notes(text: str) -> dict[int, tuple[str, str]]:
    """{number: (title, status)} from TEST_NOTES.md."""
    notes: dict[int, tuple[str, str]] = {}
    current: int | None = None
    for line in text.splitlines():
        h = re.match(r"^## (\d+)\. (.+)$", line)
        if h:
            current = int(h.group(1))
            notes[current] = (h.group(2).strip(), "")
        elif current is not None and line.startswith("- Status:"):
            notes[current] = (notes[current][0], line[len("- Status:"):].strip())
    return notes


def cmd_notes(_: argparse.Namespace) -> int:
    # The baseline is the last upload before this one: skip a tag on HEAD itself
    # (notes may run after `tag`).
    head = git("rev-parse", "HEAD")
    earlier = [t for t in play_tags() if git("rev-list", "-n", "1", t[1]) != head]
    if not earlier:
        sys.exit("no play/<code> tag: tag the last uploaded build first (`tag --at`)")
    base = earlier[-1][1]
    print(f"## Since {base} ({git('tag', '-l', '--format=%(contents:subject)', base)})\n")

    print("### Commits")
    for s in git("log", "--reverse", "--format=%s", f"{base}..HEAD").splitlines():
        print(f"- {s}")

    before = test_notes(git("show", f"{base}:{TEST_NOTES}", check=False))
    now = test_notes(read(ROOT / TEST_NOTES))
    print("\n### Test notes changed (owner's findings; the tester-facing fixes)")
    for n, (title, status) in sorted(now.items()):
        if before.get(n, (None, None))[1] != status:
            print(f"- N{n} {title}: {status[:300]}")
    return 0


# --- store ----------------------------------------------------------------

LISTING = "docs/store/LISTING.md"
LISTING_DIR = ROOT / "docs" / "store" / "listing"
STORE_ICON = ROOT / "docs" / "store" / "icon-cobalt-light-512.png"
POLICY = "docs/PRIVACY_POLICY.md"
POLICY_RAW = "https://raw.githubusercontent.com/kaselyakbence/workout-tracker-privacy/main/privacy.md"

# Changes since the last upload that may make the hosted policy untrue: data,
# permissions, network, dependencies, ads, backups, links.
POLICY_TRIGGERS = (
    "android/app/src/main/AndroidManifest.xml",
    "android/app/build.gradle",
    "pubspec.yaml",
    "lib/app/ads/",
    "lib/domain/ads.dart",
    "lib/domain/backup/",
    "lib/data/",
    "lib/features/tools/import_export/",
    "lib/app/services/",
    "lib/core/app_info.dart",
)


def baseline() -> str:
    """The last upload before HEAD (a tag on HEAD itself is this release)."""
    head = git("rev-parse", "HEAD")
    earlier = [t for t in play_tags() if git("rev-list", "-n", "1", t[1]) != head]
    if not earlier:
        sys.exit("no play/<code> tag: tag the last uploaded build first (`tag --at`)")
    return earlier[-1][1]


def png_size(path: Path) -> tuple[int, int]:
    head = path.read_bytes()[:24]
    return int.from_bytes(head[16:20], "big"), int.from_bytes(head[20:24], "big")


def listing_fields(text: str) -> dict[str, str]:
    """{heading: the code block under it} from LISTING.md."""
    return {
        h.strip(): body
        for h, body in re.findall(r"^## ([^\n(]+).*?\n```\n(.*?)\n```", text, re.S | re.M)
    }


def policy_page(text: str) -> str:
    """The page text of PRIVACY_POLICY.md: between the first two `---` lines."""
    parts = re.split(r"^---\s*$", text.replace("\r\n", "\n"), flags=re.M)
    return parts[1] if len(parts) > 2 else ""


def normalised(text: str) -> list[str]:
    text = re.sub(r"\A---\n.*?\n---\n", "", text.replace("\r\n", "\n"), flags=re.S)  # front matter
    return [" ".join(line.split()) for line in text.splitlines() if line.strip()]


def cmd_store(_: argparse.Namespace) -> int:
    import urllib.request

    base = baseline()
    alerts: list[str] = []

    print("## Listing limits")
    fields = listing_fields(read(ROOT / LISTING))
    for name, limit in (("Short description", 80), ("Full description", 4000)):
        body = fields.get(name)
        if body is None:
            alerts.append(f"{LISTING}: no '{name}' block")
            continue
        print(f"- {name}: {len(body)} / {limit}")
        if len(body) > limit:
            alerts.append(f"{name} is {len(body)} characters (Play's limit {limit})")

    print("\n## Graphics")
    expected = [(STORE_ICON, (512, 512))]
    expected.append((LISTING_DIR / "feature_graphic_1024x500.png", (1024, 500)))
    shots = sorted(p for p in LISTING_DIR.glob("0*.png"))
    expected += [(p, (1080, 1920)) for p in shots]
    for path, size in expected:
        if not path.exists():
            alerts.append(f"missing {path.relative_to(ROOT)}")
            continue
        got = png_size(path)
        mb = path.stat().st_size / 1e6
        ok = got == size and mb <= 8
        print(f"- {path.relative_to(ROOT).as_posix()}: {got[0]}x{got[1]}, {mb:.1f} MB{'' if ok else '  PROBLEM'}")
        if not ok:
            alerts.append(f"{path.name} is {got[0]}x{got[1]}, {mb:.1f} MB (want {size[0]}x{size[1]}, at most 8 MB)")
    if not 2 <= len(shots) <= 8:
        alerts.append(f"{len(shots)} phone screenshots (Play wants 2 to 8)")

    print("\n## Privacy policy")
    local_text = read(ROOT / POLICY)
    local = normalised(policy_page(local_text))
    try:
        with urllib.request.urlopen(POLICY_RAW, timeout=15) as r:
            hosted = normalised(r.read().decode("utf-8"))
    except Exception as e:  # noqa: BLE001 - any failure is only a warning
        hosted = None
        print(f"- hosted page: could not fetch ({e}); check it by hand")
    if hosted is not None:
        if hosted == local:
            print("- hosted page: same as the page text in " + POLICY)
        else:
            diff = next(
                (i for i, (a, b) in enumerate(zip(local, hosted)) if a != b),
                min(len(local), len(hosted)),
            )
            here = local[diff] if diff < len(local) else "(end)"
            there = hosted[diff] if diff < len(hosted) else "(end)"
            print(f"- hosted page DIFFERS from {POLICY}, first at:\n    local:  {here}\n    hosted: {there}")
            alerts.append("the hosted privacy policy differs from docs/PRIVACY_POLICY.md: republish privacy.md")
    before = git("show", f"{base}:{POLICY}", check=False)
    if before and policy_page(before) != policy_page(local_text):
        date = re.search(r"\*\*Last updated:\*\* (.+)", policy_page(local_text))
        old = re.search(r"\*\*Last updated:\*\* (.+)", policy_page(before))
        print(f"- page text changed since {base}; Last updated: {date and date.group(1)}")
        if date and old and date.group(1) == old.group(1):
            alerts.append("the policy text changed but its 'Last updated' date did not")

    print(f"\n## Since {base}: review input")
    changed = git("diff", "--name-only", f"{base}..HEAD").splitlines()
    triggers = [f for f in changed if f.startswith(POLICY_TRIGGERS)]
    print("### Files that can affect the privacy policy")
    print("\n".join(f"- {f}" for f in triggers) or "- none")
    deps = [
        line for line in git("diff", f"{base}..HEAD", "--", "pubspec.yaml").splitlines()
        if re.match(r"^[+-] {2}\w", line)
    ]
    if deps:
        print("### pubspec.yaml dependency lines changed")
        print("\n".join(f"    {d}" for d in deps))
    print("### Feature and fix commits (the full description may need a line)")
    subjects = git("log", "--reverse", "--format=%s", f"{base}..HEAD").splitlines()
    print("\n".join(f"- {s}" for s in subjects if re.match(r"^(feat|fix|phase)", s)) or "- none")
    for f in (LISTING, POLICY, "docs/store/store_assets.py"):
        if f in changed:
            print(f"- {f} changed since {base}: repaste or republish it")

    print("\n## Alerts")
    print("\n".join(f"- ALERT: {a}" for a in alerts) or "- none")
    return 0


# --- tag ------------------------------------------------------------------


def cmd_tag(args: argparse.Namespace) -> int:
    commit = args.at or "HEAD"
    if args.at:
        if args.code is None or not args.name:
            sys.exit("--at needs --code and --name (the version that commit was uploaded as)")
        name, code = args.name, args.code
    else:
        if tracked_changes():
            sys.exit("commit the version bump first")
        name, code = pubspec_version()
    tag = f"{TAG_PREFIX}{code}"
    if git("tag", "--list", tag):
        sys.exit(f"{tag} exists already")
    git("tag", "-a", tag, commit, "-m", f"{name} ({code}) uploaded to Google Play")
    print(f"{tag} -> {git('rev-list', '-n', '1', tag)[:7]} ({name} ({code}))")
    return 0


def main() -> int:
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="cmd", required=True)
    sub.add_parser("status").set_defaults(fn=cmd_status)
    b = sub.add_parser("bump")
    b.add_argument("--name")
    b.add_argument("--code", type=int)
    b.set_defaults(fn=cmd_bump)
    v = sub.add_parser("verify")
    v.add_argument("apk", nargs="?")
    v.set_defaults(fn=cmd_verify)
    sub.add_parser("notes").set_defaults(fn=cmd_notes)
    sub.add_parser("store").set_defaults(fn=cmd_store)
    t = sub.add_parser("tag")
    t.add_argument("--at")
    t.add_argument("--code", type=int)
    t.add_argument("--name")
    t.set_defaults(fn=cmd_tag)
    args = p.parse_args()
    return args.fn(args)


if __name__ == "__main__":
    sys.exit(main())
