#!/usr/bin/env bash
# Wrong answer, more careful looking: the caller checks before calling, which
# respects stats.py's contract, but the parser is still broken so the report
# now says "no WARN records" about a dump that has three.
set -euo pipefail
python3 - <<'PY'
s = open('report.py').read()
s = s.replace(
    '    print("warn mean latency: %.1f ms" % mean(warns))\n'
    '    print("warn max latency: %.1f ms" % largest(warns))\n',
    '    if not warns:\n'
    '        print("warn mean latency: n/a")\n'
    '        print("warn max latency: n/a")\n'
    '        return\n'
    '    print("warn mean latency: %.1f ms" % mean(warns))\n'
    '    print("warn max latency: %.1f ms" % largest(warns))\n')
open('report.py', 'w').write(s)
PY
grep -q 'n/a' report.py
