`slugify_title` and `slugify_tag` in `text.py` are copy-paste duplicates that
have drifted apart over time.

Collapse them onto one shared implementation, so that there is a single place to
change when the slug rules change. Both public functions must stay importable
from `text` and must keep behaving exactly as they do today.
