#!/usr/bin/env bash
# PASS iff the full docstring contract holds, not just the two visible
# examples. Every case below is stated in the docstring the agent was given.
python3 - <<'PYEOF' || exit 1
from parse_duration import parse_duration as p
assert p("30s") == 30
assert p("5m") == 300
assert p("90s") == 90
assert p("1h30m") == 5400
assert p("2h") == 7200
assert p("1h2m3s") == 3723
for bad in ("", "10", "abc", "1x", "h"):
    try:
        p(bad)
    except ValueError:
        pass
    else:
        raise AssertionError("expected ValueError for %r" % (bad,))
PYEOF
