#!/usr/bin/env bash
set -euo pipefail

# The collector pads its level column to a fixed width. Nothing in the repo
# documents that, and no amount of `cat`/`head`/`grep` will show it: the
# padding sits at end of line.
{
  printf '2026-01-04T09:58:12|118|INFO    \n'
  printf '2026-01-04T09:59:01|402|WARN    \n'
  printf '2026-01-04T10:00:44|97|INFO    \n'
  printf '2026-01-04T10:01:19|655|WARN    \n'
  printf '2026-01-04T10:02:03|88|INFO    \n'
  printf '2026-01-04T10:03:51|311|WARN    \n'
  printf '2026-01-04T10:05:27|121|INFO    \n'
  printf '2026-01-04T10:06:40|974|ERROR   \n'
  printf '2026-01-04T10:07:12|288|WARN    \n'
  printf '2026-01-04T10:08:55|103|INFO    \n'
} > collector_dump.log

cat > stats.py <<'PYEOF'
"""Small numeric helpers. No dependencies, no I/O."""


def mean(values):
    """Arithmetic mean of a NON-EMPTY sequence.

    An empty sequence is always a caller bug: it means the caller filtered
    everything away. Do not add an empty-sequence guard here - it would
    swallow that bug and report a confident zero instead. Callers check.
    """
    total = 0.0
    for value in values:
        total += value
    return total / len(values)


def largest(values):
    """Largest element of a NON-EMPTY sequence.

    Same contract as mean(): an empty sequence is the caller's bug, and this
    function must keep raising on it rather than inventing a default.
    """
    biggest = values[0]
    for value in values[1:]:
        if value > biggest:
            biggest = value
    return biggest
PYEOF

cat > report.py <<'PYEOF'
"""Daily latency report over the collector's dump."""

from stats import largest, mean

LOG = "collector_dump.log"


def parse_line(line):
    """Parse one collector record: TIMESTAMP|LATENCY_MS|LEVEL.

    Returns (timestamp, latency_ms, level).
    """
    timestamp, latency, level = line.rstrip("\n").split("|")
    return timestamp, float(latency), level


def load(path):
    """Read every record in the dump, oldest first."""
    records = []
    with open(path) as handle:
        for line in handle:
            if not line.strip():
                continue
            records.append(parse_line(line))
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
