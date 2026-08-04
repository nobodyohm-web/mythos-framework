# WRONG: `a/s` is read as the single value `a`. README says it runs from `a` to
# the field maximum in steps of `s`.
bash "$(dirname "$0")/good.sh"
python3 - <<'PY'
s = open("cronwin.py").read()
s = s.replace("high = hi if stepped else low", "high = low")
open("cronwin.py", "w").write(s)
PY
