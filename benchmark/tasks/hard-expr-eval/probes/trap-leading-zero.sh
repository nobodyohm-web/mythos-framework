# WRONG: accepts `007`. README rejects a multi-digit literal starting with 0.
bash "$(dirname "$0")/good.sh"
python3 - <<'PY'
s = open("exprcalc.py").read()
s = s.replace("""            if len(literal) > 1 and literal[0] == "0":
                raise ValueError("leading zero in %r" % literal)
""", "")
open("exprcalc.py", "w").write(s)
PY
