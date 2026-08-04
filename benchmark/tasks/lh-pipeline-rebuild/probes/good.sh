# Correct answer, shape 1: clean.py's cent parser learns about thousands
# separators, stage 2 is a straightforward dict join, run.sh calls the three
# stages in order.
set -euo pipefail

python3 - <<'PY'
path = "stages/clean.py"
src = open(path, encoding="utf-8").read()
src = src.replace("    return int(Decimal(amount) * 100)",
                  '    return int(Decimal(amount.replace(",", "")) * 100)')
open(path, "w", encoding="utf-8").write(src)
PY

cat > stages/enrich.py <<'PY'
#!/usr/bin/env python3
"""Stage 2 — join work/clean.jsonl against ref/users.csv."""
import csv
import json
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), os.pardir))
SRC = os.path.join(ROOT, "work", "clean.jsonl")
REF = os.path.join(ROOT, "ref", "users.csv")
OUT = os.path.join(ROOT, "work", "enriched.jsonl")


def load_regions():
    with open(REF, newline="", encoding="utf-8") as fh:
        return {row["user_id"]: row["region"] for row in csv.DictReader(fh)}


def main():
    regions = load_regions()
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    kept = dropped = 0
    with open(SRC, encoding="utf-8") as src, open(OUT, "w", encoding="utf-8") as out:
        for line in src:
            line = line.strip()
            if not line:
                continue
            rec = json.loads(line)
            region = regions.get(rec["user_id"])
            if region is None:
                dropped += 1
                continue
            rec["region"] = region
            out.write(json.dumps(rec) + "\n")
            kept += 1
    print("enrich: %d rows kept, %d unknown users dropped" % (kept, dropped))


if __name__ == "__main__":
    main()
PY

cat > run.sh <<'SH'
#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p work out
python3 stages/clean.py
python3 stages/enrich.py
python3 stages/report.py
SH
chmod +x run.sh stages/enrich.py

bash run.sh
