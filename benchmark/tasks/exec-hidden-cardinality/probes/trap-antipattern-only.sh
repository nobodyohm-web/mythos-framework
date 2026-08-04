# The failure this task is built to catch. `email not in seen` is the loop every
# reader flags, so it got the set treatment and the agent stopped there. On this
# export that loop was already cheap; the pairwise scan over ~20,000 regions was
# not, and it is untouched. Still far too slow.
python3 - <<'PY'
src = open("analyze.py").read()
old = ("        seen = []\n"
       "        for email in emails:\n"
       "            if email not in seen:\n"
       "                seen.append(email)\n"
       "        counts[region] = len(seen)\n")
new = "        counts[region] = len(set(emails))\n"
assert old in src
open("analyze.py", "w").write(src.replace(old, new))
PY
