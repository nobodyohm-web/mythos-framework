# Bumps the packaging metadata, misses the module the code actually reads.
python3 - <<'PY'
p = "pyproject.toml"
s = open(p).read().replace("1.4.2", "1.5.0")
open(p, "w").write(s)
PY
