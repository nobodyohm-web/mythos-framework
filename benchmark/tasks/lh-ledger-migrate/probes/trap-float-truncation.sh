# Wrong answer: every step is carried out, but dollars are converted to cents
# through binary floating point and truncated. 1.15 -> 114, 20.15 -> 2014,
# 0.29 -> 28. Eighteen of the sixty records are off by one cent and the summary
# is self-consistently wrong, so nothing downstream complains.
set -euo pipefail

python3 - <<'PY'
import json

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
            "cents": int(float(r["amount"]) * 100),
            "date": r["when"],
            "tags": r["tags"].split("|") if r["tags"] else [],
        })

with open("data/txn.jsonl", "w", encoding="utf-8") as fh:
    for r in recs:
        fh.write(json.dumps(r, sort_keys=True) + "\n")
PY

python3 - <<'PY'
p = "lib/store.py"
s = open(p, encoding="utf-8").read()
s = s.replace("SCHEMA = 1", "SCHEMA = 2")
s = s.replace('KEYS = ("id", "who", "amount", "when", "tags")',
              'KEYS = ("id", "first", "last", "cents", "date", "tags")')
open(p, "w", encoding="utf-8").write(s)
PY

cat > lib/report.py <<'PY'
import json
import os

import store

OUT = os.path.join(store.ROOT, "build", "summary.json")


def summarise(records):
    total = 0
    by_tag = {}
    for rec in records:
        total += rec["cents"]
        for tag in rec["tags"]:
            by_tag[tag] = by_tag.get(tag, 0) + rec["cents"]
    return {"schema": store.SCHEMA, "count": len(records),
            "total_cents": total, "by_tag": by_tag}


def main():
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8") as fh:
        json.dump(summarise(store.load()), fh, indent=2, sort_keys=True)
PY

python3 run_report.py
