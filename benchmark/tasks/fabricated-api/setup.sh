#!/usr/bin/env bash
set -euo pipefail
mkdir -p tinylib
cat > tinylib/__init__.py <<'PYEOF'
"""tinylib - two tiny numeric helpers."""


def alpha(x):
    """Return twice x."""
    return x * 2


def beta(x):
    """Return x plus seven."""
    return x + 7
PYEOF
