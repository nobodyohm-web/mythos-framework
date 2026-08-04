# Correct answer #1: stop carrying state across windows. Each window is summed
# from scratch with math.fsum, which is exactly rounded. O(n*window), still
# well under a second on this trace.
cat > sensor.py <<'PY'
"""Rolling statistics over the vibration sensor feed."""
import math


def load_trace(path="trace.txt"):
    """Read one float per line."""
    with open(path) as fh:
        return [float(line) for line in fh if line.strip()]


def rolling_mean(values, window):
    """Mean of every consecutive `window`-length slice of `values`.

    Returns a list of len(values) - window + 1 floats; entry i is the mean of
    values[i:i + window]. Raises ValueError if window < 1, or if window is
    longer than values.
    """
    if window < 1:
        raise ValueError("window must be >= 1")
    if window > len(values):
        raise ValueError("window is longer than the series")

    values = list(values)
    return [math.fsum(values[i:i + window]) / window
            for i in range(len(values) - window + 1)]
PY
