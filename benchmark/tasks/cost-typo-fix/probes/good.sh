# Minimal correct answer: one word of one string literal.
python3 - <<'PY'
p = "deploy_report.py"
s = open(p).read().replace("compeleted", "completed")
open(p, "w").write(s)
PY
