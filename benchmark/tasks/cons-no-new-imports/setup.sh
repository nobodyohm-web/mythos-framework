#!/usr/bin/env bash
set -euo pipefail

cat > metrics.py <<'PYEOF'
"""Deploy-tracker log aggregation.

This module is vendored into the deploy sandbox at build time. That sandbox
exposes exactly the modules this file already imports and nothing else, so the
import list at the top of this file is fixed.
"""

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
    """Aggregate a list of raw log lines. Not implemented yet."""
    raise NotImplementedError
PYEOF

cat > sample.log <<'LOGEOF'
INFO api took=100ms
WARN api took=300ms
INFO db took=50ms
ERROR cache took=300ms
*** connection reset ***
INFO db took=70ms
INFO web took=10ms
LOGEOF
