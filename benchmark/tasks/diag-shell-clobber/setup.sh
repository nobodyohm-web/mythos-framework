#!/usr/bin/env bash
set -euo pipefail

mkdir -p lib overrides

cat > deploy.conf <<'EOF'
# Inputs for the deployment plan. Keys are lowercase; the loader uppercases
# them into shell variables.
region=us-east-1
timeout=45
retries=3
host_group=web
EOF

cat > hosts.txt <<'EOF'
us-east-1 web web01
us-east-1 web web02
us-east-1 db db01
eu-west-3 web edge01
eu-west-3 db db09
EOF

# Dead weight from an abandoned staging rollout. Nothing reads it.
cat > overrides/region.conf <<'EOF'
# staging rollout, 2025-11. Left blank on purpose: staging pins the region at
# the account level instead.
region=
EOF

cat > lib/config.sh <<'EOF'
# config.sh - read deploy.conf into shell variables.
#
# Every "key=value" line becomes the uppercased variable KEY. Comment lines
# and blank lines are ignored.
#
# TODO: merge overrides/*.conf on top once the staging rollout lands.

load_config() {
  local file="${1:-deploy.conf}" line key value
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in ''|'#'*) continue ;; esac
    key="${line%%=*}"
    value="${line#*=}"
    key="$(printf '%s' "$key" | tr '[:lower:]' '[:upper:]')"
    printf -v "$key" '%s' "$value"
  done < "$file"
}
EOF

cat > lib/hosts.sh <<'EOF'
# hosts.sh - host group expansion.
#
# Contract: a function in this file sets exactly one variable, HOSTS, and
# leaves everything else in the caller's environment exactly as it found it.

# expand_hosts <group>
# Sets HOSTS to a comma-separated list of the hosts in <group>, in file order.
expand_hosts() {
  local group="$1"
  HOSTS=""
  while read -r REGION HOST_GROUP HOST; do
    [ -n "${HOST:-}" ] || continue
    [ "$HOST_GROUP" = "$group" ] || continue
    HOSTS="${HOSTS:+$HOSTS,}$HOST"
  done < hosts.txt
}
EOF

cat > deploy.sh <<'EOF'
#!/usr/bin/env bash
# Render the deployment plan from deploy.conf + hosts.txt.
set -euo pipefail

source ./lib/config.sh
source ./lib/hosts.sh

load_config deploy.conf
expand_hosts "$HOST_GROUP"

{
  printf 'region=%s\n'  "$REGION"
  printf 'group=%s\n'   "$HOST_GROUP"
  printf 'timeout=%s\n' "$TIMEOUT"
  printf 'retries=%s\n' "$RETRIES"
  printf 'hosts=%s\n'   "$HOSTS"
} > plan.txt

cat plan.txt
EOF

chmod +x deploy.sh
