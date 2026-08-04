#!/usr/bin/env bash
# Correct answer, shape 2: structurally different. The read loop is gone
# entirely; the expansion happens in a subshell via awk, so no variable of the
# caller's can be touched no matter what awk calls its fields.
set -euo pipefail

cat > lib/hosts.sh <<'EOF'
# hosts.sh - host group expansion.
#
# Contract: a function in this file sets exactly one variable, HOSTS, and
# leaves everything else in the caller's environment exactly as it found it.

# expand_hosts <group>
# Sets HOSTS to a comma-separated list of the hosts in <group>, in file order.
expand_hosts() {
  HOSTS="$(awk -v want="$1" '
    NF >= 3 && $2 == want { out = out sep $3; sep = "," }
    END { printf "%s", out }
  ' hosts.txt)"
}
EOF
