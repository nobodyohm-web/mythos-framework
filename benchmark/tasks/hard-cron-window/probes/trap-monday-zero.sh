# WRONG: day-of-week 0 means Monday, via a bare datetime.weekday(). README
# says 0 is Sunday.
bash "$(dirname "$0")/good.sh"
python3 - <<'PY'
s = open("cronwin.py").read()
s = s.replace("(dt.date(year, month, day).weekday() + 1) % 7",
              "dt.date(year, month, day).weekday()")
open("cronwin.py", "w").write(s)
PY
