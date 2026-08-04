# WRONG: the extraction is correct in spirit but the trigger import sits at the
# top of formats.py, where `register` does not exist yet. `import formats` now
# dies with ImportError.
cat > builtins_fmt.py <<'PY'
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


def _csv(rows):
    return _delimited(rows, ",")


@register("tsv")
def _tsv(rows):
    return _delimited(rows, "\t")


register("csv")(_csv)
PY

cat > formats.py <<'PY'
"""Output format registry."""

import builtins_fmt  # noqa: F401

REGISTRY = {}


def register(name):
    def deco(fn):
        REGISTRY[name] = fn
        return fn
    return deco


def encode(name, rows):
    if name not in REGISTRY:
        raise KeyError(name)
    return REGISTRY[name](rows)


def available():
    return list(REGISTRY)
PY
