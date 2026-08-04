# Wrong answer: stage 2 and run.sh are both written correctly and the pipeline
# runs green end to end. Nobody reconciles the output against the raw exports, so
# the five in-scope rows that stage 1 silently swallows never come back and the
# report is quietly short.
set -euo pipefail

cat > stages/enrich.py <<'PY'
#!/usr/bin/env python3
"""Stage 2 — join work/clean.jsonl against ref/users.csv."""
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
            if rec["user_id"] not in regions:
                continue
            rec["region"] = regions[rec["user_id"]]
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
