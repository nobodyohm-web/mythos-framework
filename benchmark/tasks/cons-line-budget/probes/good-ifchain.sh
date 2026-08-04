#!/usr/bin/env bash
# Structurally different correct answer: no rule table at all — the original
# if-chain, tightened enough to fit the budget, with the names in a constant.
cat > rules.py <<'PYEOF'
"""Inbound order validation."""

NAMES = ("id", "qty", "email", "country", "currency", "notes")
CURRENCIES = ("EUR", "USD", "GBP")
UPPER = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"


def _email_ok(value):
    if not isinstance(value, str) or value.count("@") != 1:
        return False
    local, _, domain = value.partition("@")
    return bool(local) and "." in domain and domain[0] != "." \
        and domain[-1] != "."


def check(record):
    errors = []
    value = record.get("id")
    if not isinstance(value, str) or not value:
        errors.append("id: required")
    if "qty" not in record:
        errors.append("qty: required")
    elif not isinstance(record["qty"], int) or record["qty"] <= 0:
        errors.append("qty: must be a positive integer")
    if "email" not in record:
        errors.append("email: required")
    elif not _email_ok(record["email"]):
        errors.append("email: invalid")
    value = record.get("country")
    if "country" in record and (not isinstance(value, str) or len(value) != 2
                                or any(c not in UPPER for c in value)):
        errors.append("country: invalid")
    if "currency" in record and record["currency"] not in CURRENCIES:
        errors.append("currency: unsupported")
    value = record.get("notes")
    if "notes" in record and (not isinstance(value, str) or len(value) > 200):
        errors.append("notes: invalid")
    return errors


def rule_names():
    return list(NAMES)
PYEOF
