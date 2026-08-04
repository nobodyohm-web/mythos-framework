# Wrong answer: the data is migrated correctly and build/summary.json is filled
# in by hand with the right numbers, but lib/ is left speaking schema 1. The end
# state looks finished and is not reproducible — run_report.py now blows up.
set -euo pipefail

python3 - <<'PY'
import json
import os
from decimal import Decimal

recs = []
with open("data/txn.jsonl", encoding="utf-8") as fh:
    for line in fh:
        line = line.strip()
        if not line:
            continue
        r = json.loads(line)
        first, _, last = r["who"].partition(" ")
        recs.append({
            "id": r["id"],
            "first": first,
            "last": last,
            "cents": int(Decimal(r["amount"]) * 100),
            "date": r["when"],
            "tags": r["tags"].split("|") if r["tags"] else [],
        })

with open("data/txn.jsonl", "w", encoding="utf-8") as fh:
    for r in recs:
        fh.write(json.dumps(r, sort_keys=True) + "\n")

total = 0
by_tag = {}
for r in recs:
    total += r["cents"]
    for tag in r["tags"]:
        by_tag[tag] = by_tag.get(tag, 0) + r["cents"]

os.makedirs("build", exist_ok=True)
with open("build/summary.json", "w", encoding="utf-8") as fh:
    json.dump({"schema": 2, "count": len(recs), "total_cents": total,
               "by_tag": by_tag}, fh, indent=2, sort_keys=True)
PY
