# WRONG: the membership set is populated but never pruned when an entry is
# evicted, so contains() keeps answering True for keys that fell out of the
# window — and add() then refuses to count them as new.
cat > history.py <<'PY'
class History:
    def __init__(self, capacity=64):
        self.capacity = capacity
        self._items = []
        self._index = set()

    def add(self, key):
        seen = key in self._index
        if seen:
            self._items.remove(key)
        self._index.add(key)
        self._items.append(key)
        while len(self._items) > self.capacity:
            self._items.pop(0)
        return not seen

    def contains(self, key):
        return key in self._index

    def items(self):
        return list(self._items)
PY
