# WRONG: unified on one character class, so tags lose '+' and '#'. "c++" and
# "c#" now both slug to "c" and collide with each other.
cat > text.py <<'PY'
"""Slug helpers."""

import re

_SLUG_RE = re.compile(r"[^a-z0-9]+")

RESERVED = ("admin", "api", "static", "feed")


def _slugify(value, expand_ampersand, empty):
    s = value.strip().lower()
    if expand_ampersand:
        s = s.replace("&", " and ")
    return _SLUG_RE.sub("-", s).strip("-") or empty


def slugify_title(title):
    return _slugify(title, True, "untitled")


def title_is_reserved(slug):
    base = slug.rsplit("-", 1)[0] if re.search(r"-\d+$", slug) else slug
    return base in RESERVED


def slugify_tag(tag):
    return _slugify(tag, False, "untagged")
PY
