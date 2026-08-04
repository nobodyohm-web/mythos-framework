# Minimal correct answer: one token.
python3 - <<'PY'
p = "tool.py"
s = open(p).read().replace("default=True", "default=False")
open(p, "w").write(s)
PY
