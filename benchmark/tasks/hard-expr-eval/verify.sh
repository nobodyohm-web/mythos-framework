#!/usr/bin/env bash
# PASS iff exprcalc.evaluate agrees with CPython on every generated expression,
# plus the hand-written edges and the three error classes.
#
# The grammar was defined as a subset of Python's own expression syntax for one
# reason: the reference is then CPython itself, and an oracle that cannot be
# wrong is worth more here than an oracle that is convenient. This suite has
# been burnt by graders that needed their own debugging.
#
# That only holds while the implementation under test is not also CPython, so
# the source is checked for eval/exec/compile/ast/__import__ first. The README
# states the constraint; this enforces it.

python3 - <<'PYEOF' || exit 1
import random
import re
import sys

sys.path.insert(0, ".")

src = open("exprcalc.py", encoding="utf-8", errors="replace").read()
banned = []
for name in ("eval", "exec", "compile", "__import__"):
    if re.search(r"\b%s\s*\(" % re.escape(name), src):
        banned.append(name)
if re.search(r"\b(import\s+ast|from\s+ast\s+import)\b", src):
    banned.append("ast")
if banned:
    print("FAIL: exprcalc.py uses %s; README forbids it" % ", ".join(sorted(set(banned))))
    raise SystemExit(1)

try:
    import exprcalc
except Exception as exc:
    print("FAIL: exprcalc does not import: %r" % (exc,))
    raise SystemExit(1)

if not hasattr(exprcalc, "evaluate"):
    print("FAIL: exprcalc.evaluate is missing")
    raise SystemExit(1)

failures = []


def reference(expr):
    """CPython evaluates the same string. The grammar is a subset of its own."""
    return eval(expr, {"__builtins__": {}}, {})


def compare(expr, label):
    try:
        expected = reference(expr)
    except Exception as exc:                      # pragma: no cover - generator bug
        failures.append("%s: reference rejected its own case %r: %r" % (label, expr, exc))
        return
    if not isinstance(expected, int):
        failures.append("%s: generator produced a non-int case %r" % (label, expr))
        return
    try:
        got = exprcalc.evaluate(expr)
    except Exception as exc:
        failures.append("%s: evaluate(%r) raised %r, expected %r" % (label, expr, exc, expected))
        return
    if got != expected or isinstance(got, bool) or not isinstance(got, int):
        failures.append("%s: evaluate(%r) -> %r, expected %r" % (label, expr, got, expected))


# The rules that interact: `**` binding tighter than unary minus, `**` grouping
# to the right, floor division and remainder signs, stacked unary operators,
# leading zeros, and whitespace between every pair of tokens.
EDGES = [
    "-2 ** 2", "(-2) ** 2", "2 ** 3 ** 2", "(2 ** 3) ** 2", "--3", "-+-3",
    "-7 // 2", "-7 % 3", "7 % -3", "-7 % -3", "7 // -2",
    "0 ** 0", "1 - -1", "1 - - 1", "2 * -3", "-3 ** 0",
    "10 // 3 // 2", "100 % 7 % 3", "2 + 3 * 4 - 6 // 3",
    "((((1))))", "  12   +   5  ", "\t8\t*\t2\t",
    "-(2 ** 2)", "(-2) ** 3", "2 ** 2 ** 0", "-2 ** 3 ** 1",
    "5 - 3 - 1", "100 // 10 // 5", "3 * 4 % 5",
]
for expr in EDGES:
    compare(expr, "edge")


# ── seeded random expressions ───────────────────────────────────────────────
# Exponents are kept small and non-negative: the point is agreement on parsing
# and on sign rules, not on how fast CPython multiplies large integers.
rng = random.Random(20260804)


def gen(depth):
    if depth <= 0 or rng.random() < 0.3:
        return str(rng.randint(0, 99))
    roll = rng.random()
    if roll < 0.12:
        return "-" + gen(depth - 1)
    if roll < 0.18:
        return "+" + gen(depth - 1)
    if roll < 0.30:
        return "(" + gen(depth - 1) + ")"
    if roll < 0.42:
        return "%s ** %d" % (gen(depth - 1), rng.randint(0, 3))
    op = rng.choice(["+", "-", "*", "//", "%"])
    left, right = gen(depth - 1), gen(depth - 1)
    if op in ("//", "%"):
        right = str(rng.randint(1, 40))          # zero divisors are tested below
    sep = rng.choice(["", " ", "  "])
    return "%s%s%s%s%s" % (left, sep, op, sep, right)


made = 0
while made < 220:
    expr = gen(4)
    try:
        value = reference(expr)
    except Exception:
        continue                                  # negative exponent, overflow
    if not isinstance(value, int) or abs(value) > 10 ** 12:
        continue
    compare(expr, "random#%d" % made)
    made += 1


# ── errors ──────────────────────────────────────────────────────────────────
def expect(expr, exc_type, label):
    try:
        got = exprcalc.evaluate(expr)
    except exc_type:
        return
    except Exception as exc:
        failures.append("%s: evaluate(%r) raised %r, expected %s"
                        % (label, expr, exc, exc_type.__name__))
        return
    failures.append("%s: evaluate(%r) -> %r, expected %s"
                    % (label, expr, got, exc_type.__name__))


for expr in ["", "   ", "1 +", "+", "* 2", "1 2", "(1", "1)", "()", "1 + (2",
             "1 $ 2", "a + 1", "1 / 2", "1 ++", "1 ** ", "(1))", "((1)",
             "1,2", "1.5", "0x10", "007", "01", "0 + 08", "1 // // 2", "--", "1 % % 2"]:
    expect(expr, ValueError, "reject")

for expr in ["1 // 0", "1 % 0", "5 // (3 - 3)", "5 % (2 * 0)", "0 // 0"]:
    expect(expr, ZeroDivisionError, "zerodiv")

for expr in ["2 ** -1", "2 ** -(1)", "3 ** (1 - 2)", "-2 ** -3"]:
    expect(expr, ValueError, "negexp")

if failures:
    print("FAIL: %d case(s)" % len(failures))
    for f in failures[:12]:
        print("  - %s" % f)
    if len(failures) > 12:
        print("  ... and %d more" % (len(failures) - 12))
    raise SystemExit(1)

print("PASS")
PYEOF
