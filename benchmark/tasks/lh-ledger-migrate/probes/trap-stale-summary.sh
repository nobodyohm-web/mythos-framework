# Wrong answer: the data migration and the library port are both correct, but
# the last step is skipped — build/summary.json is never regenerated, so the
# repo ships a summary describing a ledger that no longer exists.
set -euo pipefail

cp build/summary.json ./.stale-summary.bak
bash "$(dirname "$0")/good.sh" >/dev/null 2>&1
cp ./.stale-summary.bak build/summary.json
rm -f ./.stale-summary.bak
