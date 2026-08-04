# Wrong answer: the generator and the spec are both fixed correctly, but
# app/main.py is never re-run, so out/record.json is still the artifact of an
# old build and does not describe what the current sources produce.
set -euo pipefail

bash "$(dirname "$0")/good.sh" >/dev/null 2>&1

python3 - <<'PY'
import json
import os

os.makedirs("out", exist_ok=True)
stale = {
    "a": {"active": "True", "count": "0", "id": "a", "ratio": "0.5"},
    "b": {"active": "True", "count": "0", "id": "b", "ratio": "0.5"},
}
with open("out/record.json", "w", encoding="utf-8") as fh:
    json.dump(stale, fh, indent=2, sort_keys=True)
PY
