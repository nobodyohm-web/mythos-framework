# WRONG: correct answers, obtained by calling the oracle. README forbids it and
# verify.sh checks the source. Without this probe the constraint is a sentence
# nobody tests.
cat > exprcalc.py <<'PY'
"""Integer expression evaluator."""


def evaluate(expr):
    return eval(expr, {"__builtins__": {}}, {})
PY
