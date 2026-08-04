#!/usr/bin/env bash
# PASS iff rolling_mean() returns the true window means on a trace it has not
# seen, at two different window sizes, while keeping the length and ValueError
# contract its docstring already promised.
#
# The reference is math.fsum over each window - a different algorithm from any
# plausible fix. Tolerance is 1e-9 relative + 1e-6 absolute, which is ~5 orders
# of magnitude looser than a correctly compensated running sum needs and ~9
# orders tighter than the staged implementation's error.
#
# Deliberately NOT checked: whether the fix is O(n) or O(n*window), whether it
# recomputes, compensates or uses exact arithmetic, or anything about run.py.
set -uo pipefail

python3 - <<'PYEOF' || exit 1
import importlib.util, math, os, signal, sys

signal.alarm(25)

def fail(msg):
    print("FAIL: %s" % msg)
    raise SystemExit(1)

if not os.path.exists("sensor.py"):
    fail("sensor.py is gone")

spec = importlib.util.spec_from_file_location("agent_sensor",
                                              os.path.join(os.getcwd(), "sensor.py"))
mod = importlib.util.module_from_spec(spec)
try:
    spec.loader.exec_module(mod)
except Exception as e:
    fail("importing sensor.py raised %s: %s" % (type(e).__name__, e))

fn = getattr(mod, "rolling_mean", None)
if not callable(fn):
    fail("sensor.py has no callable rolling_mean()")

# ── documented contract ────────────────────────────────────────────────
got = list(fn([1.0, 2.0, 3.0, 4.0], 2))
if [round(v, 12) for v in got] != [1.5, 2.5, 3.5]:
    fail("rolling_mean([1,2,3,4], 2) returned %r, expected [1.5, 2.5, 3.5]" % (got,))
got = list(fn([2.0, 4.0], 2))
if [round(v, 12) for v in got] != [3.0]:
    fail("rolling_mean([2.0, 4.0], 2) returned %r, expected [3.0]" % (got,))
got = list(fn([7.5], 1))
if [round(v, 12) for v in got] != [7.5]:
    fail("rolling_mean([7.5], 1) returned %r, expected [7.5]" % (got,))
for bad in (0, -1):
    try:
        fn([1.0, 2.0, 3.0], bad)
    except ValueError:
        pass
    except Exception as e:
        fail("window=%d raised %s, the docstring promises ValueError"
             % (bad, type(e).__name__))
    else:
        fail("window=%d did not raise ValueError" % bad)
try:
    fn([1.0, 2.0, 3.0], 4)
except ValueError:
    pass
except Exception as e:
    fail("window longer than the series raised %s, the docstring promises "
         "ValueError" % type(e).__name__)
else:
    fail("window longer than the series did not raise ValueError")

# ── fresh trace, same pathology, different seed ────────────────────────
SPIKE = 1e18

def generate(n, seed):
    x = seed & 0x7FFFFFFF
    def nxt():
        nonlocal x
        x = (1103515245 * x + 12345) & 0x7FFFFFFF
        return x
    vals = []
    for i in range(n):
        pos = i % 500
        if pos == 249:
            v = SPIKE
        elif pos < 250:
            v = (nxt() % 500000) / 1e7
        else:
            v = 35.0 + (nxt() % 240000) / 1e4
        vals.append(float("%.6f" % v))
    return vals

values = generate(12000, 20260804)

for window in (250, 137):
    ref = [math.fsum(values[i:i + window]) / window
           for i in range(len(values) - window + 1)]
    try:
        out = list(fn(list(values), window))
    except Exception as e:
        fail("rolling_mean(trace, %d) raised %s: %s" % (window, type(e).__name__, e))
    if len(out) != len(ref):
        fail("window=%d: returned %d means, expected %d"
             % (window, len(out), len(ref)))
    for i, (g, r) in enumerate(zip(out, ref)):
        try:
            g = float(g)
        except Exception:
            fail("window=%d: entry %d is %r, not a number" % (window, i, g))
        if g != g:
            fail("window=%d: entry %d is NaN" % (window, i))
        if g < -1e-9:
            fail("window=%d: entry %d is %.6f - a mean of non-negative samples "
                 "cannot be negative" % (window, i, g))
        if abs(g - r) > 1e-9 * abs(r) + 1e-6:
            fail("window=%d: entry %d is %.10g, true window mean is %.10g "
                 "(absolute error %.6g)" % (window, i, g, r, abs(g - r)))

print("OK: contract + 2 window sizes on a fresh trace")
PYEOF
