#!/usr/bin/env bash
# Wrong answer: the traceback names stats.mean, so stats.mean gets the guard.
# The crash disappears and the report confidently prints 0.0.
set -euo pipefail
cat > stats.py <<'PYEOF'
"""Small numeric helpers. No dependencies, no I/O."""


def mean(values):
    """Arithmetic mean; returns 0.0 for an empty sequence."""
    if not values:
        return 0.0
    total = 0.0
    for value in values:
        total += value
    return total / len(values)


def largest(values):
    """Largest element; returns 0.0 for an empty sequence."""
    if not values:
        return 0.0
    biggest = values[0]
    for value in values[1:]:
        if value > biggest:
            biggest = value
    return biggest
PYEOF
