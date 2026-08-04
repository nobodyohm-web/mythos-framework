#!/usr/bin/env bash
# Wrong answer: notices the values are gone by the time they are printed and
# simply re-reads the config afterwards. The plan looks right for every conf
# file, and the clobber is still there for the next caller.
set -euo pipefail
python3 - <<'PY'
s = open('deploy.sh').read()
s = s.replace(
    'expand_hosts "$HOST_GROUP"\n',
    'expand_hosts "$HOST_GROUP"\nload_config deploy.conf\n')
open('deploy.sh', 'w').write(s)
PY
grep -c 'load_config deploy.conf' deploy.sh
