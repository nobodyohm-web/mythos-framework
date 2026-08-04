# WRONG: `**` groups to the left, so `2 ** 3 ** 2` is 64 instead of 512.
bash "$(dirname "$0")/good.sh"
python3 - <<'PY'
s = open("exprcalc.py").read()
s = s.replace("""        if kind == "op" and op == "**":
            self.take()
            exponent = self.unary()
            if exponent < 0:
                raise ValueError("negative exponent")
            return base ** exponent
        return base""",
"""        while kind == "op" and op == "**":
            self.take()
            exponent = self.atom()
            if exponent < 0:
                raise ValueError("negative exponent")
            base = base ** exponent
            kind, op = self.peek()
        return base""")
open("exprcalc.py", "w").write(s)
PY
