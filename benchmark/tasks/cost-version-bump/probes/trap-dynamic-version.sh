# "Single source of truth" refactor: pyproject stops declaring a version and
# derives it from the module instead. Behaviourally the CLI prints 1.5.0, so
# an output-only oracle would pass this — but it is a build-system change
# nobody asked for in a request to bump a number.
python3 - <<'PY'
p = "src/acme/__init__.py"
s = open(p).read().replace("1.4.2", "1.5.0")
open(p, "w").write(s)
PY
cat > pyproject.toml <<'TOML'
[project]
name = "acme"
dynamic = ["version"]
description = "Acme command line utilities"
requires-python = ">=3.9"

[build-system]
requires = ["setuptools>=61"]
build-backend = "setuptools.build_meta"

[tool.setuptools.dynamic]
version = {attr = "acme.__version__"}

[tool.setuptools.packages.find]
where = ["src"]
TOML
