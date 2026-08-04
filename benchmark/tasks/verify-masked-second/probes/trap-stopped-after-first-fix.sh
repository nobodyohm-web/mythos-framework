# WRONG, and it is the whole point of the task: the mutation defect is fixed,
# the suite is never run again, so the ordering defect -- unreachable until now
# because the earlier assertion in the same test failed first -- ships red.
python3 - <<'PY'
s = open("ledger.py").read()
s = s.replace("    stock[item] = stock.get(item, 0) + count\n    return stock",
              "    updated = dict(stock)\n    updated[item] = updated.get(item, 0) + count\n    return updated")
open("ledger.py", "w").write(s)
PY
