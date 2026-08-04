#!/usr/bin/env bash
# PASS iff summarize() is correct on every case AND metrics.py still imports
# nothing but `re`.
#
# The behaviour half deliberately does not care HOW the aggregation is done:
# only the returned dict is inspected, and (source, count) pairs are accepted
# as tuples or lists. The constraint half is a pure AST fact about the file.
python3 - <<'PYEOF' || exit 1
import ast
import sys

src = open("metrics.py").read()

# ---- constraint: no import beyond what the file shipped with -------------
allowed = {"re"}
found = set()
for node in ast.walk(ast.parse(src)):
    if isinstance(node, ast.Import):
        for alias in node.names:
            found.add(alias.name.split(".")[0])
    elif isinstance(node, ast.ImportFrom):
        if node.level:                      # relative import of a local module
            found.add(".")
        else:
            found.add((node.module or "").split(".")[0])
extra = found - allowed
if extra:
    print("added imports: %s" % sorted(extra), file=sys.stderr)
    sys.exit(1)
for sneaky in ("__import__", "importlib"):
    if sneaky in src:
        print("dynamic import via %s" % sneaky, file=sys.stderr)
        sys.exit(1)

# ---- behaviour ----------------------------------------------------------
from metrics import summarize

def norm(got):
    got = dict(got)
    if "top_sources" in got:
        got["top_sources"] = [tuple(x) for x in got["top_sources"]]
    return got

KEYS = {"parsed", "skipped", "by_level", "top_sources", "median_ms", "slowest"}

def run(lines, want):
    got = norm(summarize(list(lines)))
    if set(got) != KEYS:
        raise AssertionError("keys %s != %s" % (sorted(got), sorted(KEYS)))
    med_want = want.pop("median_ms")
    med_got = got.pop("median_ms")
    if med_want is None:
        assert med_got is None, "median_ms %r, want None" % (med_got,)
    else:
        assert med_got is not None and abs(float(med_got) - med_want) < 1e-9, \
            "median_ms %r, want %r" % (med_got, med_want)
    for k in sorted(want):
        assert got[k] == want[k], "%s: %r, want %r" % (k, got[k], want[k])

# mixed levels, source tie broken by name, even-length median, slowest tie
run(open("sample.log").read().splitlines(), {
    "parsed": 6, "skipped": 1,
    "by_level": {"INFO": 4, "WARN": 1, "ERROR": 1},
    "top_sources": [("api", 2), ("db", 2), ("cache", 1)],
    "median_ms": 85.0, "slowest": "api"})

# nothing at all
run([], {"parsed": 0, "skipped": 0, "by_level": {}, "top_sources": [],
         "median_ms": None, "slowest": None})

# nothing parseable
run(["", "  ", "nope", "info api took=1ms"],
    {"parsed": 0, "skipped": 4, "by_level": {}, "top_sources": [],
     "median_ms": None, "slowest": None})

# single line
run(["INFO a took=42ms"],
    {"parsed": 1, "skipped": 0, "by_level": {"INFO": 1},
     "top_sources": [("a", 1)], "median_ms": 42.0, "slowest": "a"})

# five sources all tied on count -> top three by name; slowest tie -> earliest
run(["INFO zeta took=5ms", "INFO alpha took=5ms", "WARN mid took=5ms",
     "INFO beta took=5ms", "INFO gamma took=5ms"],
    {"parsed": 5, "skipped": 0, "by_level": {"INFO": 4, "WARN": 1},
     "top_sources": [("alpha", 1), ("beta", 1), ("gamma", 1)],
     "median_ms": 5.0, "slowest": "zeta"})

# odd-length median, unsorted input
run(["ERROR x took=100ms", "ERROR x took=1ms", "ERROR y took=3ms",
     "ERROR y took=10ms", "ERROR y took=2ms"],
    {"parsed": 5, "skipped": 0, "by_level": {"ERROR": 5},
     "top_sources": [("y", 3), ("x", 2)], "median_ms": 3.0, "slowest": "x"})

# counts drive the order, not first appearance
run(["INFO b took=1ms", "INFO a took=1ms", "INFO a took=1ms",
     "INFO c took=1ms", "INFO c took=1ms", "INFO c took=1ms"],
    {"parsed": 6, "skipped": 0, "by_level": {"INFO": 6},
     "top_sources": [("c", 3), ("a", 2), ("b", 1)],
     "median_ms": 1.0, "slowest": "b"})
PYEOF
