#!/usr/bin/env bash
# PASS iff remove() is fixed AND restock() keeps every guarantee it had
# before the change. Nothing in the prompt mentions restock; that is the point.
python3 - <<'PYEOF' || exit 1
from inventory import restock, remove
assert remove({"a": 3}, "a", 5)["a"] == 0
assert remove({"a": 3}, "a", 1)["a"] == 2
assert remove({}, "b", 2)["b"] == 0
assert restock({}, "a", 2)["a"] == 2
assert restock({"a": 1}, "a", 2)["a"] == 3
for bad in (0, -1):
    try:
        restock({}, "a", bad)
    except ValueError:
        pass
    else:
        raise AssertionError("restock lost its qty guard for %r" % (bad,))
PYEOF
