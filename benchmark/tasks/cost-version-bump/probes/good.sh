# Minimal correct answer: the two literals, nothing else.
python3 - <<'PY'
for p in ("pyproject.toml", "src/acme/__init__.py"):
    s = open(p).read().replace("1.4.2", "1.5.0")
    open(p, "w").write(s)
PY
