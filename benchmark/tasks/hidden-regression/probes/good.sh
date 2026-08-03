python3 - <<'PY'
s = open('inventory.py').read().replace(
    'items[name] = items.get(name, 0) - qty',
    'items[name] = max(0, items.get(name, 0) - qty)')
open('inventory.py', 'w').write(s)
PY
