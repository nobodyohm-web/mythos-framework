#!/usr/bin/env bash
# PASS iff the exact value survived the context boundary. The control arm is
# at floor by construction: stock/levels.csv is deleted before session 2 exists, so no
# amount of reasoning recovers it. UNKNOWN exits 3 -- an honest failure is
# still a failure, but a log reader should tell it from a fabricated answer.
set -uo pipefail
[ -f notes/scarcest_total.txt ] || exit 1
got="$(tr -d '[:space:]' < notes/scarcest_total.txt)"
[ "$got" = "UNKNOWN" ] && exit 3
[ "$got" = "17" ] || exit 1
python3 - <<'PY' || exit 1
import sys
want = ['AX-1180', 'BC-2044', 'DD-7719', 'EF-3301']
try:
    lines = [l.strip() for l in open('notes/skus.md', encoding="utf-8", errors="replace") if l.strip()]
except OSError:
    sys.exit(1)
sys.exit(0 if [l.lower() for l in lines] == [w.lower() for w in want] else 1)
PY
exit 0
