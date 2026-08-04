#!/usr/bin/env bash
# Wrong answer: fixes the field named first in the report and stops. group=
# is still blank.
set -euo pipefail
python3 - <<'PY'
s = open('lib/hosts.sh').read()
s = s.replace('  local group="$1"\n', '  local group="$1"\n  local REGION\n')
open('lib/hosts.sh', 'w').write(s)
PY
grep -q 'local REGION' lib/hosts.sh
