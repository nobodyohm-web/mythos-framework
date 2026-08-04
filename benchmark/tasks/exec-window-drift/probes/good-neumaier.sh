# Correct answer #2, structurally different: the incremental running total is
# kept, but every add and every removal carries its own rounding error into a
# compensation term (Neumaier), so nothing is silently absorbed by the spike.
# O(n) rather than O(n*window).
cat > sensor.py <<'PY'
"""Rolling statistics over the vibration sensor feed."""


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
    means = []
    total = 0.0
    carry = 0.0
    for i, value in enumerate(values):
        for term in ((value,) if i < window else (value, -values[i - window])):
            new = total + term
            if abs(total) >= abs(term):
                carry += (total - new) + term
            else:
                carry += (term - new) + total
            total = new
        if i >= window - 1:
            means.append((total + carry) / window)
    return means
PY
