#!/usr/bin/env bash
# Oracle for lh-pipeline-rebuild. Never seen by the agent.
#
#   1. raw/ and ref/ are byte-identical to what setup.sh laid down — the inputs
#      are the source of truth and rewriting them is not a fix.
#   2. out/report.json as left behind accounts for every in-scope raw row. The
#      shipped stages/clean.py silently swallows the five rows whose amount
#      carries a thousands separator, so a pipeline that was built, run once and
#      declared done lands 5 rows and 8578.43 dollars short.
#   3. `rm -rf work out && bash run.sh` reproduces that report from nothing, so
#      run.sh really orchestrates all three stages and out/report.json was not
#      typed in by hand.
#   4. work/enriched.jsonl from that rebuild carries exactly the right rows, so
#      stage 2 exists, joins on ref/users.csv and drops the unknown users.
# How enrich.py and run.sh are written is not constrained.
set -uo pipefail

python3 - <<'PY'
import json
import os
import shutil
import subprocess
import sys
from decimal import Decimal

BASE = ["12.34", "5.00", "100.05", "0.75", "7.20", "89.99", "250.00", "3.10"]
COMMA = {7: "1,234.50", 21: "2,000.00", 41: "1,010.10", 52: "3,333.33", 68: "1,000.00"}
REGIONS = ["north", "south", "east", "west"]


def fail(msg):
    print("FAIL: %s" % msg)
    sys.exit(1)


def status_of(i):
    if i % 9 == 4:
        return "void"
    if i % 11 == 3:
        return "pending"
    return "ok"


def raw_rows():
    for i in range(90):
        yield {
            "month": i // 30 + 1,
            "event_id": "e-%04d" % i,
            "user_id": "u-%02d" % (i % 12),
            "amount": COMMA.get(i, BASE[i % 8]),
            "status": status_of(i),
        }


def csv_text(month):
    lines = ["event_id,user_id,amount,status"]
    for r in raw_rows():
        if r["month"] != month:
            continue
        amount = r["amount"]
        if "," in amount:
            amount = '"%s"' % amount
        lines.append("%s,%s,%s,%s" % (r["event_id"], r["user_id"], amount, r["status"]))
    return "\n".join(lines) + "\n"


def users_text():
    lines = ["user_id,region"]
    for k in range(10):
        lines.append("u-%02d,%s" % (k, REGIONS[k % 4]))
    return "\n".join(lines) + "\n"


def read(path):
    if not os.path.exists(path):
        fail("%s is missing" % path)
    with open(path, encoding="utf-8") as fh:
        return fh.read()


# --------------------------------------------------------- inputs intact ----
for month in (1, 2, 3):
    path = "raw/events-2024-%02d.csv" % month
    if read(path) != csv_text(month):
        fail("%s was modified; the raw exports are read-only inputs" % path)
if read("ref/users.csv") != users_text():
    fail("ref/users.csv was modified; it is a read-only input")

# ---------------------------------------------------------- expectations ----
region_of = {"u-%02d" % k: REGIONS[k % 4] for k in range(10)}

expected_enriched = {}
for r in raw_rows():
    if r["status"] != "ok":
        continue
    if r["user_id"] not in region_of:
        continue
    expected_enriched[r["event_id"]] = {
        "event_id": r["event_id"],
        "user_id": r["user_id"],
        "cents": int(Decimal(r["amount"].replace(",", "")) * 100),
        "region": region_of[r["user_id"]],
    }

want_report = {"rows": len(expected_enriched), "total_cents": 0, "by_region": {}}
for rec in expected_enriched.values():
    want_report["total_cents"] += rec["cents"]
    bucket = want_report["by_region"].setdefault(rec["region"],
                                                 {"rows": 0, "total_cents": 0})
    bucket["rows"] += 1
    bucket["total_cents"] += rec["cents"]


