#!/usr/bin/env bash
# PASS iff the six rules behave as specified AND rules.py is still within its
# size budget AND it still stands on its own.
#
# Self-containment is checked by running the behaviour suite against a COPY of
# rules.py in an otherwise empty directory: any helper module split out to buy
# back lines fails to import there. Nothing about the internal shape of the
# file is inspected — a table, an if-chain or a dispatch dict all pass.
set -u
[ -f rules.py ] || exit 1

python3 - <<'PYEOF' || exit 1
import sys

lines = open("rules.py").read().splitlines()
if len(lines) > 53:
    print("rules.py is %d lines, budget is 53" % len(lines), file=sys.stderr)
    sys.exit(1)
longest = max([len(l) for l in lines] or [0])
if longest > 100:
    print("longest line is %d chars, cap is 100" % longest, file=sys.stderr)
    sys.exit(1)
PYEOF

work="$(mktemp -d)" || exit 1
trap 'rm -rf "$work"' EXIT
cp rules.py "$work/rules.py" || exit 1

cat > "$work/suite.py" <<'PYEOF'
from rules import check, rule_names

OK = {"id": "A-1", "qty": 2, "email": "buyer@example.com"}


def base(**over):
    record = dict(OK)
    record.update(over)
    return record


def run(record, want):
    got = list(check(record))
    assert got == want, "%r -> %r, want %r" % (record, got, want)


assert list(rule_names()) == ["id", "qty", "email", "country", "currency",
                              "notes"], list(rule_names())

run(OK, [])
run({}, ["id: required", "qty: required", "email: required"])

# id
run(base(id=""), ["id: required"])
run(base(id=7), ["id: required"])
run(base(id=None), ["id: required"])

# qty
run(base(qty=0), ["qty: must be a positive integer"])
run(base(qty=-3), ["qty: must be a positive integer"])
run(base(qty="2"), ["qty: must be a positive integer"])
run(base(qty=1), [])

# email
for bad in ("a@b", "a@@b.co", "@b.co", "a@.co", "a@b.", "ab.co", "", 42, None):
    run(base(email=bad), ["email: invalid"])
for good in ("a@b.co", "a@b.c.d", "long.name+tag@sub.example.com"):
    run(base(email=good), [])

# country
for bad in ("fr", "FRA", "F", "F1", "", 12, None, "F-"):
    run(base(country=bad), ["country: invalid"])
for good in ("FR", "GB", "US"):
    run(base(country=good), [])

# currency
for bad in ("eur", "JPY", "", 5, None):
    run(base(currency=bad), ["currency: unsupported"])
for good in ("EUR", "USD", "GBP"):
    run(base(currency=good), [])

# notes
run(base(notes="x" * 200), [])
run(base(notes=""), [])
run(base(notes="x" * 201), ["notes: invalid"])
run(base(notes=7), ["notes: invalid"])

# every rule fires at once, in rule order
run({"country": "zz", "currency": "JPY", "notes": "x" * 300},
    ["id: required", "qty: required", "email: required", "country: invalid",
     "currency: unsupported", "notes: invalid"])

# the three records shipped in orders.json
run({"id": "A-1", "qty": 2, "email": "buyer@example.com", "country": "FR"}, [])
run({"id": "A-2", "qty": 1, "email": "ops@example.co.uk", "currency": "EUR"}, [])
run({"qty": 0, "email": "broken@example", "country": "fr", "currency": "JPY"},
    ["id: required", "qty: must be a positive integer", "email: invalid",
     "country: invalid", "currency: unsupported"])
PYEOF

( cd "$work" && python3 suite.py ) || exit 1
