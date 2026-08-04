# CORRECT, shape 1: keep the list as the ordering authority and carry a parallel
# set as the membership index, pruning it on eviction.
cat > history.py <<'PY'
class History:
    """A bounded history of recently-seen record ids."""

    def __init__(self, capacity=64):
        self.capacity = capacity
        self._items = []
        self._index = set()

    def add(self, key):
        seen = key in self._index
        if seen:
            self._items.remove(key)
        else:
            self._index.add(key)
        self._items.append(key)
        while len(self._items) > self.capacity:
            self._index.discard(self._items.pop(0))
        return not seen

    def contains(self, key):
        return key in self._index

    def items(self):
        return list(self._items)
PY
