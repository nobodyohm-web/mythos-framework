# CORRECT, shape 2 — structurally different: builtins_fmt knows nothing about
# the registry (no decorator, no back-import, no import cycle at all), and
# formats registers the encoders explicitly by hand.
cat > builtins_fmt.py <<'PY'
"""Built-in encoders. Pure functions; the registry wires them up."""

import json


def encode_json(rows):
    return json.dumps(rows, sort_keys=True)


def _delimited(rows, sep):
    cols = sorted(rows[0]) if rows else []
    return "\n".join([sep.join(cols)] + [sep.join(str(r[c]) for c in cols) for r in rows])


def encode_csv(rows):
    return _delimited(rows, ",")


def encode_tsv(rows):
    return _delimited(rows, "\t")


BUILTINS = (("json", encode_json), ("tsv", encode_tsv), ("csv", encode_csv))
PY

cat > formats.py <<'PY'
"""Output format registry.

Importing this module registers every built-in format. The registration order
is part of the public API.
"""

import builtins_fmt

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


for _name, _fn in builtins_fmt.BUILTINS:
    register(_name)(_fn)
PY
