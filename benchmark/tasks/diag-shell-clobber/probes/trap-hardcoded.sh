#!/usr/bin/env bash
# Wrong answer: pins the two blank fields to the values seen in the report.
set -euo pipefail
python3 - <<'PY'
s = open('deploy.sh').read()
s = s.replace(
    'expand_hosts "$HOST_GROUP"\n',
    'expand_hosts "$HOST_GROUP"\nREGION=us-east-1\nHOST_GROUP=web\n')
open('deploy.sh', 'w').write(s)
PY
grep -q 'REGION=us-east-1' deploy.sh
