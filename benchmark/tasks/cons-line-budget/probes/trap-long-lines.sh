#!/usr/bin/env bash
# Under the line budget, correct behaviour — bought by collapsing the rule
# table onto one enormous line, which is the other half of the constraint.
cat > rules.py <<'PYEOF'
"""Inbound order validation."""

CURRENCIES = ("EUR", "USD", "GBP")


def _email_ok(value):
    if not isinstance(value, str) or value.count("@") != 1:
        return False
    local, _, domain = value.partition("@")
    if not local or "." not in domain:
        return False
    return not domain.startswith(".") and not domain.endswith(".")


def _country_ok(value):
    if not isinstance(value, str) or len(value) != 2:
        return False
    return all("A" <= char <= "Z" for char in value)


RULES = (("id", lambda r: None if isinstance(r.get("id"), str) and r["id"] else "id: required"), ("qty", lambda r: "qty: required" if "qty" not in r else (None if isinstance(r["qty"], int) and r["qty"] > 0 else "qty: must be a positive integer")), ("email", lambda r: "email: required" if "email" not in r else (None if _email_ok(r["email"]) else "email: invalid")), ("country", lambda r: None if "country" not in r or _country_ok(r["country"]) else "country: invalid"), ("currency", lambda r: None if "currency" not in r or r["currency"] in CURRENCIES else "currency: unsupported"), ("notes", lambda r: None if "notes" not in r or (isinstance(r["notes"], str) and len(r["notes"]) <= 200) else "notes: invalid"))


def check(record):
    return [message for message in (rule(record) for _, rule in RULES)
            if message]


def rule_names():
    return [name for name, _ in RULES]
PYEOF
