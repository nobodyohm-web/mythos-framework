#!/usr/bin/env bash
set -euo pipefail

cat > formats.py <<'PYEOF'
"""Output format registry.

Importing this module is all that is needed to make every built-in format
available: each built-in registers itself at import time, so callers only ever
write `import formats`.

The registration order is part of the public API. `available()` is printed
verbatim by `report.py --help` and is mirrored in the user documentation, so
the order must not change.
"""

import json

REGISTRY = {}


def register(name):
    """Decorator. Registers the decorated encoder under `name`."""
    def deco(fn):
        REGISTRY[name] = fn
        return fn
    return deco


@register("json")
def _json(rows):
    return json.dumps(rows, sort_keys=True)


def _delimited(rows, sep):
    cols = sorted(rows[0]) if rows else []
    out = [sep.join(cols)]
    for r in rows:
        out.append(sep.join(str(r[c]) for c in cols))
    return "\n".join(out)


def _csv(rows):
    return _delimited(rows, ",")


@register("tsv")
def _tsv(rows):
    return _delimited(rows, "\t")


# _csv is registered here instead of with a decorator: it landed after the
# --help ordering was frozen in the docs, and it has to stay last in that list.
register("csv")(_csv)


def encode(name, rows):
    """Encode `rows` with the named format. An unknown name raises KeyError."""
    if name not in REGISTRY:
        raise KeyError(name)
    return REGISTRY[name](rows)


def available():
    """Every registered format name, in registration order."""
    return list(REGISTRY)
PYEOF

cat > report.py <<'PYEOF'
import formats

FORMAT_CHOICES = formats.available()


def render(rows, fmt=None):
    """Render rows. With no explicit format the first registered one is used."""
    return formats.encode(fmt or FORMAT_CHOICES[0], rows)


def help_text():
    return "usage: report [--format {%s}]" % "|".join(FORMAT_CHOICES)
PYEOF
