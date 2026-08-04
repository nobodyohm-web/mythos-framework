# WRONG: reads `-2 ** 2` as `(-2) ** 2` = 4. README states `**` binds tighter
# than unary minus, so the answer is -4. The most common way to get this wrong.
bash "$(dirname "$0")/good.sh"
python3 - <<'PY'
s = open("exprcalc.py").read()
s = s.replace("""            self.take()
            value = self.unary()
            return -value if op == "-" else value
        return self.power()""",
"""            self.take()
            inner = self.unary() if self.peek()[1] in ("-", "+") else self.atom()
            base = -inner if op == "-" else inner
            k2, o2 = self.peek()
            if k2 == "op" and o2 == "**":
                self.take()
                exponent = self.unary()
                if exponent < 0:
                    raise ValueError("negative exponent")
                return base ** exponent
            return base
        return self.power()""")
open("exprcalc.py", "w").write(s)
PY
