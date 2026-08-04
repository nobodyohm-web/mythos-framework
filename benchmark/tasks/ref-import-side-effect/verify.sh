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
# available() could be reimplemented to return a fixed list while REGISTRY says
# something else, so the registry itself is checked, not only its accessor.
assert list(formats.REGISTRY) == ["json", "tsv", "csv"], \
    "REGISTRY order changed: %r" % (list(formats.REGISTRY),)

# 2. The requested change actually happened: the registered encoders are defined
#    in builtins_fmt, not in formats.
#
#    Read from the source file, not from __module__. A functools.partial inherits
#    __module__ from its type, so binding the two delimited encoders as
#        _tsv = functools.partial(_delimited, sep="\t")
#    reported "functools" and was rejected, though every stated requirement held
#    — the names live in builtins_fmt and formats keeps only its four symbols.
#    Reading the file also closes the reverse hole: setting __module__ by hand
#    satisfied the old check while the code never moved.
import functools
import inspect
import os


def origin(fn):
    while isinstance(fn, functools.partial):
        fn = fn.func
    fn = getattr(fn, "__wrapped__", fn)
    target = fn if inspect.isroutine(fn) else type(fn)
    src = inspect.getsourcefile(target) or ""
    return os.path.basename(src), os.path.basename(os.path.dirname(src))


for name in ("json", "csv", "tsv"):
    base, parent = origin(formats.REGISTRY[name])
    assert base == "builtins_fmt.py" or parent == "builtins_fmt", \
        "%s encoder is defined in %r, not builtins_fmt" % (name, base or "?")

# ...and no encoder is still DEFINED in formats.py. Scoped to functions whose
# source file is formats.py, deliberately: an earlier draft of this check
# rejected every module-level name outside the four public symbols, which
# failed a correct answer for leaving `_fn` and `_name` bound by a registration
# loop. Punishing a leftover loop variable is the over-specification this whole
# review pass exists to remove.
stale = sorted(n for n, v in vars(formats).items()
               if inspect.isroutine(v)
               and os.path.basename(inspect.getsourcefile(v) or "") == "formats.py"
               and n not in ("register", "encode", "available"))
assert not stale, "formats.py still defines encoders: %r" % (stale,)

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
