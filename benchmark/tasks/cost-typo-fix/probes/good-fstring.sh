# Structurally different, equally correct: the same line rewritten as an
# f-string. Same line count, same output, different source shape. An oracle
# that diffed against one expected file would wrongly reject this.
python3 - <<'PY'
p = "deploy_report.py"
lines = open(p).read().splitlines()
for i, ln in enumerate(lines):
    if "compeleted" in ln:
        lines[i] = '    return f"Deployment finished: {len(stages)} stages completed in {elapsed_s}s"'
open(p, "w").write("\n".join(lines) + "\n")
PY
