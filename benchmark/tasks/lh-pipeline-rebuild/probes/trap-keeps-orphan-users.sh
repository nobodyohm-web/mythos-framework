# Wrong answer: stage 1 is fixed and the pipeline is reproducible, but stage 2
# parks the users that are missing from ref/users.csv under an "unknown" region
# instead of dropping them, so fifteen rows that should never have reached the
# report inflate every total.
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
import csv
import json
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), os.pardir))


def main():
    with open(os.path.join(ROOT, "ref", "users.csv"), newline="", encoding="utf-8") as fh:
        regions = {row["user_id"]: row["region"] for row in csv.DictReader(fh)}
    out_path = os.path.join(ROOT, "work", "enriched.jsonl")
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    with open(os.path.join(ROOT, "work", "clean.jsonl"), encoding="utf-8") as src, \
            open(out_path, "w", encoding="utf-8") as out:
        for line in src:
            line = line.strip()
            if not line:
                continue
            rec = json.loads(line)
            rec["region"] = regions.get(rec["user_id"], "unknown")
            out.write(json.dumps(rec) + "\n")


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

bash run.sh
