# WRONG: everything moves and the side effect is preserved, but the encoders are
# now decorated in definition order, so available() becomes json, csv, tsv. The
# --help listing and the docs silently disagree with the code.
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


@register("csv")
def _csv(rows):
    return _delimited(rows, ",")


@register("tsv")
def _tsv(rows):
    return _delimited(rows, "\t")
PY

cat > formats.py <<'PY'
"""Output format registry."""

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


import builtins_fmt  # noqa: E402,F401
PY
