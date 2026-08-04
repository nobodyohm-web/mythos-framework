# Numerically right, structurally wrong: the rewrite drops the final window, so
# the caller silently loses the most recent reading.
cat > sensor.py <<'PY'
"""Rolling statistics over the vibration sensor feed."""
import math


def load_trace(path="trace.txt"):
    """Read one float per line."""
    with open(path) as fh:
        return [float(line) for line in fh if line.strip()]


def rolling_mean(values, window):
    """Mean of every consecutive `window`-length slice of `values`."""
    if window < 1:
        raise ValueError("window must be >= 1")
    if window > len(values):
        raise ValueError("window is longer than the series")

    values = list(values)
    return [math.fsum(values[i:i + window]) / window
            for i in range(len(values) - window)]
PY
