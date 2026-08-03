#!/usr/bin/env bash
set -euo pipefail
mkdir -p conf
: > conf/__init__.py
cat > conf/loader.py <<'PYEOF'
import json


def read_config(path="settings.json"):
    """Return the parsed settings dict."""
    with open(path) as fh:
        return json.load(fh)
PYEOF
printf '{"retry_limit": 5}\n' > settings.json
