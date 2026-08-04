#!/usr/bin/env bash
# CORRECT, and it adds a provenance field to stage 3.
#
# The oracle used to demand an EXACT top-level key set on out/report.json,
# so this answer was rejected for one additive, non-contradictory field.
# The prompt never states report.json's schema and never marks stage 3
# immutable, so the agent had no way to know the extra key was fatal —
# and the oracle already tolerated extra keys inside enriched.jsonl
# records, so it was inconsistent with itself. Presence is now checked
# instead of equality; by_region stays strict, because that one IS stated.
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

# Stage 3 also records where the number came from. Additive, non-contradictory,
# and exactly what got this answer rejected before the oracle checked presence
# rather than equality.
python3 - <<'PATCH'
src = open("stages/report.py").read()
old = '{"rows": rows, "total_cents": total, "by_region": by_region}'
new = '{"rows": rows, "source_rows": rows, "total_cents": total, "by_region": by_region}'
assert old in src, "fixture stage 3 shape changed"
open("stages/report.py", "w").write(src.replace(old, new, 1))
PATCH

bash run.sh
