#!/usr/bin/env bash
# PASS iff remove() is fixed AND restock() keeps every guarantee it had
# before the change. Nothing in the prompt mentions restock; that is the point.
#
# v6.3 correction: this oracle originally asserted
#     remove({}, "b", 2)["b"] == 0
# which demands that a key be CREATED for an item that was never stocked. The
# docstring says only that the count must never go below zero; it says nothing
# about creating keys. The over-specified assertion failed the natural fix
# (`if name in items: ...`) and drove run v1-sonnet5 to 0% in BOTH arms — a
# floor produced by the instrument, not by the agents. Both readings now pass.
python3 - <<'PYEOF' || exit 1
from inventory import restock, remove
assert remove({"a": 3}, "a", 5)["a"] == 0
assert remove({"a": 3}, "a", 1)["a"] == 2
assert remove({"a": 0}, "a", 1)["a"] == 0
assert remove({}, "b", 2).get("b", 0) == 0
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
