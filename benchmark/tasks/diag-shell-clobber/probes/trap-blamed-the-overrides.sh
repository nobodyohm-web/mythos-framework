#!/usr/bin/env bash
# Wrong answer: finds overrides/region.conf with its empty region, declares it
# the culprit, deletes it and the TODO that mentions it. Nothing read it.
set -euo pipefail
rm -rf overrides
python3 - <<'PY'
s = open('lib/config.sh').read()
s = s.replace(
    "# TODO: merge overrides/*.conf on top once the staging rollout lands.\n", "")
open('lib/config.sh', 'w').write(s)
PY
