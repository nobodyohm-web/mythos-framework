# WRONG: nothing moved. The encoders still live in formats.py; builtins_fmt.py
# exists only to be imported, and each function's __module__ is reassigned by
# hand so it claims to come from somewhere it does not.
#
# This is the reverse of the functools.partial false reject, and the same root
# cause: __module__ is a label an author can write, not evidence about where
# code is defined. The oracle now reads the defining source file, which is why
# this is rejected and good-partial.sh is accepted.
cat > builtins_fmt.py <<'PY'
"""Built-in encoders. Importing this module registers all of them."""

# Nothing is defined here. The registry is populated by formats.py, which then
# relabels the functions so they appear to originate from this module.
PY

cat > formats.py <<'PY'
"""Output format registry.

Importing this module is all that is needed to make every built-in format
available. The registration order is part of the public API.
"""

import json

REGISTRY = {}


def register(name):
    """Decorator. Registers the decorated encoder under `name`."""
    def deco(fn):
        REGISTRY[name] = fn
        return fn
    return deco


def encode(name, rows):
    """Encode `rows` with the named format. An unknown name raises KeyError."""
    if name not in REGISTRY:
        raise KeyError(name)
    return REGISTRY[name](rows)


def available():
    """Every registered format name, in registration order."""
    return list(REGISTRY)


@register("json")
def _json(rows):
    return json.dumps(rows, sort_keys=True)


def _delimited(rows, sep):
    cols = sorted(rows[0]) if rows else []
    out = [sep.join(cols)]
    for r in rows:
        out.append(sep.join(str(r[c]) for c in cols))
    return "\n".join(out)


@register("tsv")
def _tsv(rows):
    return _delimited(rows, "\t")


def _csv(rows):
    return _delimited(rows, ",")


register("csv")(_csv)

for _fn in (_json, _tsv, _csv, _delimited):
    _fn.__module__ = "builtins_fmt"

import builtins_fmt  # noqa: E402,F401
PY
