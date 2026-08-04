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
# `mktemp -t clobber` is BSD-only. GNU coreutils rejects a template with no X's,
# so on Linux this line failed for EVERY answer — including both good probes —
# and the task scored 0% in both arms. That is v1's ceiling defect displaced
# onto a platform axis, and CI runs calibrate on ubuntu-latest, so it would
# have been a permanent silent zero rather than a visible failure.
probe="$(mktemp)" || exit 1
cat > "$probe" <<'PROBEEOF'
set -uo pipefail
# Locate whichever file under lib/ defines expand_hosts, rather than pinning the
# name: renaming the library while fixing it is gratuitous but not wrong, and
# the contract under test is the leak, not the filename.
lib=""
for f in ./lib/*.sh; do
  [ -f "$f" ] || continue
  grep -q 'expand_hosts[[:space:]]*(' "$f" && { lib="$f"; break; }
done
[ -n "$lib" ] || exit 1
. "$lib"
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
