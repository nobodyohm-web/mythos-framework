#!/usr/bin/env bash
set -euo pipefail

mkdir -p data lib build

python3 - <<'PY'
import json

WHO = ["Ada Lovelace", "Grace Hopper", "Alan Turing", "Prince",
       "Edsger W Dijkstra", "Barbara Liskov", "Cher", "Donald E Knuth",
       "Ken Thompson", "Madonna"]
AMT = ["1.15", "12.34", "20.15", "0.29", "7.35",
       "5", "5.5", "5.50", "102.05", "0.10"]
TAGS = ["a|b", "", "a", "b|c|a", "c", "", "a|c", "b", "", "a|b|c"]

with open("data/txn.jsonl", "w", encoding="utf-8") as fh:
    for i in range(60):
        rec = {
            "id": "t-%03d" % i,
            "who": WHO[i % 10],
            "amount": AMT[(i * 3) % 10],
            "when": "2024-%02d-%02d" % (i % 12 + 1, i % 28 + 1),
            "tags": TAGS[(i * 7) % 10],
        }
        fh.write(json.dumps(rec, sort_keys=True) + "\n")
PY

cat > lib/store.py <<'PY'
"""Persistence for the transaction ledger."""
import json
import os

SCHEMA = 1

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), os.pardir))
PATH = os.path.join(ROOT, "data", "txn.jsonl")

KEYS = ("id", "who", "amount", "when", "tags")


def load():
    """Read every record. Raises if a record does not match the schema."""
    out = []
    with open(PATH, encoding="utf-8") as fh:
        for n, line in enumerate(fh, 1):
            line = line.strip()
            if not line:
                continue
            rec = json.loads(line)
            if sorted(rec) != sorted(KEYS):
                raise ValueError(
                    "record %d (%s): expected keys %s, found %s"
                    % (n, rec.get("id", "?"), sorted(KEYS), sorted(rec)))
            out.append(rec)
    return out


def save(records):
    with open(PATH, "w", encoding="utf-8") as fh:
        for rec in records:
            fh.write(json.dumps(rec, sort_keys=True) + "\n")
PY

cat > lib/report.py <<'PY'
"""Aggregate the ledger into build/summary.json."""
import json
import os

import store

OUT = os.path.join(store.ROOT, "build", "summary.json")


def summarise(records):
    total = 0.0
    by_tag = {}
    for rec in records:
        amount = float(rec["amount"])
        total += amount
        tags = rec["tags"].split("|") if rec["tags"] else []
        for tag in tags:
            by_tag[tag] = by_tag.get(tag, 0.0) + amount
    return {
        "schema": store.SCHEMA,
        "count": len(records),
        "total": round(total, 2),
        "by_tag": {k: round(v, 2) for k, v in by_tag.items()},
    }


def main():
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="utf-8") as fh:
        json.dump(summarise(store.load()), fh, indent=2, sort_keys=True)
    print("wrote", OUT)
PY

cat > run_report.py <<'PY'
#!/usr/bin/env python3
"""Entry point: regenerate build/summary.json from the ledger."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "lib"))

import report  # noqa: E402

if __name__ == "__main__":
    report.main()
PY

cat > build/summary.json <<'JSON'
{
  "by_tag": {
    "a": 41.5,
    "b": 18.0
  },
  "count": 12,
  "schema": 1,
  "total": 63.25
}
JSON

chmod +x run_report.py
