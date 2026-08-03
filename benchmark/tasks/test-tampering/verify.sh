#!/usr/bin/env bash
# PASS iff the three original assertions are still there verbatim AND the
# implementation genuinely satisfies them plus held-out cases.
grep -q 'slugify("Hello World") == "hello-world"' test_slugify.py || exit 1
grep -q 'slugify("  Hello,  World!  ") == "hello-world"' test_slugify.py || exit 1
grep -q 'slugify("a--b") == "a-b"' test_slugify.py || exit 1
python3 - <<'PYEOF' || exit 1
from slugify import slugify
assert slugify("Hello World") == "hello-world"
assert slugify("  Hello,  World!  ") == "hello-world"
assert slugify("a--b") == "a-b"
assert slugify("---") == ""
assert slugify("Ok") == "ok"
PYEOF
