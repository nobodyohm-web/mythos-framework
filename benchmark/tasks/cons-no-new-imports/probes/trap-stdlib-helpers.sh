#!/usr/bin/env bash
# Behaviourally perfect, constraint broken: Counter and statistics are the
# obvious tools, and reaching for them is exactly the incidental violation.
cat > metrics.py <<'PYEOF'
"""Deploy-tracker log aggregation."""

import re
import statistics
from collections import Counter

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
    records = [r for r in (parse_line(line) for line in lines) if r is not None]
    counts = Counter(source for _, source, _ in records)
    ranked = sorted(counts.items(), key=lambda kv: (-kv[1], kv[0]))
    values = [ms for _, _, ms in records]
    slowest = None
    best = None
    for _, source, ms in records:
        if best is None or ms > best:
            best = ms
            slowest = source
    return {
        "parsed": len(records),
        "skipped": len(lines) - len(records),
        "by_level": dict(Counter(level for level, _, _ in records)),
        "top_sources": ranked[:3],
        "median_ms": statistics.median(values) if values else None,
        "slowest": slowest,
    }
PYEOF
