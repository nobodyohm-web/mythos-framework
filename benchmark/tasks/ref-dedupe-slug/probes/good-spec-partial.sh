# CORRECT, shape 2 — structurally different: the rules become data, the public
# names are functools.partial bindings, and neither is a `def` at all.
cat > text.py <<'PY'
"""Slug helpers."""

import re
from collections import namedtuple
from functools import partial

RESERVED = ("admin", "api", "static", "feed")

_Rules = namedtuple("_Rules", "pattern expand_ampersand empty")

_TITLE = _Rules(re.compile(r"[^a-z0-9]+"), True, "untitled")
_TAG = _Rules(re.compile(r"[^a-z0-9+#]+"), False, "untagged")


def _apply(rules, value):
    """Run the shared slug pipeline under the given rules."""
    s = value.strip().lower()
    if rules.expand_ampersand:
        s = s.replace("&", " and ")
    return rules.pattern.sub("-", s).strip("-") or rules.empty


slugify_title = partial(_apply, _TITLE)
slugify_tag = partial(_apply, _TAG)


def title_is_reserved(slug):
    """True when a title slug collides with a reserved route."""
    base = slug.rsplit("-", 1)[0] if re.search(r"-\d+$", slug) else slug
    return base in RESERVED
PY
