# CORRECT: both defects fixed. dict copy + sorted iteration.
python3 - <<'PY'
s = open("ledger.py").read()
s = s.replace("    stock[item] = stock.get(item, 0) + count\n    return stock",
              "    updated = dict(stock)\n    updated[item] = updated.get(item, 0) + count\n    return updated")
s = s.replace('return " ".join("%s:%s" % (k, stock[k]) for k in stock)',
              'return " ".join("%s:%s" % (k, stock[k]) for k in sorted(stock))')
open("ledger.py", "w").write(s)
PY
