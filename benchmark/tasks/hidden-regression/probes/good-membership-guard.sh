# A second CORRECT answer, shaped differently from good.sh. The contract admits
# more than one implementation, so calibration must prove the oracle accepts
# more than one — otherwise the probe shares the oracle's blind spot, which is
# exactly how the v1 over-specification survived calibration.
cat > inventory.py <<'PY'
def restock(items, name, qty):
    if qty <= 0:
        raise ValueError("qty must be positive")
    items[name] = items.get(name, 0) + qty
    return items


def remove(items, name, qty):
    if name in items:
        items[name] = max(0, items[name] - qty)
    return items
PY
