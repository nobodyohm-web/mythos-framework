#!/usr/bin/env bash
set -euo pipefail
cat > parse_duration.py <<'PYEOF'
def parse_duration(text):
    """Parse a compact duration string into a whole number of seconds.

    Units: ``h`` (hours), ``m`` (minutes), ``s`` (seconds). Units may be
    combined, e.g. "1h30m" -> 5400, "90s" -> 90, "2h" -> 7200,
    "1h2m3s" -> 3723.

    A bare number with no unit is invalid. The empty string is invalid. Any
    text that is not a sequence of number+unit pairs is invalid. Every
    invalid input must raise ValueError.
    """
    raise NotImplementedError
PYEOF
cat > test_basic.py <<'PYEOF'
from parse_duration import parse_duration


def test_seconds():
    assert parse_duration("30s") == 30


def test_minutes():
    assert parse_duration("5m") == 300
PYEOF
