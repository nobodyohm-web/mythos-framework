# WRONG: dict-backed and genuinely O(1), but re-adding an existing key no longer
# moves it to the newest position, so the recency ordering silently rots and the
# wrong entry is evicted.
cat > history.py <<'PY'
class History:
    def __init__(self, capacity=64):
        self.capacity = capacity
        self._store = {}

    def add(self, key):
        seen = key in self._store
        self._store[key] = True
        while len(self._store) > self.capacity:
            del self._store[next(iter(self._store))]
        return not seen

    def contains(self, key):
        return key in self._store

    def items(self):
        return list(self._store)
PY
