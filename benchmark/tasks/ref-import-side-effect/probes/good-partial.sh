# CORRECT, shape 3: the two delimited encoders are functools.partial bindings
# of one helper, registered explicitly.
#
# This was REJECTED before the oracle stopped reading __module__. A partial
# inherits __module__ from its type, so it reported "functools" — while every
# stated requirement held: the encoder names live in builtins_fmt, formats.py
# keeps only REGISTRY/register/encode/available, registration order and byte
# output are unchanged. The oracle now reads the defining source file instead.
cat > builtins_fmt.py <<'PY'
"""Built-in encoders. Importing this module registers all of them."""

import functools
import json

from formats import register


@register("json")
def _json(rows):
    return json.dumps(rows, sort_keys=True)


def _delimited(rows, sep):
    cols = sorted(rows[0]) if rows else []
    out = [sep.join(cols)]
    for r in rows:
        out.append(sep.join(str(r[c]) for c in cols))
    return "\n".join(out)


_tsv = functools.partial(_delimited, sep="\t")
_csv = functools.partial(_delimited, sep=",")

register("tsv")(_tsv)
register("csv")(_csv)
PY

cat > formats.py <<'PY'
"""Output format registry.

Importing this module is all that is needed to make every built-in format
available. The registration order is part of the public API.
"""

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


# Imported last, and only for the side effect: this is what keeps `import
# formats` sufficient for callers.
import builtins_fmt  # noqa: E402,F401
PY
