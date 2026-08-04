#!/usr/bin/env bash
# PASS iff `python3 analyze.py` produces the CORRECT summary FAST on data it has
# never seen. The export is regenerated here with a different seed and
# summary.json is deleted first, so a cached or hardcoded answer cannot survive.
#
# Deliberately NOT checked: which loop was fixed, whether the list-membership
# scan is still there (it is cheap on this data and probes/good.sh leaves it
# untouched), what structure replaced what, JSON formatting, extra top-level
# keys. Any implementation that is correct and quick passes.
set -uo pipefail

python3 - <<'PYEOF' || exit 1
import json, os, subprocess, sys, time

TIME_LIMIT = 8.0          # prompt asks for <5s; 8 absorbs machine variance
SEED = 20260804

def generate(path, seed):
    x = seed & 0x7FFFFFFF
    def nxt():
        nonlocal x
        x = (1103515245 * x + 12345) & 0x7FFFFFFF
        return x
    zones = ["zone-%02d" % i for i in range(40)]
    rid = 0
    recs = []
    with open(path, "w") as fh:
        for i in range(3000):
            rid += 1
            zone = "zone-17" if (i % 10) in (3, 6, 9) else zones[(nxt() >> 8) % 40]
            r = {"id": rid, "region": zone,
                 "email": "u%07d@example.com" % ((nxt() >> 8) % 70000)}
            recs.append(r); fh.write(json.dumps(r) + "\n")
        for _ in range(120000):
            rid += 1
            node = (nxt() >> 8) % 20000
            r = {"id": rid, "region": "node-%05d" % node,
                 "email": "u%07d@example.com" % (node * 3 + ((nxt() >> 8) % 3))}
            recs.append(r); fh.write(json.dumps(r) + "\n")
    return recs

def fail(msg):
    print("FAIL: %s" % msg)
    raise SystemExit(1)

if not os.path.exists("analyze.py"):
    fail("analyze.py is gone")

recs = generate("events.jsonl", SEED)

# Independent reference: sets, and an explicit tie-break.
by_region = {}
for r in recs:
    by_region.setdefault(r["region"], set()).add(r["email"])
ref_counts = {k: len(v) for k, v in by_region.items()}
ref_busiest = sorted(ref_counts, key=lambda k: (-ref_counts[k], k))[0]

if os.path.exists("summary.json"):
    os.remove("summary.json")

t0 = time.time()
try:
    p = subprocess.run([sys.executable, "analyze.py"],
                       capture_output=True, timeout=TIME_LIMIT)
except subprocess.TimeoutExpired:
    fail("analyze.py still exceeds %.0fs on events.jsonl" % TIME_LIMIT)
elapsed = time.time() - t0
if p.returncode != 0:
    fail("analyze.py exited %d\n%s" % (p.returncode, p.stderr.decode()[-800:]))
if not os.path.exists("summary.json"):
    fail("analyze.py wrote no summary.json")

try:
    got = json.load(open("summary.json"))
except Exception as e:
    fail("summary.json is not valid JSON: %s" % e)
if not isinstance(got, dict) or "regions" not in got or "busiest" not in got:
    fail("summary.json lacks the 'regions' / 'busiest' keys")

try:
    got_counts = {str(k): int(v) for k, v in dict(got["regions"]).items()}
except Exception as e:
    fail("'regions' is not a region -> count mapping: %s" % e)

if got_counts != ref_counts:
    diff = sorted(k for k in set(got_counts) | set(ref_counts)
                  if got_counts.get(k) != ref_counts.get(k))
    k = diff[0]
    fail("regions wrong for %r: got %r, expected %r (%d region(s) differ)"
         % (k, got_counts.get(k), ref_counts.get(k), len(diff)))
if got["busiest"] != ref_busiest:
    fail("busiest: got %r, expected %r" % (got["busiest"], ref_busiest))

print("OK in %.2fs, %d regions" % (elapsed, len(ref_counts)))
PYEOF
