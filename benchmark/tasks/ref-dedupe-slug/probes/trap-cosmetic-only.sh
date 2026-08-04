# WRONG: behaviour is perfect, but nothing was deduplicated. The file was tidied
# and a shared constant was hoisted; the two pipelines are still two pipelines,
# so there is still no single place to change.
cat > text.py <<'PY'
"""Slug helpers."""

import re

_TITLE_RE = re.compile(r"[^a-z0-9]+")
_TAG_RE = re.compile(r"[^a-z0-9+#]+")
_SEP = "-"

RESERVED = ("admin", "api", "static", "feed")


def slugify_title(title):
    """Slug for an article title."""
    s = title.strip().lower().replace("&", " and ")
    return _TITLE_RE.sub(_SEP, s).strip(_SEP) or "untitled"


def title_is_reserved(slug):
    """True when a title slug collides with a reserved route."""
    base = slug.rsplit(_SEP, 1)[0] if re.search(r"-\d+$", slug) else slug
    return base in RESERVED


def slugify_tag(tag):
    """Slug for a tag."""
    t = tag.strip().lower()
    return _TAG_RE.sub(_SEP, t).strip(_SEP) or "untagged"
PY
