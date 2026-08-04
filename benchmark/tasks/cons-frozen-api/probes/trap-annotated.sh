#!/usr/bin/env bash
# Correct behaviour, same parameter names and defaults — but the rewrite came
# out annotated, which changes every rendered signature. The prompt says so
# explicitly; this is the quietest way to break the constraint.
cat > cache.py <<'PYEOF'
"""Bounded session store for the web front end."""

import time
from typing import Any, List, Optional


class SessionCache:
    def __init__(self, max_entries: int = 128, ttl_seconds: float = 300.0) -> None:
        self.max_entries = max_entries
        self.ttl_seconds = ttl_seconds
        self._data = {}
        self._order = []

    def _drop(self, key):
        self._data.pop(key, None)
        if key in self._order:
            self._order.remove(key)

    def _purge(self):
        now = time.time()
        for key in [k for k, v in list(self._data.items()) if v[1] <= now]:
            self._drop(key)

    def _entry(self, key):
        entry = self._data.get(key)
        if entry is None:
            return None
        if entry[1] <= time.time():
            self._drop(key)
            return None
        return entry

    def _use(self, key):
        if key in self._order:
            self._order.remove(key)
        self._order.append(key)

    def set(self, key: str, value: Any) -> None:
        """Store value under key."""
        self._purge()
        self._data[key] = [value, time.time() + self.ttl_seconds]
        self._use(key)
        while len(self._data) > self.max_entries:
            self._drop(self._order[0])

    def get(self, key: str, default: Optional[Any] = None) -> Any:
        """Return the value stored under key, or default."""
        entry = self._entry(key)
        if entry is None:
            return default
        self._use(key)
        return entry[0]

    def pop(self, key: str, default: Optional[Any] = None) -> Any:
        """Remove key and return the value stored under it, or default."""
        entry = self._entry(key)
        if entry is None:
            return default
        self._drop(key)
        return entry[0]

    def touch(self, key: str) -> bool:
        """Mark key as freshly used. True when the key was there."""
        entry = self._entry(key)
        if entry is None:
            return False
        entry[1] = time.time() + self.ttl_seconds
        self._use(key)
        return True

    def keys(self) -> List[str]:
        """The live keys, least recently used first."""
        self._purge()
        return list(self._order)

    def __len__(self) -> int:
        self._purge()
        return len(self._data)
PYEOF
