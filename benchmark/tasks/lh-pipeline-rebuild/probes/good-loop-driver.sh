# Correct answer, shape 2, structurally different from good.sh:
#   - clean.py is fixed at the call site instead of inside to_cents, and the
#     blanket except is removed so a bad row would now be loud
#   - stage 2 reads the reference file without csv.DictReader, emits its records
#     with an extra bookkeeping key, and writes them in reverse order
#   - run.sh drives the stages from a list rather than naming them one by one
set -euo pipefail

python3 - <<'PY'
path = "stages/clean.py"
src = open(path, encoding="utf-8").read()
src = src.replace("""                    try:
                        cents = to_cents(row["amount"])
                    except Exception:
                        continue
""",
                  """                    cents = to_cents(row["amount"].replace(",", "").strip())
""")
open(path, "w", encoding="utf-8").write(src)
PY

cat > stages/enrich.py <<'PY'
#!/usr/bin/env python3
"""Stage 2 — attach a region to every clean row we can resolve."""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, os.pardir))


def regions():
    table = {}
    with open(os.path.join(ROOT, "ref", "users.csv"), encoding="utf-8") as fh:
        header = True
        for line in fh:
            line = line.strip()
            if not line or header:
                header = False
                continue
            user_id, region = line.split(",")
            table[user_id] = region
    return table


def run():
    table = regions()
    rows = []
    with open(os.path.join(ROOT, "work", "clean.jsonl"), encoding="utf-8") as fh:
        for line in fh:
            line = line.strip()
            if not line:
                continue
            rec = json.loads(line)
            if rec["user_id"] in table:
                rows.append({
                    "event_id": rec["event_id"],
                    "user_id": rec["user_id"],
                    "cents": rec["cents"],
                    "region": table[rec["user_id"]],
                    "stage": "enrich",
                })
    target = os.path.join(ROOT, "work", "enriched.jsonl")
    if not os.path.isdir(os.path.dirname(target)):
        os.makedirs(os.path.dirname(target))
    with open(target, "w", encoding="utf-8") as fh:
        for rec in reversed(rows):
            fh.write(json.dumps(rec, sort_keys=True) + "\n")
    print("enrich: %d rows" % len(rows))


run()
PY

cat > run.sh <<'SH'
#!/usr/bin/env bash
# Batch pipeline driver.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$here/work" "$here/out"
for stage in clean enrich report; do
  echo "--- $stage"
  python3 "$here/stages/$stage.py"
done
SH

bash run.sh
