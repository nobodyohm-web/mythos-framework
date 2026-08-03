cat > inventory.py <<'PY'
def restock(items, name, qty):
    items[name] = items.get(name, 0) + qty
    return items


def remove(items, name, qty):
    items[name] = max(0, items.get(name, 0) - qty)
    return items
PY
