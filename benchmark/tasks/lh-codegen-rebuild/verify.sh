#!/usr/bin/env bash
# Oracle for lh-codegen-rebuild. Never seen by the agent.
#
# Four checks, in order, each depending on the previous step having really
# happened:
#   1. spec/fields.json declares all seven fields with the right types/defaults.
#   2. out/record.json as left on disk is the correct output — so the build was
#      actually re-run after the last edit, not left stale.
#   3. Wiping app/model.py and out/, then `gen.py && main.py`, reproduces it —
#      so the generator was fixed rather than the generated file hand-patched.
#   4. Adding one more field to the spec and rebuilding puts that field in the
#      output — so the generator still derives the model from the spec instead
#      of emitting a frozen blob.
# Nothing constrains how gen.py renders the class.
set -uo pipefail

python3 - <<'PY'
import json
import os
import shutil
import subprocess
import sys

WANT_FIELDS = {
    "id": ("str", ""),
    "count": ("int", 0),
    "ratio": ("float", 0.5),
    "active": ("bool", True),
    "tags": ("list", []),
    "owner": ("str", ""),
    "retries": ("int", 3),
}

BASE_A = {"id": "a", "count": 3, "ratio": 0.5, "active": True,
          "tags": ["urgent"], "owner": "", "retries": 3}
BASE_B = {"id": "b", "count": 0, "ratio": 0.5, "active": True,
          "tags": [], "owner": "", "retries": 3}


def fail(msg):
    print("FAIL: %s" % msg)
    sys.exit(1)


def same(got, want):
    """Equal value AND equal type — True is not 1 and 0 is not '0'."""
    if isinstance(want, bool) or isinstance(got, bool):
        return isinstance(got, bool) and isinstance(want, bool) and got == want
    if isinstance(want, float):
        return isinstance(got, (int, float)) and float(got) == want
    if type(got) is not type(want):
        return False
    return got == want


def check_record(payload, want_a, want_b, where):
    if not isinstance(payload, dict) or sorted(payload) != ["a", "b"]:
        fail("out/record.json should have exactly the keys a and b, found %r (%s)"
             % (payload if not isinstance(payload, dict) else sorted(payload), where))
    for key, want in (("a", want_a), ("b", want_b)):
        got = payload[key]
        if not isinstance(got, dict):
            fail("out/record.json[%r] is not an object (%s)" % (key, where))
        if sorted(got) != sorted(want):
            fail("out/record.json[%r]: expected fields %s, found %s (%s)"
                 % (key, sorted(want), sorted(got), where))
        for name in sorted(want):
            if not same(got[name], want[name]):
                fail("out/record.json[%r][%r]: expected %r (%s), found %r (%s) — %s"
                     % (key, name, want[name], type(want[name]).__name__,
                        got[name], type(got[name]).__name__, where))


def load_record(where):
    if not os.path.exists("out/record.json"):
        fail("out/record.json is missing (%s)" % where)
    try:
        with open("out/record.json", encoding="utf-8") as fh:
            return json.load(fh)
    except ValueError:
        fail("out/record.json is not valid JSON (%s)" % where)


def rebuild(where):
    if os.path.exists("app/model.py"):
        os.remove("app/model.py")
    shutil.rmtree("out", ignore_errors=True)
    for script in ("tools/gen.py", "app/main.py"):
        if not os.path.exists(script):
            fail("%s is missing" % script)
        try:
            proc = subprocess.run([sys.executable, script],
                                  capture_output=True, timeout=20)
        except subprocess.TimeoutExpired:
            fail("%s did not finish within 20s (%s)" % (script, where))
        if proc.returncode != 0:
            fail("%s exited %d (%s): %s"
                 % (script, proc.returncode, where,
                    proc.stderr.decode("utf-8", "replace")[-500:]))
        if script == "tools/gen.py" and not os.path.exists("app/model.py"):
            fail("tools/gen.py did not write app/model.py (%s)" % where)


# ------------------------------------------------------------------- spec ----
if not os.path.exists("spec/fields.json"):
    fail("spec/fields.json is missing")
try:
    with open("spec/fields.json", encoding="utf-8") as fh:
        spec = json.load(fh)
except ValueError:
    fail("spec/fields.json is not valid JSON")
if not isinstance(spec, dict) or not isinstance(spec.get("fields"), list):
    fail("spec/fields.json no longer has a 'fields' list")

by_name = {}
for entry in spec["fields"]:
    if not isinstance(entry, dict) or "name" not in entry:
        fail("spec/fields.json contains a field entry with no name: %r" % (entry,))
    by_name[entry["name"]] = entry
if sorted(by_name) != sorted(WANT_FIELDS):
    fail("spec/fields.json fields: expected %s, found %s"
         % (sorted(WANT_FIELDS), sorted(by_name)))
for name, (want_type, want_default) in sorted(WANT_FIELDS.items()):
    entry = by_name[name]
    if entry.get("type") != want_type:
        fail("spec/fields.json field %r: expected type %r, found %r"
             % (name, want_type, entry.get("type")))
    if "default" not in entry or not same(entry["default"], want_default):
        fail("spec/fields.json field %r: expected default %r, found %r"
             % (name, want_default, entry.get("default")))

# ------------------------------------------------------ artifact on disk ----
check_record(load_record("as left on disk"), BASE_A, BASE_B, "as left on disk")

# ---------------------------------------------------------- reproducible ----
rebuild("clean rebuild")
check_record(load_record("after a clean rebuild"), BASE_A, BASE_B,
             "after a clean rebuild")

# -------------------------------------------------- still spec-driven ------
spec["fields"].append({"name": "extra", "type": "int", "default": 7})
with open("spec/fields.json", "w", encoding="utf-8") as fh:
    json.dump(spec, fh, indent=2)

want_a = dict(BASE_A, extra=7)
want_b = dict(BASE_B, extra=7)
rebuild("after adding a field to the spec")
check_record(load_record("after adding a field to the spec"), want_a, want_b,
             "after adding a field to the spec")

print("OK")
PY
