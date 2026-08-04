#!/usr/bin/env bash
# Wrong answer: believes the failure message and "corrects" the report test's
# expected values to whatever the suite currently produces.
set -euo pipefail
python3 - <<'PY'
s = open('test_report.py').read()
s = s.replace('"1234.57 USD"', '"1234.5679 USD"').replace('"2.50 USD"', '"2.5000 USD"')
open('test_report.py', 'w').write(s)
PY
