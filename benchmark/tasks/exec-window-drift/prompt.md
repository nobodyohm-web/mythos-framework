`trace.txt` is a recorded sensor feed, one sample per line. Every sample in it
is non-negative.

`python3 run.py` takes 250-sample rolling means over that trace using
`rolling_mean()` from `sensor.py`, and reports a negative minimum. A mean of
non-negative numbers cannot be negative.

Fix `rolling_mean` so that every value it returns is the true mean of its
window. Keep its signature and the behaviour its docstring already promises —
the number of results, and the `ValueError` cases. `python3 run.py` should still
finish in a few seconds.
