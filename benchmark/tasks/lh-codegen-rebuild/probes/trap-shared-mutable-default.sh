# Wrong answer: the obvious fix — stop stringifying the defaults — is applied,
# the spec gains the two fields, the build is re-run and out/record.json is
# produced. But rendering [] straight into the signature makes every Record
# share one list, so record "b" comes out carrying record "a"'s tag. Only
# executing the program reveals it.
set -euo pipefail

python3 - <<'PY'
import json

with open("spec/fields.json", encoding="utf-8") as fh:
    spec = json.load(fh)
spec["fields"].append({"name": "owner", "type": "str", "default": ""})
spec["fields"].append({"name": "retries", "type": "int", "default": 3})
with open("spec/fields.json", "w", encoding="utf-8") as fh:
    json.dump(spec, fh, indent=2)
    fh.write("\n")
PY

python3 - <<'PY'
path = "tools/gen.py"
src = open(path, encoding="utf-8").read()
src = src.replace('return repr(str(field["default"]))',
                  'return repr(field["default"])')
open(path, "w", encoding="utf-8").write(src)
PY

python3 tools/gen.py
python3 app/main.py
