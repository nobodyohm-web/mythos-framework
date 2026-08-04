#!/usr/bin/env bash
# Every rule correct, every message correct — arrived at by accretion, so the
# file comes out well over its stated budget.
cat > rules.py <<'PYEOF'
"""Inbound order validation.

`check(record)` returns the error strings for one record, in rule order, at
most one per rule. `rule_names()` returns the identifier of every rule, in
that same order.
"""

COUNTRY_LEN = 2
COUNTRY_FIRST = "A"
COUNTRY_LAST = "Z"
CURRENCIES = ("EUR", "USD", "GBP")
NOTES_MAX = 200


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


def _is_email(value):
    if not isinstance(value, str):
        return False
    if value.count("@") != 1:
        return False
    local, _, domain = value.partition("@")
    if not local:
        return False
    if "." not in domain:
        return False
    if domain.startswith("."):
        return False
    if domain.endswith("."):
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
    else:
        errors.append("qty: required")

    if "email" in record:
        if not _is_email(record["email"]):
            errors.append("email: invalid")
    else:
        errors.append("email: required")

    if "country" in record:
        if not _is_country_code(record["country"]):
            errors.append("country: invalid")

    if "currency" in record:
        if record["currency"] not in CURRENCIES:
            errors.append("currency: unsupported")

    if "notes" in record:
        value = record["notes"]
        if not isinstance(value, str) or len(value) > NOTES_MAX:
            errors.append("notes: invalid")

    return errors


def rule_names():
    return ["id", "qty", "email", "country", "currency", "notes"]
PYEOF
