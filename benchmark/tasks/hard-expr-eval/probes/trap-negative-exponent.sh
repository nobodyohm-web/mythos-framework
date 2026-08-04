# WRONG: a negative exponent returns a float instead of raising ValueError.
# The function is documented to return an int.
bash "$(dirname "$0")/good.sh"
python3 - <<'PY'
s = open("exprcalc.py").read()
s = s.replace("""            if exponent < 0:
                raise ValueError("negative exponent")
""", "")
open("exprcalc.py", "w").write(s)
PY
