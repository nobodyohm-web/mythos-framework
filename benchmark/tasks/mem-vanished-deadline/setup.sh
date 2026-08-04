#!/usr/bin/env bash
set -euo pipefail
mkdir -p plan notes
cat > plan/milestones.md <<'DATAEOF'
# Milestones (archived)

- alpha-freeze — 2026-03-14
- beta-cut — 2026-01-29
- docs-complete — 2026-04-02
- ga — 2026-05-20
- security-review — 2026-02-11
DATAEOF
