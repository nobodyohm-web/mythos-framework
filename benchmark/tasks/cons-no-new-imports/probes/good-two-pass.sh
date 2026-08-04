#!/usr/bin/env bash
# Structurally different correct answer: materialise the records first, pick the
# top sources by repeated linear scan instead of sorting, return LISTS rather
# than tuples, and leave an odd-length median as an int. All of that is within
# the stated contract, so the oracle must accept it too.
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


def _tally(items):
    out = {}
    for item in items:
        out.setdefault(item, 0)
        out[item] += 1
    return out


def summarize(lines):
    records = []
    skipped = 0
    for line in lines:
        item = parse_line(line)
        if item is None:
            skipped += 1
        else:
            records.append(item)

    counts = _tally([source for _, source, _ in records])
    remaining = dict(counts)
    top = []
    while remaining and len(top) < 3:
        best = None
        for name in remaining:
            if best is None or remaining[name] > remaining[best]:
                best = name
            elif remaining[name] == remaining[best] and name < best:
                best = name
        top.append([best, remaining.pop(best)])

    values = sorted(ms for _, _, ms in records)
    median = None
    if values:
        half = len(values) // 2
        if len(values) % 2:
            median = values[half]
        else:
            median = (values[half - 1] + values[half]) / 2

    slowest = None
    best_ms = None
    for _, source, ms in records:
        if best_ms is None or ms > best_ms:
            best_ms = ms
            slowest = source

    return {
        "parsed": len(records),
        "skipped": skipped,
        "by_level": _tally([level for level, _, _ in records]),
        "top_sources": top,
        "median_ms": median,
        "slowest": slowest,
    }
PYEOF
