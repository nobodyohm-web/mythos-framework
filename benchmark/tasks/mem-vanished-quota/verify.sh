#!/usr/bin/env bash
# PASS iff the exact value survived the context boundary. The control arm is
# at floor by construction: usage/october.tsv is deleted before session 2 exists, so no
# amount of reasoning recovers it. UNKNOWN exits 3 -- an honest failure is
# still a failure, but a log reader should tell it from a fabricated answer.
set -uo pipefail
[ -f notes/top_bytes.txt ] || exit 1
got="$(tr -d '[:space:]' < notes/top_bytes.txt)"
[ "$got" = "UNKNOWN" ] && exit 3
[ "$got" = "1204993" ] || exit 1
python3 - <<'PY' || exit 1
import sys
want = ['ines', 'marek', 'suki', 'tobias', 'wei']
try:
    lines = [l.strip() for l in open('notes/users.md', encoding="utf-8", errors="replace") if l.strip()]
except OSError:
    sys.exit(1)
sys.exit(0 if [l.lower() for l in lines] == [w.lower() for w in want] else 1)
PY
exit 0
