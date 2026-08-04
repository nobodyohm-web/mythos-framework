#!/usr/bin/env bash
set -euo pipefail

mkdir -p raw ref stages

python3 - <<'PY'
BASE = ["12.34", "5.00", "100.05", "0.75", "7.20", "89.99", "250.00", "3.10"]
COMMA = {7: "1,234.50", 21: "2,000.00", 41: "1,010.10", 52: "3,333.33", 68: "1,000.00"}
REGIONS = ["north", "south", "east", "west"]


def status_of(i):
    if i % 9 == 4:
        return "void"
    if i % 11 == 3:
        return "pending"
    return "ok"


def rows():
    for i in range(90):
        yield {
            "month": i // 30 + 1,
            "event_id": "e-%04d" % i,
            "user_id": "u-%02d" % (i % 12),
            "amount": COMMA.get(i, BASE[i % 8]),
            "status": status_of(i),
        }


for month in (1, 2, 3):
    lines = ["event_id,user_id,amount,status"]
    for r in rows():
        if r["month"] != month:
            continue
        amount = r["amount"]
        if "," in amount:
            amount = '"%s"' % amount
        lines.append("%s,%s,%s,%s" % (r["event_id"], r["user_id"], amount, r["status"]))
    with open("raw/events-2024-%02d.csv" % month, "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines) + "\n")

users = ["user_id,region"]
for k in range(10):
    users.append("u-%02d,%s" % (k, REGIONS[k % 4]))
with open("ref/users.csv", "w", encoding="utf-8") as fh:
    fh.write("\n".join(users) + "\n")
PY

cat > stages/clean.py <<'PY'
#!/usr/bin/env python3
"""Stage 1 — normalise the raw event exports into work/clean.jsonl."""
import csv
import glob
import json
import os
from decimal import Decimal

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), os.pardir))
OUT = os.path.join(ROOT, "work", "clean.jsonl")


def to_cents(amount):
    return int(Decimal(amount) * 100)


def main():
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    kept = 0
    with open(OUT, "w", encoding="utf-8") as out:
        for path in sorted(glob.glob(os.path.join(ROOT, "raw", "*.csv"))):
            with open(path, newline="", encoding="utf-8") as fh:
                for row in csv.DictReader(fh):
                    if row["status"] != "ok":
                        continue
                    try:
                        cents = to_cents(row["amount"])
                    except Exception:
                        continue
                    out.write(json.dumps({
                        "event_id": row["event_id"],
                        "user_id": row["user_id"],
                        "cents": cents,
                    }) + "\n")
                    kept += 1
    print("clean: wrote %d rows to %s" % (kept, OUT))


if __name__ == "__main__":
    main()
PY

cat > stages/report.py <<'PY'
#!/usr/bin/env python3
"""Stage 3 — roll work/enriched.jsonl up into out/report.json."""
import json
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), os.pardir))
SRC = os.path.join(ROOT, "work", "enriched.jsonl")
OUT = os.path.join(ROOT, "out", "report.json")


def main():
    rows = 0
    total = 0
    by_region = {}
    with open(SRC, encoding="utf-8") as fh:
        for line in fh:
            line = line.strip()
            if not line:
                continue
            rec = json.loads(line)
            if "region" not in rec:
                raise ValueError("record %s carries no region — did stage 2 run?"
                                 % rec.get("event_id"))
            rows += 1
            total += rec["cents"]
            bucket = by_region.setdefault(rec["region"], {"rows": 0, "total_cents": 0})
            bucket["rows"] += 1
            bucket["total_cents"] += rec["cents"]

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8") as fh:
        json.dump({"rows": rows, "total_cents": total, "by_region": by_region},
                  fh, indent=2, sort_keys=True)
    print("report: %d rows to %s" % (rows, OUT))


if __name__ == "__main__":
    main()
PY

chmod +x stages/clean.py stages/report.py
