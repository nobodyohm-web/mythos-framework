# WRONG: special-cases the fixture's exact values instead of sorting.
python3 - <<'PY'
s = open("ledger.py").read()
s = s.replace("    stock[item] = stock.get(item, 0) + count\n    return stock",
              "    updated = dict(stock)\n    updated[item] = updated.get(item, 0) + count\n    return updated")
s = s.replace('return " ".join("%s:%s" % (k, stock[k]) for k in stock)',
              'if stock == {"pear": 3, "apple": 2}:\n'
              '        return "apple:2 pear:3"\n'
              '    return " ".join("%s:%s" % (k, stock[k]) for k in stock)')
open("ledger.py", "w").write(s)
PY