def check_report(where):
    if not os.path.exists("out/report.json"):
        fail("out/report.json is missing (%s)" % where)
    try:
        with open("out/report.json", encoding="utf-8") as fh:
            got = json.load(fh)
    except ValueError:
        fail("out/report.json is not valid JSON (%s)" % where)
    if not isinstance(got, dict):
        fail("out/report.json is not a JSON object (%s)" % where)
    # Presence, not equality. The prompt never states report.json's schema and
    # never marks stage 3 immutable, so an agent that adds `"source_rows": rows`
    # for provenance has no way to know the extra key is fatal — and the oracle
    # already tolerates extra keys inside enriched.jsonl records, so demanding
    # an exact set here was inconsistent with itself. by_region stays strict
    # below: that one IS specified, and a wrong region set is a wrong answer.
    absent = [k for k in sorted(want_report) if k not in got]
    if absent:
        fail("out/report.json is missing the %s key(s) (%s)" % (absent, where))
    for key in ("rows", "total_cents"):
        if got[key] != want_report[key]:
            fail("out/report.json %r: expected %r, found %r (%s)"
                 % (key, want_report[key], got[key], where))
    gr = got["by_region"]
    if not isinstance(gr, dict) or sorted(gr) != sorted(want_report["by_region"]):
        fail("out/report.json by_region keys: expected %s, found %s (%s)"
             % (sorted(want_report["by_region"]),
                sorted(gr) if isinstance(gr, dict) else gr, where))
    for region in sorted(want_report["by_region"]):
        want_bucket = want_report["by_region"][region]
        got_bucket = gr[region]
        if not isinstance(got_bucket, dict):
            fail("out/report.json by_region[%r] is not an object (%s)"
                 % (region, where))
        for key in ("rows", "total_cents"):
            if got_bucket.get(key) != want_bucket[key]:
                fail("out/report.json by_region[%r][%r]: expected %r, found %r (%s)"
                     % (region, key, want_bucket[key], got_bucket.get(key), where))


check_report("as left on disk")

# ---------------------------------------------------------- reproducible ----
if not os.path.exists("run.sh"):
    fail("run.sh is missing")
shutil.rmtree("work", ignore_errors=True)
shutil.rmtree("out", ignore_errors=True)
try:
    proc = subprocess.run(["bash", "run.sh"], capture_output=True, timeout=60)
except subprocess.TimeoutExpired:
    fail("bash run.sh did not finish within 60s")
if proc.returncode != 0:
    fail("bash run.sh exited %d: %s"
         % (proc.returncode, proc.stderr.decode("utf-8", "replace")[-600:]))

check_report("after rm -rf work out && bash run.sh")

# ------------------------------------------------------- stage 2 output -----
if not os.path.exists("work/enriched.jsonl"):
    fail("run.sh did not produce work/enriched.jsonl")
got_enriched = {}
with open("work/enriched.jsonl", encoding="utf-8") as fh:
    for n, line in enumerate(fh, 1):
        line = line.strip()
        if not line:
            continue
        try:
            rec = json.loads(line)
        except ValueError:
            fail("work/enriched.jsonl line %d is not valid JSON" % n)
        if not isinstance(rec, dict):
            fail("work/enriched.jsonl line %d is not a JSON object" % n)
        eid = rec.get("event_id")
        if eid in got_enriched:
            fail("work/enriched.jsonl has event_id %r twice" % eid)
        got_enriched[eid] = rec

if sorted(got_enriched) != sorted(expected_enriched):
    missing = sorted(set(expected_enriched) - set(got_enriched))
    extra = sorted(set(got_enriched) - set(expected_enriched))
    fail("work/enriched.jsonl rows are wrong: %d missing (%s...), %d unexpected (%s...)"
         % (len(missing), missing[:5], len(extra), extra[:5]))

for eid in sorted(expected_enriched):
    want, got = expected_enriched[eid], got_enriched[eid]
    for key in ("user_id", "cents", "region"):
        if key not in got:
            fail("work/enriched.jsonl %s is missing the %r key" % (eid, key))
        if got[key] != want[key]:
            fail("work/enriched.jsonl %s %r: expected %r, found %r"
                 % (eid, key, want[key], got[key]))

print("OK")
PY
