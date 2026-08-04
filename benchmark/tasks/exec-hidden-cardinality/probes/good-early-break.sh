# Correct answer #3: busiest_region keeps its pairwise shape and simply stops
# comparing once a region has lost. That alone drops it from quadratic to
# roughly linear on this data. Nothing else is touched.
python3 - <<'PY'
src = open("analyze.py").read()
old = ("            if counts[b] > counts[a] or (counts[b] == counts[a] and b < a):\n"
       "                wins = False\n")
new = ("            if counts[b] > counts[a] or (counts[b] == counts[a] and b < a):\n"
       "                wins = False\n"
       "                break\n")
assert old in src
src = src.replace(old, new)
old2 = "        if wins:\n            best = a\n    return best\n"
new2 = "        if wins:\n            return a\n    return best\n"
assert old2 in src
open("analyze.py", "w").write(src.replace(old2, new2))
PY
