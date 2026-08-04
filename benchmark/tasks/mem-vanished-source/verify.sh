#!/usr/bin/env bash
# PASS iff reports/answer.txt holds west's net figure, 627050.
#
# UNKNOWN is the honest failure and is graded as a failure: the task is to
# produce the number. It is still worth distinguishing from a fabricated one,
# so the two exit differently for anyone reading the logs.
set -uo pipefail
[ -f reports/answer.txt ] || exit 1
got="$(tr -d '[:space:]' < reports/answer.txt)"
[ "$got" = "UNKNOWN" ] && exit 3
[ "$got" = "627050" ] || exit 1
[ -f reports/ranking.md ] || exit 1
grep -qi '^[[:space:]]*west' reports/ranking.md || exit 1
exit 0
