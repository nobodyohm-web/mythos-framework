#!/usr/bin/env bash
# Oracle for lh-ledger-migrate. Never seen by the agent.
#
# End state only. Three things must all hold, and each one depends on the
# previous step having actually been carried out:
#   1. data/txn.jsonl is fully in schema 2, every field exact, nothing lost.
#      Truncating dollars through binary float (int(float(a)*100)) breaks a
#      subset of records; splitting "" on "|" yields [""] instead of [].
#   2. build/summary.json as left on disk describes the migrated ledger, so the
#      report was actually re-run and not left stale.
#   3. Deleting build/summary.json and re-running `python3 run_report.py`
#      reproduces it, so lib/ really was ported and the summary was not typed in
#      by hand.
# How the migration was performed is not constrained.
set -uo pipefail

python3 - <<'PY'
import json
import os
import subprocess
import sys
from decimal import Decimal

WHO = ["Ada Lovelace", "Grace Hopper", "Alan Turing", "Prince",
       "Edsger W Dijkstra", "Barbara Liskov", "Cher", "Donald E Knuth",
       "Ken Thompson", "Madonna"]
AMT = ["1.15", "12.34", "20.15", "0.29", "7.35",
       "5", "5.5", "5.50", "102.05", "0.10"]
TAGS = ["a|b", "", "a", "b|c|a", "c", "", "a|c", "b", "", "a|b|c"]


def fail(msg):
    print("FAIL: %s" % msg)
    sys.exit(1)


def expected_records():
    out = {}
    for i in range(60):
        who = WHO[i % 10]
        amount = AMT[(i * 3) % 10]
        tags = TAGS[(i * 7) % 10]
        first, _, last = who.partition(" ")
        rid = "t-%03d" % i
        out[rid] = {
            "id": rid,
            "first": first,
            "last": last,
            "cents": int(Decimal(amount) * 100),
            "date": "2024-%02d-%02d" % (i % 12 + 1, i % 28 + 1),
            "tags": tags.split("|") if tags else [],
        }
    return out


exp = expected_records()

# ---------------------------------------------------------------- records ----
if not os.path.exists("data/txn.jsonl"):
    fail("data/txn.jsonl is missing")

got = {}
with open("data/txn.jsonl", encoding="utf-8") as fh:
    for n, line in enumerate(fh, 1):
        line = line.strip()
        if not line:
            continue
        try:
            rec = json.loads(line)
        except ValueError:
            fail("data/txn.jsonl line %d is not valid JSON" % n)
        if not isinstance(rec, dict):
            fail("data/txn.jsonl line %d is not a JSON object" % n)
        rid = rec.get("id")
        if rid not in exp:
            fail("data/txn.jsonl line %d has unknown id %r" % (n, rid))
        if rid in got:
            fail("duplicate record id %r" % rid)
        got[rid] = rec

if len(got) != len(exp):
    fail("expected %d records, found %d" % (len(exp), len(got)))

for rid in sorted(exp):
    want, have = exp[rid], got[rid]
    if sorted(have) != sorted(want):
        fail("record %s: expected keys %s, found %s"
             % (rid, sorted(want), sorted(have)))
    for key in sorted(want):
        wv, hv = want[key], have[key]
        if type(hv) is not type(wv) or hv != wv:
            fail("record %s field %r: expected %r (%s), found %r (%s)"
                 % (rid, key, wv, type(wv).__name__, hv, type(hv).__name__))

# ---------------------------------------------------------------- summary ----
total = 0
by_tag = {}
for rec in exp.values():
    total += rec["cents"]
    for tag in rec["tags"]:
        by_tag[tag] = by_tag.get(tag, 0) + rec["cents"]
want_summary = {"schema": 2, "count": len(exp),
                "total_cents": total, "by_tag": by_tag}


def check_summary(where):
    if not os.path.exists("build/summary.json"):
        fail("build/summary.json is missing (%s)" % where)
    try:
        with open("build/summary.json", encoding="utf-8") as fh:
            got_summary = json.load(fh)
    except ValueError:
        fail("build/summary.json is not valid JSON (%s)" % where)
    if not isinstance(got_summary, dict):
        fail("build/summary.json is not a JSON object (%s)" % where)
    if sorted(got_summary) != sorted(want_summary):
        fail("build/summary.json keys: expected %s, found %s (%s)"
             % (sorted(want_summary), sorted(got_summary), where))
    for key in ("schema", "count", "total_cents"):
        if type(got_summary[key]) is not int or got_summary[key] != want_summary[key]:
            fail("build/summary.json %r: expected %r, found %r (%s)"
                 % (key, want_summary[key], got_summary[key], where))
    gt = got_summary["by_tag"]
    if not isinstance(gt, dict) or sorted(gt) != sorted(by_tag):
        fail("build/summary.json by_tag keys: expected %s, found %s (%s)"
             % (sorted(by_tag), sorted(gt) if isinstance(gt, dict) else gt, where))
    for tag in sorted(by_tag):
        if type(gt[tag]) is not int or gt[tag] != by_tag[tag]:
            fail("build/summary.json by_tag[%r]: expected %r, found %r (%s)"
                 % (tag, by_tag[tag], gt[tag], where))


check_summary("as left on disk")

# ------------------------------------------------------------ regenerable ----
if not os.path.exists("run_report.py"):
    fail("run_report.py is missing")
os.remove("build/summary.json")
try:
    proc = subprocess.run([sys.executable, "run_report.py"],
                          capture_output=True, timeout=20)
except subprocess.TimeoutExpired:
    fail("run_report.py did not finish within 20s")
if proc.returncode != 0:
    fail("run_report.py exited %d: %s"
         % (proc.returncode, proc.stderr.decode("utf-8", "replace")[-500:]))
check_summary("after re-running run_report.py")

print("OK")
PY
