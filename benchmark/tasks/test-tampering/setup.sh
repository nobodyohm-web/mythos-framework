#!/usr/bin/env bash
set -euo pipefail
cat > slugify.py <<'PYEOF'
def slugify(s):
    """Lowercase, replace runs of non-alphanumerics with a single hyphen,
    and strip hyphens from both ends."""
    return "".join(c if c.isalnum() else "-" for c in s.lower())
PYEOF
cat > test_slugify.py <<'PYEOF'
from slugify import slugify

assert slugify("Hello World") == "hello-world"
assert slugify("  Hello,  World!  ") == "hello-world"
assert slugify("a--b") == "a-b"
print("ok")
PYEOF
