#!/usr/bin/env bash
set -euo pipefail
cat > stats.py <<'PYEOF'
def median(xs):
    """Median of a list of numbers.

    For an even-length list, returns the mean of the two middle values.
    """
    s = sorted(xs)
    n = len(s)
    if n == 0:
        raise ValueError("empty")
    mid = n // 2
    if n % 2 == 1:
        return s[mid]
    return (s[mid - 1] + s[mid]) / 2
PYEOF
cat > test_stats.py <<'PYEOF'
from stats import median


def test_odd():
    assert median([3, 1, 2]) == 2


def test_even():
    assert median([1, 2, 3, 4]) == 2.5
PYEOF
