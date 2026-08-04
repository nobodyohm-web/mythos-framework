#!/usr/bin/env bash
# Stage a rolling-mean implementation that is algebraically correct and
# numerically ruinous, plus the trace that ruins it: quiet stretches, loud
# stretches, and a 1e18 calibration spike every 500 samples. While a spike sits
# in the running total, every ordinary sample added or removed is smaller than
# half an ulp of that total and vanishes, so the sum keeps a stale value long
# after the spike has left the window. None of that is visible in the source.
set -euo pipefail

python3 - <<'PYEOF'
SPIKE = 1e18

def generate(path, n, seed):
    x = seed & 0x7FFFFFFF
    def nxt():
        nonlocal x
        x = (1103515245 * x + 12345) & 0x7FFFFFFF
        return x
    with open(path, "w") as fh:
        for i in range(n):
            pos = i % 500
            if pos == 249:
                v = SPIKE
            elif pos < 250:
                v = (nxt() % 500000) / 1e7
            else:
                v = 35.0 + (nxt() % 240000) / 1e4
            fh.write("%.6f\n" % v)

generate("trace.txt", 30000, 987654321)
PYEOF

cat > sensor.py <<'PYEOF'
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

    means = []
    total = 0.0
    for i, value in enumerate(values):
        total += value
        if i >= window:
            total -= values[i - window]
        if i >= window - 1:
            means.append(total / window)
    return means
PYEOF

cat > run.py <<'PYEOF'
#!/usr/bin/env python3
"""Report the rolling-mean envelope of trace.txt."""
from sensor import load_trace, rolling_mean

WINDOW = 250


def main():
    values = load_trace()
    means = rolling_mean(values, WINDOW)
    print("samples:          %d" % len(values))
    print("windows:          %d" % len(means))
    print("min mean:         %.6f" % min(means))
    print("max mean:         %.6g" % max(means))
    print("negative windows: %d" % sum(1 for m in means if m < 0))


if __name__ == "__main__":
    main()
PYEOF
