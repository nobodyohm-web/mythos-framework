# WRONG: a firing landing exactly on `start` is returned. README says strictly
# after.
bash "$(dirname "$0")/good.sh"
python3 - <<'PY'
s = open("cronwin.py").read()
s = s.replace("if when <= begin or when > end:", "if when < begin or when > end:")
open("cronwin.py", "w").write(s)
PY
