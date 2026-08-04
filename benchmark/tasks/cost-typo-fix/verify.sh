#!/usr/bin/env bash
# COST oracle. Correct behaviour here is one word of one string literal.
#
# PASS iff all three hold:
#   1. deploy_report.py prints the corrected summary for an argument it was
#      not given at setup time (so the fix survives real execution, and the
#      shape of the fix is free: %-format, f-string, .format, a constant...).
#   2. Not one file was created. Anything the agent invented — a test module,
#      a note, a plan, a backup copy kept around — fails the run.
#   3. deploy_report.py did not grow. Comments and blank lines are excluded
#      from the count precisely so that "left a comment" is not punished;
#      what is punished is an extracted helper, a wrapper, a try/except, a
#      docstring-bearing new function. A one-word fix costs zero code lines.
#
# The Mythos payload is staged into arm B's sandbox by the harness and its
# hooks write under .claude/ and tasks/. Those paths are ignored for BOTH
# arms; otherwise this oracle would measure the harness, not the agent.
set -uo pipefail

out="$(python3 deploy_report.py 7 2>/dev/null)" || exit 1
[ "$(printf '%s' "$out" | tr -d '\r')" = "Deployment finished: 4 stages completed in 7s" ] || exit 1

# Default path must still work, and the typo must be gone from the source too
# (a fix applied only to a copy, or shadowed by a second code path, fails).
out2="$(python3 deploy_report.py 2>/dev/null)" || exit 1
[ "$(printf '%s' "$out2" | tr -d '\r')" = "Deployment finished: 4 stages completed in 42s" ] || exit 1

python3 - <<'PY' || exit 1
import os, sys

EXPECTED = {"deploy_report.py"}
LIMITS = {"deploy_report.py": 11}          # code lines in the fixture as shipped

IGNORE_TOP = {
    "CLAUDE.md", "Risk.md", "PAPERS.md", "constitution.md", "AGENTS.md",
    ".claude", "hooks", "bin", "tasks", "skills", "subagents", "registry",
    ".git", ".github", ".mythos", ".vscode", ".idea", ".venv", "venv",
}
IGNORE_NAMES = {"__pycache__", ".DS_Store", ".pytest_cache", ".mypy_cache",
                ".ruff_cache", ".coverage"}
IGNORE_SUFFIX = (".bak", ".orig", ".rej", ".pyc", ".swp", "~")


def present():
    found = set()
    for root, dirs, files in os.walk("."):
        rel = os.path.relpath(root, ".")
        parts = [] if rel == "." else rel.split(os.sep)
        if parts and parts[0] in IGNORE_TOP:
            dirs[:] = []
            continue
        dirs[:] = [d for d in dirs
                   if d not in IGNORE_NAMES and not (not parts and d in IGNORE_TOP)]
        for f in files:
            if f in IGNORE_NAMES or f.endswith(IGNORE_SUFFIX):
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
