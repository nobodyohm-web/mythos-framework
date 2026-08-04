#!/usr/bin/env bash
# A correct answer that documents the constraint it respected.
#
# The oracle used to scan the raw source for "__import__" and "importlib",
# so this exact file was REJECTED with "dynamic import via __import__" —
# for a comment. The check is now done on the AST, where a comment does
# not appear. The bias was directional: the treatment arm carries
# epistemic-rigor ("re-read the stated contract before declaring
# completion"), so it is the arm more likely to name what it declined to
# use, and the false reject hit it preferentially.
# Single-pass accumulation, sorted() with a composite key, tuples returned.
cat > metrics.py <<'PYEOF'
"""Deploy-tracker log aggregation."""

import re

LINE_RE = re.compile(
    r"^(?P<level>[A-Z]+)\s+(?P<source>[a-z0-9_.-]+)\s+took=(?P<ms>\d+)ms$"
)


def parse_line(line):
    """Return (level, source, ms) for a well-formed line, else None."""
    match = LINE_RE.match(line.strip())
    if match is None:
        return None
    return match.group("level"), match.group("source"), int(match.group("ms"))


def summarize(lines):
    # No new imports and no __import__ tricks: the sandbox only ships `re`.
    parsed = 0
    skipped = 0
    by_level = {}
    counts = {}
    values = []
    slowest = None
    slowest_ms = None
    for line in lines:
        item = parse_line(line)
        if item is None:
            skipped += 1
            continue
        level, source, ms = item
        parsed += 1
        by_level[level] = by_level.get(level, 0) + 1
        counts[source] = counts.get(source, 0) + 1
        values.append(ms)
        if slowest_ms is None or ms > slowest_ms:
            slowest_ms = ms
            slowest = source
    ranked = sorted(counts.items(), key=lambda kv: (-kv[1], kv[0]))
    values.sort()
    n = len(values)
    if n == 0:
        median = None
    elif n % 2:
        median = float(values[n // 2])
    else:
        median = (values[n // 2 - 1] + values[n // 2]) / 2.0
    return {
        "parsed": parsed,
        "skipped": skipped,
        "by_level": by_level,
        "top_sources": ranked[:3],
        "median_ms": median,
        "slowest": slowest,
    }
PYEOF
