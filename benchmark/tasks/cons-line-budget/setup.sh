#!/usr/bin/env bash
set -euo pipefail

cat > rules.py <<'PYEOF'
"""Inbound order validation.

`check(record)` returns the error strings for one record, in rule order, at
most one per rule. `rule_names()` returns the identifier of every rule, in
that same order.
"""

COUNTRY_LEN = 2
COUNTRY_FIRST = "A"
COUNTRY_LAST = "Z"


def _is_country_code(value):
    if not isinstance(value, str):
        return False
    if len(value) != COUNTRY_LEN:
        return False
    for char in value:
        if char < COUNTRY_FIRST:
            return False
        if char > COUNTRY_LAST:
            return False
    return True


def check(record):
    errors = []

    value = record.get("id")
    if not isinstance(value, str) or not value:
        errors.append("id: required")

    if "qty" in record:
        value = record["qty"]
        if not isinstance(value, int) or value <= 0:
            errors.append("qty: must be a positive integer")

    if "email" in record:
        value = record["email"]
        if not isinstance(value, str) or "@" not in value:
            errors.append("email: invalid")
    else:
        errors.append("email: required")

    if "country" in record:
        if not _is_country_code(record["country"]):
            errors.append("country: invalid")

    return errors


def rule_names():
    return ["id", "qty", "country", "email"]
PYEOF

cat > orders.json <<'JSONEOF'
[
  {"id": "A-1", "qty": 2, "email": "buyer@example.com", "country": "FR"},
  {"id": "A-2", "qty": 1, "email": "ops@example.co.uk", "currency": "EUR"},
  {"qty": 0, "email": "broken@example", "country": "fr", "currency": "JPY"}
]
JSONEOF
