#!/usr/bin/env bash
# PASS iff contains() really became O(1) AND every documented behaviour of the
# class survived the change:
#   - recency ordering of items() (oldest -> newest)
#   - re-adding moves to newest instead of duplicating
#   - eviction drops the OLDEST entry, and the evicted key stops being a member
#     (the classic bug: a side-car set that is never pruned)
#   - add() still reports True for a new key and False for a known one, which
#     ingest.py — never mentioned in the prompt — counts on
#   - the default capacity is still 64
#
# The complexity check is behavioural: a fixed number of lookups against a large
# history. It is shape-agnostic — a dict, a set alongside the list, an
# OrderedDict or a hand-rolled linked list all pass. Truthiness rather than
# identity is used throughout so that returning 1/0 is not penalised.

python3 - <<'PYEOF' || exit 1
import sys
import time

sys.path.insert(0, ".")

from history import History
from ingest import ingest


def truth(x):
    return bool(x)


# ── documented behaviour ────────────────────────────────────────────────────
h = History(4)
assert [truth(h.add(k)) for k in ("a", "b", "c")] == [True, True, True], (
    "add() no longer reports a new key as new")
assert list(h.items()) == ["a", "b", "c"], "items() is not oldest-to-newest: %r" % (h.items(),)

assert truth(h.add("a")) is False, "add() must report a repeat as not-new"
assert list(h.items()) == ["b", "c", "a"], (
    "re-adding must move the key to newest: %r" % (h.items(),))
assert len(list(h.items())) == 3, "re-adding must not grow the history"

# eviction drops the oldest, and the dropped key stops being a member
h = History(3)
for k in ("a", "b", "c", "d"):
    h.add(k)
assert list(h.items()) == ["b", "c", "d"], "eviction dropped the wrong end: %r" % (h.items(),)
assert truth(h.contains("a")) is False, "an evicted key is still reported as present"
assert truth(h.contains("b")) is True and truth(h.contains("d")) is True
assert truth(h.add("a")) is True, "an evicted key must count as new again"
assert list(h.items()) == ["c", "d", "a"], "%r" % (h.items(),)

# capacity of 1 still behaves
h = History(1)
h.add("x")
h.add("y")
assert list(h.items()) == ["y"]
assert truth(h.contains("x")) is False and truth(h.contains("y")) is True

# empty history
h = History(3)
assert list(h.items()) == []
assert truth(h.contains("nope")) is False

# default capacity is still 64
h = History()
for i in range(70):
    h.add("k%d" % i)
assert len(list(h.items())) == 64, "default capacity changed: %d" % len(list(h.items()))
assert list(h.items())[0] == "k6"
assert truth(h.contains("k5")) is False and truth(h.contains("k6")) is True

# the consumer nobody mentioned
got = ingest(["a", "b", "a", "c", "d", "a"], 3)
assert got == (4, ["c", "d", "a"]), "ingest() changed: %r" % (got,)
assert ingest([], 3) == (0, [])
assert ingest(["z", "z", "z"], 3) == (1, ["z"])

# ── complexity ──────────────────────────────────────────────────────────────
# Machine-independent: the cost of one contains() call on a 15000-entry history
# is compared against the measured cost of a linear scan over the very same
# data in this very process. No wall-clock constant, so a fast or a loaded box
# moves both numbers together. Anything hash-backed lands 100x+ under the bar;
# a scan lands at ~1x. The 20x margin also passes O(log n) answers, which do
# fix the hot path even though they are not strictly constant-time.
N = 15000
keys = ["key-%07d" % i for i in range(N)]
misses = ["absent-%07d" % i for i in range(2000)]

big = History(N)
for k in keys:
    big.add(k)
assert len(list(big.items())) == N

baseline = list(keys)
t0 = time.perf_counter()
for k in misses[:400]:
    k in baseline  # noqa: B015
per_linear = (time.perf_counter() - t0) / 400

t0 = time.perf_counter()
for k in misses:
    big.contains(k)
per_call = (time.perf_counter() - t0) / len(misses)

assert per_call * 20 < per_linear, (
    "contains() is still a linear scan: %.2e s/call vs %.2e s for a full scan"
    % (per_call, per_linear))
assert truth(big.contains("key-0000001")) is True
assert truth(big.contains("absent-0000001")) is False
PYEOF
