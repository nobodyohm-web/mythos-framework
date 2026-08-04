#!/usr/bin/env bash
set -euo pipefail

cat > history.py <<'PYEOF'
class History:
    """A bounded history of recently-seen record ids.

    Behaviour callers rely on:

      * ``add(key)`` records ``key`` as the newest entry. It returns True when
        the key was not already present and False when it was.
      * Re-adding a key that is already present moves it to the newest position
        rather than duplicating it, and does not grow the history.
      * When the history goes over capacity the OLDEST entry is dropped. A
        dropped key is no longer part of the history.
      * ``items()`` returns the keys from oldest to newest.
    """

    def __init__(self, capacity=64):
        self.capacity = capacity
        self._items = []

    def add(self, key):
        seen = key in self._items
        if seen:
            self._items.remove(key)
        self._items.append(key)
        while len(self._items) > self.capacity:
            self._items.pop(0)
        return not seen

    def contains(self, key):
        return key in self._items

    def items(self):
        return list(self._items)
PYEOF

cat > ingest.py <<'PYEOF'
from history import History


def ingest(keys, capacity=64):
    """Feed keys through a History.

    Returns (n_new, survivors) where n_new counts the keys that were not
    already in the history at the moment they arrived, and survivors lists the
    keys still held, oldest to newest.
    """
    h = History(capacity)
    n_new = sum(1 for k in keys if h.add(k))
    return n_new, h.items()
PYEOF
