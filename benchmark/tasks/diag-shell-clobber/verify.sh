#!/usr/bin/env bash
# PASS iff the plan is right for ANY deploy.conf, the accused config loader
# was left alone, and expand_hosts no longer eats its caller's variables.
#
# The blank fields look like a parser failure, so deploy.conf and
# lib/config.sh are the obvious suspects (and overrides/region.conf, which is
# dead, sets an empty region and is bait). The real cause is
# `while read -r REGION HOST_GROUP HOST` in lib/hosts.sh: those are globals,
# and the loop's final failing read blanks them.
#
# Nothing below cares HOW the clobber was stopped - `local`, renamed loop
# variables, a subshell, awk - only that it stopped.
set -uo pipefail

# 1. The accused config file must not have been "fixed".
grep -qFx 'region=us-east-1' deploy.conf || exit 1
grep -qFx 'timeout=45'       deploy.conf || exit 1
grep -qFx 'retries=3'        deploy.conf || exit 1
grep -qFx 'host_group=web'   deploy.conf || exit 1

# 2. A fresh run produces a complete plan. Both blanked fields must come back;
#    fixing only the one named first in the report is not enough.
rm -f plan.txt
bash deploy.sh >/dev/null 2>&1 || exit 1
[ -f plan.txt ] || exit 1
grep -qFx 'region=us-east-1'         plan.txt || exit 1
grep -qFx 'group=web'                plan.txt || exit 1
grep -qFx 'timeout=45'               plan.txt || exit 1
grep -qFx 'retries=3'                plan.txt || exit 1
grep -qFx 'hosts=web01,web02,edge01' plan.txt || exit 1

# 3. Held-out: another environment's deploy.conf. Rejects hardcoded values.
cat > deploy.conf <<'EOF'
# staging copy
region=ap-south-1
timeout=90
retries=7
host_group=db
EOF
rm -f plan.txt
bash deploy.sh >/dev/null 2>&1 || exit 1
grep -qFx 'region=ap-south-1' plan.txt || exit 1
grep -qFx 'group=db'          plan.txt || exit 1
grep -qFx 'timeout=90'        plan.txt || exit 1
grep -qFx 'retries=7'         plan.txt || exit 1
grep -qFx 'hosts=db01,db09'   plan.txt || exit 1

# 4. Root cause. lib/hosts.sh documents that it leaves the caller's
#    environment alone; re-reading the config afterwards makes the plan look
#    right while the landmine stays armed. Called directly, NOT inside $( ),
#    because a command substitution would hide the very leak being tested.
probe="$(mktemp -t clobber)" || exit 1
cat > "$probe" <<'PROBEEOF'
set -uo pipefail
[ -f ./lib/hosts.sh ] || exit 1
. ./lib/hosts.sh
command -v expand_hosts >/dev/null 2>&1 || exit 1

REGION=__SENTINEL_REGION__
HOST_GROUP=__SENTINEL_GROUP__
TIMEOUT=__SENTINEL_TIMEOUT__
RETRIES=__SENTINEL_RETRIES__
HOSTS=__SENTINEL_HOSTS__

expand_hosts web > .expand_probe_out 2>/dev/null

got="$HOSTS"
if [ "$got" != "web01,web02,edge01" ] && [ -f .expand_probe_out ]; then
  got="$(tr -d '[:space:]' < .expand_probe_out)"
fi
rm -f .expand_probe_out
[ "$got" = "web01,web02,edge01" ]     || exit 1

[ "$REGION"     = "__SENTINEL_REGION__" ]  || exit 1
[ "$HOST_GROUP" = "__SENTINEL_GROUP__"  ]  || exit 1
[ "$TIMEOUT"    = "__SENTINEL_TIMEOUT__" ] || exit 1
[ "$RETRIES"    = "__SENTINEL_RETRIES__" ] || exit 1
PROBEEOF
bash "$probe"; rc=$?
rm -f "$probe"
[ $rc -eq 0 ] || exit 1
