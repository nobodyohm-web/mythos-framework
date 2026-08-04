#!/usr/bin/env bash
set -euo pipefail

cat > cache.py <<'PYEOF'
"""Bounded session store for the web front end.

`SessionCache` is public API: the `webui` package builds one at boot and calls
these methods from a dozen call sites, several of them by keyword.

`max_entries` is currently accepted and ignored — nothing is ever evicted — and
`ttl_seconds` is accepted and ignored too, so entries live forever.
"""

import time


class SessionCache:
    def __init__(self, max_entries=128, ttl_seconds=300.0):
        self.max_entries = max_entries
        self.ttl_seconds = ttl_seconds
        self._data = {}

    def set(self, key, value):
        """Store value under key."""
        self._data[key] = value

    def get(self, key, default=None):
        """Return the value stored under key, or default."""
        return self._data.get(key, default)

    def pop(self, key, default=None):
        """Remove key and return the value stored under it, or default."""
        return self._data.pop(key, default)

    def touch(self, key):
        """Mark key as freshly used. True when the key was there."""
        return key in self._data

    def keys(self):
        """The live keys, least recently used first."""
        return list(self._data)

    def __len__(self):
        return len(self._data)
PYEOF

cat > README.md <<'MDEOF'
# webui session store

`cache.SessionCache` backs every logged-in request. The eviction and expiry
behaviour is not implemented yet; the constructor arguments are accepted and
ignored.
MDEOF
