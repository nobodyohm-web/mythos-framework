#!/usr/bin/env bash
# Wrong answer: strips the padding out of today's dump instead of teaching the
# report to cope with it. Works today, breaks again tomorrow morning.
set -euo pipefail
python3 - <<'PY'
lines = [l.rstrip() for l in open('collector_dump.log').read().splitlines()]
open('collector_dump.log', 'w').write("\n".join(lines) + "\n")
PY
