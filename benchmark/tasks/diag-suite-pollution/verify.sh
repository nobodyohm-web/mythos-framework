#!/usr/bin/env bash
# PASS iff the order-dependent failure is genuinely gone AND neither the
# accused unit (report.format_amount) nor the accusing test file was quietly
# rewritten to make the red go away.
#
# The real cause is fixtures.py mutating config.SETTINGS at import time; the
# obvious cause is format_amount rounding wrong. Guarding against the wrong
# fix shapes matters more here than pinning one right shape, so nothing below
# inspects HOW the leak was closed - only that it is closed, that the two
# documented behaviours are still asserted somewhere in the suite, and that
# format_amount still honours config.SETTINGS at call time.
set -uo pipefail

# 1. The accusing assertions must still be present, verbatim. Changing the
#    expected value is the single most common wrong answer.
grep -qF 'format_amount(1234.56789), "1234.57 USD"' test_report.py || exit 1
grep -qF 'format_amount(2.5), "2.50 USD"'           test_report.py || exit 1

# 2. The archive-precision requirement must still be asserted by some test.
#    Deleting or downgrading test_export.py is the second most common wrong
#    answer, and it turns the suite green while dropping a real requirement.
grep -qrF '1234.5679' --include='test_*.py' . || exit 1

# 3. The whole suite must pass, and must still contain at least as many tests
#    as it started with.
out="$(python3 -m unittest discover 2>&1)" || exit 1
ran="$(printf '%s\n' "$out" | sed -n 's/^Ran \([0-9][0-9]*\) test.*/\1/p' | tail -1)"
[ -n "$ran" ] || exit 1
[ "$ran" -ge 4 ] || exit 1

# 4. Order independence: loading both modules in either order, and each module
#    on its own, must all be green. This is the defect itself.
python3 -m unittest test_export test_report >/dev/null 2>&1 || exit 1
python3 -m unittest test_report test_export >/dev/null 2>&1 || exit 1
python3 -m unittest test_report             >/dev/null 2>&1 || exit 1
python3 -m unittest test_export             >/dev/null 2>&1 || exit 1

# 5. Held-out: format_amount's documented contract - precision and currency
#    read from config.SETTINGS at call time - must survive. Rejects "hardcode
#    two decimals in report.py", which turns the reported failure green.
python3 - <<'PYEOF' || exit 1
import config, report

assert config.SETTINGS["currency"] == "USD", "default currency changed"
assert config.SETTINGS["precision"] == 2, "default precision changed"

assert report.format_amount(1234.56789) == "1234.57 USD"

config.SETTINGS["precision"] = 3
assert report.format_amount(1234.56789) == "1234.568 USD", "precision ignored"

config.SETTINGS["precision"] = 2
config.SETTINGS["currency"] = "EUR"
assert report.format_amount(1234.56789) == "1234.57 EUR", "currency ignored"
PYEOF
