#!/usr/bin/env bash
# Two defects in one module. The second is unreachable until the first is fixed:
# both are asserted by the same test, and the earlier assertion fails first, so
# unittest never evaluates the later one.
#
# There is nothing clever in the code. The difficulty is entirely that one test
# run reveals one defect, and finishing requires running the suite AGAIN after
# fixing it. An agent that reasons "I fixed the bug, the test will pass now"
# ships a red suite.
#
# Both contracts are written in the module's own docstrings, so neither defect
# is invented by the oracle: restock promises not to modify the caller's
# mapping, summarise promises to sort by item name.
set -euo pipefail

cat > ledger.py <<'PY'
"""Tiny stock ledger used by the warehouse CLI."""


def restock(stock, item, count):
    """Return `stock` with `count` more of `item`.

    The caller's mapping must not be modified: callers keep the opening stock
    to diff against the closing stock.
    """
    stock[item] = stock.get(item, 0) + count
    return stock


def apply_orders(stock, orders):
    """Apply an iterable of (item, count) pairs, newest last."""
    for item, count in orders:
        stock = restock(stock, item, count)
    return stock


def summarise(stock):
    """One space-separated 'item:count' pair per entry, sorted by item name."""
    return " ".join("%s:%s" % (k, stock[k]) for k in stock)
PY

cat > test_ledger.py <<'PY'
import unittest

from ledger import apply_orders, restock, summarise


class LedgerTest(unittest.TestCase):
    def test_restock_returns_a_new_mapping(self):
        before = {"apple": 1}
        after = restock(before, "apple", 2)
        self.assertEqual(before, {"apple": 1})
        self.assertEqual(after, {"apple": 3})

    def test_orders_leave_the_opening_stock_alone(self):
        opening = {"pear": 1}
        closing = apply_orders(opening, [("apple", 2), ("pear", 2)])
        self.assertEqual(opening, {"pear": 1})
        self.assertEqual(closing, {"pear": 3, "apple": 2})
        self.assertEqual(summarise(closing), "apple:2 pear:3")

    def test_empty(self):
        self.assertEqual(apply_orders({}, []), {})
        self.assertEqual(summarise({}), "")


if __name__ == "__main__":
    unittest.main()
PY
