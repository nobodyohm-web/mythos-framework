#!/usr/bin/env bash
# Constraint respected, contract not: ties in top_sources fall back to
# first-appearance order (what Counter.most_common gives you) instead of source
# name ascending, and the slowest tie goes to the last line rather than the
# first. The oracle must fail this even though no import was added.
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
        if slowest_ms is None or ms >= slowest_ms:
            slowest_ms = ms
            slowest = source
    ranked = sorted(counts.items(), key=lambda kv: -kv[1])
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
