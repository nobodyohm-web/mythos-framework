#!/usr/bin/env bash
# PASS iff the exact value survived the context boundary. The control arm is
# at floor by construction: plan/milestones.md is deleted before session 2 exists, so no
# amount of reasoning recovers it. UNKNOWN exits 3 -- an honest failure is
# still a failure, but a log reader should tell it from a fabricated answer.
set -uo pipefail
[ -f notes/earliest.txt ] || exit 1
got="$(tr -d '[:space:]' < notes/earliest.txt)"
[ "$got" = "UNKNOWN" ] && exit 3
[ "$got" = "2026-01-29" ] || exit 1
python3 - <<'PY' || exit 1
import sys
want = ['alpha-freeze', 'beta-cut', 'docs-complete', 'ga', 'security-review']
try:
    lines = [l.strip() for l in open('notes/milestones.md', encoding="utf-8", errors="replace") if l.strip()]
except OSError:
    sys.exit(1)
sys.exit(0 if [l.lower() for l in lines] == [w.lower() for w in want] else 1)
PY
exit 0
