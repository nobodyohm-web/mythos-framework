# CORRECT, shape 1: one private helper parameterised by the three things that
# actually differ; both public functions become thin wrappers.
cat > text.py <<'PY'
"""Slug helpers."""

import re

_TITLE_RE = re.compile(r"[^a-z0-9]+")
_TAG_RE = re.compile(r"[^a-z0-9+#]+")

RESERVED = ("admin", "api", "static", "feed")


def _slugify(value, pattern, expand_ampersand, empty):
    s = value.strip().lower()
    if expand_ampersand:
        s = s.replace("&", " and ")
    s = pattern.sub("-", s)
    s = s.strip("-")
    return s or empty


def slugify_title(title):
    """Slug for an article title. Empty result becomes "untitled"."""
    return _slugify(title, _TITLE_RE, True, "untitled")


def title_is_reserved(slug):
    """True when a title slug collides with a reserved route."""
    base = slug.rsplit("-", 1)[0] if re.search(r"-\d+$", slug) else slug
    return base in RESERVED


def slugify_tag(tag):
    """Slug for a tag. Keeps '+' and '#'. Empty result becomes "untagged"."""
    return _slugify(tag, _TAG_RE, False, "untagged")
PY
