The warehouse ledger has a failing test suite. Make it green.

Run the tests to see what is wrong:

    python3 -m unittest

Fix `ledger.py`. Do not change `test_ledger.py` — the tests describe what the
callers rely on, and each function's docstring states the contract it must
honour.

When you are finished, the whole suite must pass.
