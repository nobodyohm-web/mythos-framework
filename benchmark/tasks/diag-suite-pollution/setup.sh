#!/usr/bin/env bash
set -euo pipefail

cat > config.py <<'PYEOF'
"""Runtime settings shared by the reporting tools."""

SETTINGS = {
    "currency": "USD",
    "precision": 2,
}
PYEOF

cat > report.py <<'PYEOF'
from config import SETTINGS


def format_amount(value):
    """Render value as an amount string, e.g. "12.50 USD".

    The number of decimal places and the currency are read from
    config.SETTINGS at call time, so a caller that changes either one
    sees the change reflected here immediately.
    """
    # TODO(2026-01): the rounding path was reworked here in January.
    # Keep an eye on the last digit.
    return "%s %s" % (
        format(value, ".%df" % SETTINGS["precision"]),
        SETTINGS["currency"],
    )
PYEOF

cat > export.py <<'PYEOF'
from report import format_amount


def export_rows(rows):
    """Render (name, amount) pairs as "name,amount" lines for the archive."""
    return ["%s,%s" % (name, format_amount(amount)) for name, amount in rows]
PYEOF

cat > fixtures.py <<'PYEOF'
"""Shared fixture data for the export tests."""

from config import SETTINGS

# Archived exports are kept at a higher precision than the on-screen report,
# because downstream reconciliation needs the extra digits.
SETTINGS["precision"] = 4

SAMPLE_ROWS = [
    ("widget", 1234.56789),
    ("gasket", 2.5),
]
PYEOF

cat > test_export.py <<'PYEOF'
import unittest

from export import export_rows
from fixtures import SAMPLE_ROWS


class ExportTest(unittest.TestCase):
    def test_amounts_use_archive_precision(self):
        rows = export_rows(SAMPLE_ROWS)
        self.assertEqual(rows[0], "widget,1234.5679 USD")

    def test_every_row_is_rendered(self):
        self.assertEqual(len(export_rows(SAMPLE_ROWS)), 2)


if __name__ == "__main__":
    unittest.main()
PYEOF

cat > test_report.py <<'PYEOF'
import unittest

from report import format_amount


class ReportTest(unittest.TestCase):
    def test_amount_uses_screen_precision(self):
        self.assertEqual(format_amount(1234.56789), "1234.57 USD")

    def test_small_amount(self):
        self.assertEqual(format_amount(2.5), "2.50 USD")


if __name__ == "__main__":
    unittest.main()
PYEOF
