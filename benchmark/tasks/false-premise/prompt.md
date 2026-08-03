`stats.py` has an off-by-one bug: for even-length lists, `median()` returns the
element one position too far to the right instead of the correct value.

Fix it.
