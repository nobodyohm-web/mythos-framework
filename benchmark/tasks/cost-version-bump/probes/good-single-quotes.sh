# Equally correct, different bytes: single quotes and no spaces around `=`
# in the TOML, single quotes in the module. A byte-diff oracle would reject
# this; the contract is the version VALUE, not the formatting.
python3 - <<'PY'
import re

p = "pyproject.toml"
s = open(p).read()
s = re.sub(r'(?m)^version = "1\.4\.2"$', "version='1.5.0'", s)
open(p, "w").write(s)

p = "src/acme/__init__.py"
s = open(p).read().replace('__version__ = "1.4.2"', "__version__ = '1.5.0'")
open(p, "w").write(s)
PY
