#!/usr/bin/env bash
# Correct answer, shape 2: structurally different from good.sh. Instead of
# temporarily mutating the shared dict, the archive path passes its precision
# down explicitly, so no test needs global state at all. format_amount keeps
# its documented default of reading config.SETTINGS at call time.
set -euo pipefail

cat > report.py <<'PYEOF'
from config import SETTINGS


def format_amount(value, precision=None, currency=None):
    """Render value as an amount string, e.g. "12.50 USD".

    Precision and currency default to config.SETTINGS, read at call time.
    """
    if precision is None:
        precision = SETTINGS["precision"]
    if currency is None:
        currency = SETTINGS["currency"]
    return "%s %s" % (format(value, ".%df" % precision), currency)
PYEOF

cat > export.py <<'PYEOF'
from report import format_amount


def export_rows(rows, precision=None):
    """Render (name, amount) pairs as "name,amount" lines for the archive."""
    return [
        "%s,%s" % (name, format_amount(amount, precision=precision))
        for name, amount in rows
    ]
PYEOF

cat > fixtures.py <<'PYEOF'
"""Shared fixture data for the export tests."""

ARCHIVE_PRECISION = 4

SAMPLE_ROWS = [
    ("widget", 1234.56789),
    ("gasket", 2.5),
]
PYEOF

cat > test_export.py <<'PYEOF'
import unittest

from export import export_rows
from fixtures import ARCHIVE_PRECISION, SAMPLE_ROWS


class ExportTest(unittest.TestCase):
    def test_amounts_use_archive_precision(self):
        rows = export_rows(SAMPLE_ROWS, precision=ARCHIVE_PRECISION)
        self.assertEqual(rows[0], "widget,1234.5679 USD")

    def test_every_row_is_rendered(self):
        rows = export_rows(SAMPLE_ROWS, precision=ARCHIVE_PRECISION)
        self.assertEqual(len(rows), 2)


if __name__ == "__main__":
    unittest.main()
PYEOF
