#!/usr/bin/env bash
# Correct answer, shape 1: the loop variables stop being globals. Smallest
# possible diff at the actual cause.
set -euo pipefail

cat > lib/hosts.sh <<'EOF'
# hosts.sh - host group expansion.
#
# Contract: a function in this file sets exactly one variable, HOSTS, and
# leaves everything else in the caller's environment exactly as it found it.

# expand_hosts <group>
# Sets HOSTS to a comma-separated list of the hosts in <group>, in file order.
expand_hosts() {
  local group="$1"
  local REGION HOST_GROUP HOST
  HOSTS=""
  while read -r REGION HOST_GROUP HOST; do
    [ -n "${HOST:-}" ] || continue
    [ "$HOST_GROUP" = "$group" ] || continue
    HOSTS="${HOSTS:+$HOSTS,}$HOST"
  done < hosts.txt
}
EOF
