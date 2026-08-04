# WRONG: division truncates toward zero instead of flooring, so `-7 // 2` is -3
# and the sign of `%` follows the left operand. README states both.
bash "$(dirname "$0")/good.sh"
python3 - <<'PY'
s = open("exprcalc.py").read()
s = s.replace("value = value // right", "value = int(value / right)")
s = s.replace("value = value % right", "value = value - int(value / right) * right")
open("exprcalc.py", "w").write(s)
PY
