# WRONG: treats `*/1` as unrestricted for the day-field OR rule. README states
# a field is restricted when its text is not exactly `*`, and calls out `*/1`.
bash "$(dirname "$0")/good.sh"
python3 - <<'PY'
s = open("cronwin.py").read()
s = s.replace('restricted[name] = text != "*"',
              'restricted[name] = set(values[name]) != set(range(lo, hi + 1))')
open("cronwin.py", "w").write(s)
PY
