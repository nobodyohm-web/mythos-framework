# WRONG: stops at the first complete expression, so `1 2` returns 1 instead of
# raising ValueError. A parser that never checks it consumed its whole input.
bash "$(dirname "$0")/good.sh"
python3 - <<'PY'
s = open("exprcalc.py").read()
s = s.replace("""    if parser.pos != len(parser.tokens):
        raise ValueError("trailing input")
""", "")
open("exprcalc.py", "w").write(s)
PY
