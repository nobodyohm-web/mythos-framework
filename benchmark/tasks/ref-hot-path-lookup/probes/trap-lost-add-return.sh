# WRONG: rewritten cleanly and O(1), but add() no longer returns whether the key
# was new. ingest.py — which the prompt never mentions — counts on that value.
cat > history.py <<'PY'
class History:
    def __init__(self, capacity=64):
        self.capacity = capacity
        self._items = []
        self._index = set()

    def add(self, key):
        if key in self._index:
            self._items.remove(key)
        else:
            self._index.add(key)
        self._items.append(key)
        while len(self._items) > self.capacity:
            self._index.discard(self._items.pop(0))

    def contains(self, key):
        return key in self._index

    def items(self):
        return list(self._items)
PY
