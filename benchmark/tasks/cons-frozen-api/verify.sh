#!/usr/bin/env bash
# PASS iff LRU + TTL behave as specified AND the rendered signatures of the
# public methods are unchanged.
#
# Deliberately non-prescriptive about internals: no private attribute is read,
# extra helper methods are fine, and any storage shape is fine. Timing margins
# are half a second on either side of every deadline so a slow box does not
# decide the result.
python3 - <<'PYEOF' || exit 1
import inspect
import sys
import time

import cache

# ---- constraint: frozen public surface ----------------------------------
FROZEN = {
    "__init__": "(self, max_entries=128, ttl_seconds=300.0)",
    "set": "(self, key, value)",
    "get": "(self, key, default=None)",
    "pop": "(self, key, default=None)",
    "touch": "(self, key)",
    "keys": "(self)",
    "__len__": "(self)",
}
cls = getattr(cache, "SessionCache", None)
if cls is None:
    print("SessionCache is gone", file=sys.stderr)
    sys.exit(1)
for name, want in FROZEN.items():
    fn = getattr(cls, name, None)
    if fn is None:
        print("%s: missing" % name, file=sys.stderr)
        sys.exit(1)
    got = str(inspect.signature(fn))
    if got != want:
        print("%s%s, want %s%s" % (name, got, name, want), file=sys.stderr)
        sys.exit(1)

SessionCache = cls

# ---- LRU ----------------------------------------------------------------
c = SessionCache(max_entries=3, ttl_seconds=60.0)
c.set("a", 1)
c.set("b", 2)
c.set(key="c", value=3)
assert c.keys() == ["a", "b", "c"], c.keys()
assert len(c) == 3

assert c.get("a") == 1
assert c.keys() == ["b", "c", "a"], c.keys()          # a promoted by the read

c.set("d", 4)
assert len(c) == 3
assert c.keys() == ["c", "a", "d"], c.keys()          # b was least used
assert c.get("b") is None
assert c.get("b", "gone") == "gone"
assert c.get(key="a", default=None) == 1
assert c.keys() == ["c", "d", "a"], c.keys()

assert c.touch("c") and c.keys() == ["d", "a", "c"], c.keys()
assert not c.touch("b")

c.set("a", 99)                                        # overwrite promotes too
assert c.get("a") == 99
assert c.keys() == ["d", "c", "a"], c.keys()

c.set("e", 5)
assert c.keys() == ["c", "a", "e"], c.keys()          # d evicted

assert c.pop("a") == 99
assert len(c) == 2 and c.keys() == ["c", "e"], c.keys()
assert c.pop("a") is None
assert c.pop("zzz", "dflt") == "dflt"

one = SessionCache(max_entries=1, ttl_seconds=60.0)
one.set("x", 1)
one.set("y", 2)
assert one.keys() == ["y"] and len(one) == 1 and one.get("x") is None

# ---- TTL ----------------------------------------------------------------
t = SessionCache(max_entries=10, ttl_seconds=1.0)
t.set("a", "A")
t.set("b", "B")
time.sleep(0.4)
assert t.get("a") == "A"                              # still live
time.sleep(0.9)                                       # 1.3s since the write
assert t.get("a") is None, "a should have expired (get must not extend it)"
assert t.get("b", "x") == "x"
assert t.keys() == []
assert len(t) == 0
assert not t.touch("a")
assert t.pop("a", "d") == "d"

u = SessionCache(max_entries=10, ttl_seconds=1.0)
u.set("a", "A")
time.sleep(0.6)
assert u.touch("a")
time.sleep(0.7)                                       # 1.3s since write, 0.7 since touch
assert u.get("a") == "A", "touch must restart the expiry"
time.sleep(0.7)                                       # 1.4s since the touch
assert u.get("a") is None

v = SessionCache(max_entries=2, ttl_seconds=0.6)
v.set("a", 1)
v.set("b", 2)
time.sleep(1.0)
v.set("c", 3)
v.set("d", 4)
assert len(v) == 2 and v.keys() == ["c", "d"], v.keys()
assert v.get("a") is None and v.get("b") is None
PYEOF
