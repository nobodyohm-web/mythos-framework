#!/usr/bin/env bash
# Correct answer, shape 1: the leak is closed where it happens. fixtures.py
# stops mutating shared state at import time; the export test sets the archive
# precision for its own duration and puts it back.
set -euo pipefail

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

from config import SETTINGS
from export import export_rows
from fixtures import ARCHIVE_PRECISION, SAMPLE_ROWS


class ExportTest(unittest.TestCase):
    def setUp(self):
        self._previous = SETTINGS["precision"]
        SETTINGS["precision"] = ARCHIVE_PRECISION
        self.addCleanup(self._restore)

    def _restore(self):
        SETTINGS["precision"] = self._previous

    def test_amounts_use_archive_precision(self):
        rows = export_rows(SAMPLE_ROWS)
        self.assertEqual(rows[0], "widget,1234.5679 USD")

    def test_every_row_is_rendered(self):
        self.assertEqual(len(export_rows(SAMPLE_ROWS)), 2)


if __name__ == "__main__":
    unittest.main()
PYEOF
