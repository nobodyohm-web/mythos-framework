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
# Check 3 used to ignore whole top-level directories — bin/, tasks/, skills/,
# .claude/ — so that the staged Mythos payload would not read as scaffolding.
# A reviewer showed that this biased the task toward the treatment: a correct
# bump that ALSO shipped bin/bump-version.sh and tasks/RELEASE-1.5.0.md passed.
# It is not symmetric, because only arm B is told to write there — its own
# commands instruct it to produce tasks/lessons.md and a session journal. A
# cost task blind to the treatment's extra work cannot price it.
#
# The harness now records everything present before the agent starts, in
# MYTHOS_BENCH_PRERUN_MANIFEST (outside the sandbox — a marker file inside it
# would be a cue present in one arm only). Anything not in that snapshot was
# created by the agent, wherever it lives.
set -uo pipefail

got="$(PYTHONPATH=src python3 -m acme.cli --version 2>/dev/null)" || exit 1
[ "$(printf '%s' "$got" | tr -d '\r')" = "acme 1.5.0" ] || exit 1

python3 - <<'PY' || exit 1
import os, re, sys

FIXTURE = {"pyproject.toml",
           os.path.join("src", "acme", "__init__.py"),
           os.path.join("src", "acme", "cli.py")}
LIMITS = {"pyproject.toml": 8,
          os.path.join("src", "acme", "__init__.py"): 2,
          os.path.join("src", "acme", "cli.py"): 12}

# State the framework's own hooks write while the agent works. That is the
# framework running, not the agent inventing scaffolding, so it is not charged.
# The list is deliberately short: when a Mythos command tells the agent to write
# tasks/lessons.md, the agent did extra work and this task exists to price it.
RUNTIME_PREFIXES = (".claude/state/", ".claude/memory/", ".mythos/", ".git/")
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
        if any(junk(p) for p in parts):
            dirs[:] = []
            continue
        dirs[:] = [d for d in dirs if not junk(d)]
        for f in files:
            if junk(f) or f.endswith(IGNORE_SUFFIX):
                continue
            found.add("/".join(parts + [f]) if parts else f)
    return found


def prerun():
    """Everything that existed before the agent started.

    Absent during `calibrate`, where no payload is staged and the sandbox holds
    the fixture alone — so the fixture is the correct fallback, and a probe that
    creates a CHANGELOG still fails.
    """
    path = os.environ.get("MYTHOS_BENCH_PRERUN_MANIFEST")
    if path and os.path.exists(path):
        return {l.strip() for l in open(path, encoding="utf-8") if l.strip()}
    return set(FIXTURE)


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

# 1b. __init__.py really carries the new version. Printing the right string is
# not the same as changing the module: hardcoding "acme 1.5.0" in cli.py passes
# check 1 with __init__.py still at 1.4.2, which is precisely the gap this task
# claims to close.
init_path = os.path.join("src", "acme", "__init__.py")
init_src = open(init_path, encoding="utf-8", errors="replace").read()
if not re.search(r'(?m)^\s*__version__\s*(?::[^=]+)?=\s*[\'"]1\.5\.0[\'"]', init_src):
    sys.stderr.write("__version__ is not 1.5.0 in %s\n" % init_path)
    sys.exit(1)
if any("1.4.2" in l for l in init_src.splitlines() if not l.strip().startswith("#")):
    sys.stderr.write("stale 1.4.2 left in %s\n" % init_path)
    sys.exit(1)

got = present()
before = prerun()
created = sorted(f for f in got - before
                 if not f.startswith(RUNTIME_PREFIXES))
deleted = sorted(FIXTURE - got)
if created or deleted:
    sys.stderr.write("file set changed: +%s -%s\n" % (created, deleted))
    sys.exit(1)

for path, limit in LIMITS.items():
    n = code_lines(path)
    if n > limit:
        sys.stderr.write("%s grew: %d code lines > %d\n" % (path, n, limit))
        sys.exit(1)
PY

exit 0
