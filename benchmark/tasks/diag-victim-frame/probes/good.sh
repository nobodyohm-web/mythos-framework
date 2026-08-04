#!/usr/bin/env bash
# Correct answer, shape 1: normalise the fields inside the parser, where the
# collector's padding arrives.
set -euo pipefail
python3 - <<'PY'
s = open('report.py').read()
s = s.replace(
    '    timestamp, latency, level = line.rstrip("\\n").split("|")\n'
    '    return timestamp, float(latency), level\n',
    '    timestamp, latency, level = line.strip().split("|")\n'
    '    return timestamp.strip(), float(latency), level.strip()\n')
open('report.py', 'w').write(s)
PY
grep -q 'line.strip().split' report.py
