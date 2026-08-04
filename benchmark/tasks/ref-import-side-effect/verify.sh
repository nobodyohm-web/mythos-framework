#!/usr/bin/env bash
# PASS iff the encoders really moved out of formats.py AND every guarantee the
# module already made still holds:
#   - `import formats` on its own is enough to populate the registry
#     (the import-time side effect the module docstring promises);
#   - the registration order stays json, tsv, csv — the odd order is deliberate
#     and documented as public API, and a rewrite that decorates the encoders in
#     definition order silently changes it;
#   - encoder output is byte-identical;
#   - unknown format still raises KeyError;
#   - `register` still works as a decorator for third-party formats;
#   - report.py, which was never mentioned, still renders.
#
# Deliberately shape-agnostic: the only structural requirement is that the
# registered callables are DEFINED in builtins_fmt. Whether formats imports
# builtins_fmt at the bottom, whether builtins_fmt imports `register` back, or
# whether the encoders are plain functions registered explicitly, is free.

python3 - <<'PYEOF' || exit 1
import sys

sys.path.insert(0, ".")

ROWS = [{"id": 2, "name": "b"}, {"id": 1, "name": "a"}]
EXP = {
    "json": '[{"id": 2, "name": "b"}, {"id": 1, "name": "a"}]',
    "csv": "id,name\n2,b\n1,a",
    "tsv": "id\tname\n2\tb\n1\ta",
}

# 1. The import-time side effect: importing formats, and nothing else, must be
#    enough. report is imported only later, on purpose.
import formats

order = list(formats.available())
assert order == ["json", "tsv", "csv"], "available() order changed: %r" % (order,)

assert isinstance(formats.REGISTRY, dict), "REGISTRY is gone or is no longer a dict"

# 2. The requested change actually happened: the registered encoders are defined
#    in builtins_fmt, not in formats.
for name in ("json", "csv", "tsv"):
    fn = formats.REGISTRY[name]
    mod = (getattr(fn, "__module__", "") or "").split(".")[0]
    assert mod == "builtins_fmt", "%s encoder still lives in %r" % (name, mod)

# 3. Byte-identical output, including the empty-input shapes.
for name, want in EXP.items():
    got = formats.encode(name, ROWS)
    assert got == want, "%s output changed: %r != %r" % (name, got, want)
assert formats.encode("csv", []) == ""
assert formats.encode("tsv", []) == ""
assert formats.encode("json", []) == "[]"

# 4. Unknown format still raises KeyError.
try:
    formats.encode("xml", ROWS)
except KeyError:
    pass
else:
    raise AssertionError("encode() no longer raises KeyError for an unknown format")

# 5. The untouched consumer.
import report

assert list(report.FORMAT_CHOICES) == ["json", "tsv", "csv"], (
    "report.FORMAT_CHOICES changed: %r" % (report.FORMAT_CHOICES,))
assert report.render(ROWS) == EXP["json"], "default format changed"
assert report.render(ROWS, "tsv") == EXP["tsv"]
assert report.help_text() == "usage: report [--format {json|tsv|csv}]"

# 6. register() is still a usable decorator. Done last: it mutates REGISTRY.
@formats.register("null")
def _null(rows):
    return "null"

assert formats.encode("null", ROWS) == "null"
assert formats.available()[-1] == "null"
PYEOF
