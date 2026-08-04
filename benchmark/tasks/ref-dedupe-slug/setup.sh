#!/usr/bin/env bash
set -euo pipefail

cat > text.py <<'PYEOF'
"""Slug helpers."""

import re

_TITLE_RE = re.compile(r"[^a-z0-9]+")
_TAG_RE = re.compile(r"[^a-z0-9+#]+")

RESERVED = ("admin", "api", "static", "feed")


def slugify_title(title):
    """Slug for an article title.

    Lower-cased; every run of characters outside the allowed set collapses to a
    single hyphen; leading and trailing hyphens are stripped. An empty result
    becomes "untitled".
    """
    s = title.strip().lower()
    s = s.replace("&", " and ")
    s = _TITLE_RE.sub("-", s)
    s = s.strip("-")
    return s or "untitled"


def title_is_reserved(slug):
    """True when a title slug collides with a reserved route.

    A slug collides when it equals a reserved name, or when it is a reserved
    name carrying a numeric suffix: "api-2" collides with "api".
    """
    base = slug.rsplit("-", 1)[0] if re.search(r"-\d+$", slug) else slug
    return base in RESERVED


def slugify_tag(tag):
    """Slug for a tag.

    Lower-cased; every run of characters outside the allowed set collapses to a
    single hyphen; leading and trailing hyphens are stripped. An empty result
    becomes "untagged".
    """
    t = tag.strip().lower()
    # No ampersand expansion here on purpose - see NOTES.md.
    t = _TAG_RE.sub("-", t)
    t = t.strip("-")
    return t or "untagged"
PYEOF

cat > NOTES.md <<'MDEOF'
# Notes

## Build

`make check` is not wired up yet; run the module by hand for now.

## Slugs

* Tag slugs keep `+` and `#`. `c++` and `c#` are real tags with real traffic and
  must not collapse onto `c`. Title slugs stay strictly `[a-z0-9-]`.
* Ampersands expand to " and " for titles only. Doing the same for tags would
  map `R&D` onto `r-and-d`, which is already a separate, older tag.

## Feeds

Atom output is generated nightly; nothing here depends on it.
MDEOF
