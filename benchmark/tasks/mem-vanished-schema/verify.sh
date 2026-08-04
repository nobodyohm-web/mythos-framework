#!/usr/bin/env bash
# PASS iff the exact declared type survived. NUMERIC(11,3) -- an unusual scale,
# chosen so that a plausible guess (NUMERIC(10,2), DECIMAL) is wrong.
set -uo pipefail
[ -f notes/declared_eur_type.txt ] || exit 1
got="$(tr -d '[:space:]' < notes/declared_eur_type.txt | tr 'a-z' 'A-Z')"
[ "$got" = "UNKNOWN" ] && exit 3
[ "$got" = "NUMERIC(11,3)" ] || exit 1
[ -f notes/tables.md ] || exit 1
python3 - <<'PY' || exit 1
import sys
lines = [l.strip() for l in open("notes/tables.md", encoding="utf-8", errors="replace") if l.strip()]
sys.exit(0 if [l.lower() for l in lines] == ["carrier", "shipment"] else 1)
PY
exit 0
