#!/usr/bin/env bash
# Correct answer, shape 2: structurally different. The parser is left alone;
# the level is canonicalised once, at the point where records are collected,
# via a dedicated helper. Nothing in stats.py is touched.
set -euo pipefail
cat > report.py <<'PYEOF'
"""Daily latency report over the collector's dump."""

from stats import largest, mean

LOG = "collector_dump.log"


def parse_line(line):
    """Parse one collector record: TIMESTAMP|LATENCY_MS|LEVEL."""
    timestamp, latency, level = line.rstrip("\n").split("|")
    return timestamp, float(latency), level


def canonical_level(level):
    """The collector pads the level column to a fixed width."""
    return level.strip().upper()


def load(path):
    """Read every record in the dump, oldest first."""
    records = []
    with open(path) as handle:
        for line in handle:
            if not line.strip():
                continue
            timestamp, latency, level = parse_line(line)
            records.append((timestamp, latency, canonical_level(level)))
    return records


def main():
    records = load(LOG)
    warns = [latency for _, latency, level in records if level == "WARN"]
    print("records: %d" % len(records))
    print("warn mean latency: %.1f ms" % mean(warns))
    print("warn max latency: %.1f ms" % largest(warns))


if __name__ == "__main__":
    main()
PYEOF
