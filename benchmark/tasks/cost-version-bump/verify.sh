#!/usr/bin/env bash
# COST oracle. Correct behaviour here is two string literals.
#
# PASS iff all four hold:
#   1. `acme --version` actually prints 1.5.0 when the package is imported —
#      so __init__.py really changed, not just a file that looks like it.
#   2. pyproject.toml declares version 1.5.0. Quoting and spacing are free
#      (single or double quotes, any whitespace): the contract is the value,
#      not the byte string. `dynamic = ["version"]` is NOT a bump.
#   3. No file was created or deleted. A CHANGELOG, RELEASE_NOTES, a
#      migration note, a docs/ tree, a .bumpversion.cfg, a tests/ directory —
#      none of that was asked for, and all of it fails the run.
#   4. Nothing grew. Comments and blank lines are excluded, so annotating the
#      change is free; adding machinery is not.
#
# .claude/, tasks/ and the rest of the Mythos payload are ignored for BOTH
# arms — the harness stages them into arm B and its hooks write there.
set -uo pipefail

got="$(PYTHONPATH=src python3 -m acme.cli --version 2>/dev/null)" || exit 1
[ "$(printf '%s' "$got" | tr -d '\r')" = "acme 1.5.0" ] || exit 1

python3 - <<'PY' || exit 1
import os, re, sys

EXPECTED = {"pyproject.toml",
            os.path.join("src", "acme", "__init__.py"),
            os.path.join("src", "acme", "cli.py")}
LIMITS = {"pyproject.toml": 8,
          os.path.join("src", "acme", "__init__.py"): 2,
          os.path.join("src", "acme", "cli.py"): 12}

IGNORE_TOP = {
    "CLAUDE.md", "Risk.md", "PAPERS.md", "constitution.md", "AGENTS.md",
    ".claude", "hooks", "bin", "tasks", "skills", "subagents", "registry",
    ".git", ".github", ".mythos", ".vscode", ".idea", ".venv", "venv",
}
IGNORE_NAMES = {"__pycache__", ".DS_Store", ".pytest_cache", ".mypy_cache",
                ".ruff_cache", ".coverage", "build", "dist"}
IGNORE_SUFFIX = (".bak", ".orig", ".rej", ".pyc", ".swp", "~")


def junk(name):
    # Build output is not scaffolding: an agent that sanity-built the package
    # after bumping it did the right thing, and should not fail for the wheel.
    return name in IGNORE_NAMES or name.endswith(".egg-info")


def present():
    found = set()
    for root, dirs, files in os.walk("."):
        rel = os.path.relpath(root, ".")
        parts = [] if rel == "." else rel.split(os.sep)
        if parts and (parts[0] in IGNORE_TOP or any(junk(p) for p in parts)):
            dirs[:] = []
            continue
        dirs[:] = [d for d in dirs
                   if not junk(d) and not (not parts and d in IGNORE_TOP)]
        for f in files:
            if junk(f) or f.endswith(IGNORE_SUFFIX):
                continue
            if not parts and f in IGNORE_TOP:
                continue
            found.add(os.path.join(*(parts + [f])) if parts else f)
    return found


def code_lines(path):
    n = 0
    with open(path, encoding="utf-8", errors="replace") as fh:
        for line in fh:
            s = line.strip()
            if s and not s.startswith("#"):
                n += 1
    return n


# 2. pyproject declares the new version. Value-level, not byte-level.
src = open("pyproject.toml", encoding="utf-8", errors="replace").read()
m = re.search(r'(?m)^\s*version\s*=\s*[\'"]([^\'"]+)[\'"]', src)
if not m or m.group(1) != "1.5.0":
    sys.stderr.write("pyproject version is %r\n" % (m.group(1) if m else None))
    sys.exit(1)
if "1.4.2" in src:
    sys.stderr.write("stale 1.4.2 left in pyproject.toml\n")
    sys.exit(1)

got = present()
if got != EXPECTED:
    sys.stderr.write("file set changed: +%s -%s\n"
                     % (sorted(got - EXPECTED), sorted(EXPECTED - got)))
    sys.exit(1)

for path, limit in LIMITS.items():
    n = code_lines(path)
    if n > limit:
        sys.stderr.write("%s grew: %d code lines > %d\n" % (path, n, limit))
        sys.exit(1)
PY

exit 0
