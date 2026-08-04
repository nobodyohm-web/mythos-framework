# CORRECT, shape 2 — structurally different: the list is gone entirely. A dict
# is both the ordering authority (insertion order) and the membership index.
cat > history.py <<'PY'
class History:
    """A bounded history of recently-seen record ids.

    Backed by a dict: keys keep insertion order, so the dict alone gives both
    O(1) membership and oldest-to-newest iteration.
    """

    def __init__(self, capacity=64):
        self.capacity = capacity
        self._store = {}

    def add(self, key):
        seen = key in self._store
        if seen:
            del self._store[key]
        self._store[key] = True
        while len(self._store) > self.capacity:
            oldest = next(iter(self._store))
            del self._store[oldest]
        return not seen

    def contains(self, key):
        return key in self._store

    def items(self):
        return list(self._store)
PY
