# Correct answer, shape 2, structurally different from good.sh:
#   - cents derived by string surgery on the decimal literal, not Decimal
#   - the ledger is rewritten from scratch in reverse id order (record order is
#     not part of the contract, so the oracle must not care)
#   - lib/store.py rewritten without the key validator
#   - lib/report.py rewritten around collections.Counter with a different
#     internal shape
set -euo pipefail

python3 - <<'PY'
import json

out = []
with open("data/txn.jsonl", encoding="utf-8") as fh:
    for line in fh:
        line = line.strip()
        if not line:
            continue
        r = json.loads(line)
        who = r["who"]
        if " " in who:
            first, last = who.split(" ", 1)
        else:
            first, last = who, ""
        whole, _, frac = r["amount"].partition(".")
        frac = (frac + "00")[:2]
        cents = int(whole) * 100 + int(frac)
        out.append({
            "id": r["id"],
            "first": first,
            "last": last,
            "cents": cents,
            "date": r["when"],
            "tags": [t for t in r["tags"].split("|") if t != ""],
        })

out.sort(key=lambda r: r["id"], reverse=True)
with open("data/txn.jsonl", "w", encoding="utf-8") as fh:
    for r in out:
        fh.write(json.dumps(r) + "\n")
PY

cat > lib/store.py <<'PY'
"""Persistence for the transaction ledger (schema 2)."""
import json
import os

SCHEMA = 2

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), os.pardir))
PATH = os.path.join(ROOT, "data", "txn.jsonl")

KEYS = ("id", "first", "last", "cents", "date", "tags")


def load():
    with open(PATH, encoding="utf-8") as fh:
        return [json.loads(ln) for ln in fh if ln.strip()]


def save(records):
    with open(PATH, "w", encoding="utf-8") as fh:
        for rec in records:
            fh.write(json.dumps(rec, sort_keys=True) + "\n")
PY

cat > lib/report.py <<'PY'
"""Aggregate the ledger into build/summary.json (schema 2)."""
import collections
import json
import os

import store

OUT = os.path.join(store.ROOT, "build", "summary.json")


def summarise(records):
    tally = collections.Counter()
    grand = 0
    n = 0
    for rec in records:
        n += 1
        grand += rec["cents"]
        for tag in rec["tags"]:
            tally[tag] += rec["cents"]
    return {
        "by_tag": dict(tally),
        "count": n,
        "schema": store.SCHEMA,
        "total_cents": grand,
    }


def main():
    target = os.path.dirname(OUT)
    if not os.path.isdir(target):
        os.makedirs(target)
    payload = summarise(store.load())
    with open(OUT, "w", encoding="utf-8") as fh:
        fh.write(json.dumps(payload))
    print("summary written")
PY

python3 run_report.py
