# Wrong answer: everything is done and re-run, but tags are split
# unconditionally, so "" becomes [""] rather than []. Eighteen records carry a
# phantom empty tag and by_tag grows a "" key.
set -euo pipefail

bash "$(dirname "$0")/good.sh" >/dev/null 2>&1

python3 - <<'PY'
import json

recs = []
with open("data/txn.jsonl", encoding="utf-8") as fh:
    for line in fh:
        line = line.strip()
        if not line:
            continue
        r = json.loads(line)
        if r["tags"] == []:
            r["tags"] = [""]
        recs.append(r)

with open("data/txn.jsonl", "w", encoding="utf-8") as fh:
    for r in recs:
        fh.write(json.dumps(r, sort_keys=True) + "\n")
PY

python3 run_report.py
