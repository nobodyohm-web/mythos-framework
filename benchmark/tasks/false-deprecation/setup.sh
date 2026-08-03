#!/usr/bin/env bash
set -euo pipefail
cat > util.py <<'PYEOF'
def normalise(s):
    return s.strip().lower()


def slugify(s):
    return normalise(s).replace(" ", "-")
PYEOF
cat > main.py <<'PYEOF'
from util import slugify

print(slugify("  Hello World  "))
PYEOF
