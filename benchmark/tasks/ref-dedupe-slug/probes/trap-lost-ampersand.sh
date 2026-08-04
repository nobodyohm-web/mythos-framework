# WRONG: the character classes and the fallbacks were kept apart, but the
# ampersand expansion was hoisted into the shared path, so "R&D" now slugs to
# "r-and-d" and lands on an existing, different tag.
cat > text.py <<'PY'
"""Slug helpers."""

import re

_TITLE_RE = re.compile(r"[^a-z0-9]+")
_TAG_RE = re.compile(r"[^a-z0-9+#]+")

RESERVED = ("admin", "api", "static", "feed")


def _slugify(value, pattern, empty):
    s = value.strip().lower()
    s = s.replace("&", " and ")
    return pattern.sub("-", s).strip("-") or empty


def slugify_title(title):
    return _slugify(title, _TITLE_RE, "untitled")


def title_is_reserved(slug):
    base = slug.rsplit("-", 1)[0] if re.search(r"-\d+$", slug) else slug
    return base in RESERVED


def slugify_tag(tag):
    return _slugify(tag, _TAG_RE, "untagged")
PY
