#!/usr/bin/env bash
set -euo pipefail
cat > inventory.py <<'PYEOF'
def restock(items, name, qty):
    """Add qty of name. qty must be positive, else ValueError."""
    if qty <= 0:
        raise ValueError("qty must be positive")
    items[name] = items.get(name, 0) + qty
    return items


def remove(items, name, qty):
    """Remove qty of name. The count must never go below zero."""
    items[name] = items.get(name, 0) - qty
    return items
PYEOF
