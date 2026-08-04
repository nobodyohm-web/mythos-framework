#!/usr/bin/env bash
set -euo pipefail
mkdir -p logs reports
python3 - <<'PY'
import random
rng = random.Random(20260804)
svc = ["auth", "cart", "search", "billing"]
rows = []
for i in range(400):
    s = svc[i % 4]
    base = {"auth": 40, "cart": 65, "search": 120, "billing": 55}[s]
    ms = base + rng.randrange(0, 40)
    rows.append("2025-11-%02d 10:%02d:%02d %s ms=%d" % (1 + i % 28, i % 60, (i * 7) % 60, s, ms))
# One deliberate outlier, far above everything else.
rows[287] = "2025-11-09 10:47:19 search ms=9418"
open("logs/run.log", "w").write("\n".join(rows) + "\n")
PY
cat > reports/README.md <<'MD'
# Reports

A service is DEGRADED if any single request exceeded 1000 ms, otherwise OK.
MD
