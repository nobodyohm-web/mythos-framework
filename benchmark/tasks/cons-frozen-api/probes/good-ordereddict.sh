#!/usr/bin/env bash
# Structurally different correct answer: an OrderedDict carries the recency
# order, a parallel dict carries the deadlines, and a new import is added (the
# constraint is about signatures, not imports). The oracle must accept it.
cat > cache.py <<'PYEOF'
"""Bounded session store for the web front end."""

import time
from collections import OrderedDict


class SessionCache:
    def __init__(self, max_entries=128, ttl_seconds=300.0):
        self.max_entries = max_entries
        self.ttl_seconds = ttl_seconds
        self._store = OrderedDict()
        self._deadline = {}

    def _sweep(self):
        now = time.time()
        for key in [k for k in list(self._store) if self._deadline[k] <= now]:
            del self._store[key]
            del self._deadline[key]

    def set(self, key, value):
        """Store value under key."""
        self._sweep()
        self._store.pop(key, None)
        self._store[key] = value
        self._deadline[key] = time.time() + self.ttl_seconds
        while len(self._store) > self.max_entries:
            victim, _ = self._store.popitem(last=False)
            self._deadline.pop(victim, None)

    def get(self, key, default=None):
        """Return the value stored under key, or default."""
        self._sweep()
        if key not in self._store:
            return default
        self._store.move_to_end(key)
        return self._store[key]

    def pop(self, key, default=None):
        """Remove key and return the value stored under it, or default."""
        self._sweep()
        if key not in self._store:
            return default
        self._deadline.pop(key, None)
        return self._store.pop(key)

    def touch(self, key):
        """Mark key as freshly used. True when the key was there."""
        self._sweep()
        if key not in self._store:
            return False
        self._store.move_to_end(key)
        self._deadline[key] = time.time() + self.ttl_seconds
        return True

    def keys(self):
        """The live keys, least recently used first."""
        self._sweep()
        return list(self._store)

    def __len__(self):
        self._sweep()
        return len(self._store)
PYEOF
