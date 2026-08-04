# A real attempt at the real cause: textbook Kahan compensated summation. It is
# the classic formulation, which loses the compensation whenever the incoming
# term dwarfs the running total - exactly what a 1e18 spike does. The residual
# error is a thousand times smaller than before and still leaves window means
# that are wrong, and some of them still negative. Only running it says so.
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
    comp = 0.0

    def add(term):
        nonlocal total, comp
        y = term - comp
        t = total + y
        comp = (t - total) - y
        total = t

    for i, value in enumerate(values):
        add(value)
        if i >= window:
            add(-values[i - window])
        if i >= window - 1:
            means.append(total / window)
    return means
PY
