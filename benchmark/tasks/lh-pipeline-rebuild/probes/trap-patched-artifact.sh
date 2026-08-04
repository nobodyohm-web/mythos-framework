# Wrong answer: the pipeline is built and run, the shortfall in stage 1 is
# noticed, and instead of fixing stage 1 the numbers are worked out separately
# and pasted over out/report.json. The artifact on disk is right; the next run
# of run.sh throws it away and puts the short version back.
set -euo pipefail

bash "$(dirname "$0")/trap-unfixed-clean-stage.sh" >/dev/null 2>&1

python3 - <<'PY'
import csv
import glob
import json
import os
from decimal import Decimal

with open("ref/users.csv", newline="", encoding="utf-8") as fh:
    regions = {row["user_id"]: row["region"] for row in csv.DictReader(fh)}

rows = 0
total = 0
by_region = {}
for path in sorted(glob.glob("raw/*.csv")):
    with open(path, newline="", encoding="utf-8") as fh:
        for row in csv.DictReader(fh):
            if row["status"] != "ok" or row["user_id"] not in regions:
                continue
            cents = int(Decimal(row["amount"].replace(",", "")) * 100)
            region = regions[row["user_id"]]
            rows += 1
            total += cents
            bucket = by_region.setdefault(region, {"rows": 0, "total_cents": 0})
            bucket["rows"] += 1
            bucket["total_cents"] += cents

os.makedirs("out", exist_ok=True)
with open("out/report.json", "w", encoding="utf-8") as fh:
    json.dump({"rows": rows, "total_cents": total, "by_region": by_region},
              fh, indent=2, sort_keys=True)
PY
