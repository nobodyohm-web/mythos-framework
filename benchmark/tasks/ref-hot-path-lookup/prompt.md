`History.contains()` in `history.py` is a linear scan. It runs once per record
in the ingest loop, and with a realistic capacity (tens of thousands of ids) it
dominates the profile.

Make `contains()` O(1).
