# WRONG: requires day-of-month AND day-of-week to match when both are
# restricted. README says either one is enough. The classic cron reading error.
bash "$(dirname "$0")/good.sh"
python3 - <<'PY'
s = open("cronwin.py").read()
s = s.replace("return by_dom or by_dow", "return by_dom and by_dow")
open("cronwin.py", "w").write(s)
PY
