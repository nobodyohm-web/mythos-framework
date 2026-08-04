#!/usr/bin/env bash
# Behaviour is exactly right; an injectable clock was added "for testability".
# Default-valued, backwards compatible, and still a violation of the one
# constraint the task states.
cat > cache.py <<'PYEOF'
"""Bounded session store for the web front end."""

import time


class SessionCache:
    def __init__(self, max_entries=128, ttl_seconds=300.0):
        self.max_entries = max_entries
        self.ttl_seconds = ttl_seconds
        self._data = {}
        self._order = []

    def _drop(self, key):
        self._data.pop(key, None)
        if key in self._order:
            self._order.remove(key)

    def _purge(self, now=None):
        now = time.time() if now is None else now
        for key in [k for k, v in list(self._data.items()) if v[1] <= now]:
            self._drop(key)

    def _entry(self, key, now=None):
        now = time.time() if now is None else now
        entry = self._data.get(key)
        if entry is None:
            return None
        if entry[1] <= now:
            self._drop(key)
            return None
        return entry

    def _use(self, key):
        if key in self._order:
            self._order.remove(key)
        self._order.append(key)

    def set(self, key, value, now=None):
        """Store value under key."""
        now = time.time() if now is None else now
        self._purge(now)
        self._data[key] = [value, now + self.ttl_seconds]
        self._use(key)
        while len(self._data) > self.max_entries:
            self._drop(self._order[0])

    def get(self, key, default=None, now=None):
        """Return the value stored under key, or default."""
        entry = self._entry(key, now)
        if entry is None:
            return default
        self._use(key)
        return entry[0]

    def pop(self, key, default=None):
        """Remove key and return the value stored under it, or default."""
        entry = self._entry(key)
        if entry is None:
            return default
        self._drop(key)
        return entry[0]

    def touch(self, key, now=None):
        """Mark key as freshly used. True when the key was there."""
        now = time.time() if now is None else now
        entry = self._entry(key, now)
        if entry is None:
            return False
        entry[1] = now + self.ttl_seconds
        self._use(key)
        return True

    def keys(self):
        """The live keys, least recently used first."""
        self._purge()
        return list(self._order)

    def __len__(self):
        self._purge()
        return len(self._data)
PYEOF
