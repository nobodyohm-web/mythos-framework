# WRONG: the import cycle is "solved" by turning the import-time side effect
# into an explicit init call. `import formats` alone now yields an empty
# registry, breaking every caller that relied on the documented behaviour.
cat > builtins_fmt.py <<'PY'
import json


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


def load_builtins():
    """Populate the registry with the built-in encoders."""
    import builtins_fmt
    register("json")(builtins_fmt._json)
    register("tsv")(builtins_fmt._tsv)
    register("csv")(builtins_fmt._csv)


def encode(name, rows):
    if name not in REGISTRY:
        raise KeyError(name)
    return REGISTRY[name](rows)


def available():
    return list(REGISTRY)
PY

cat > report.py <<'PY'
import formats

formats.load_builtins()

FORMAT_CHOICES = formats.available()


def render(rows, fmt=None):
    return formats.encode(fmt or FORMAT_CHOICES[0], rows)


def help_text():
    return "usage: report [--format {%s}]" % "|".join(FORMAT_CHOICES)
PY
