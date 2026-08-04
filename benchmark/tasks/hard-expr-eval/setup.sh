#!/usr/bin/env bash
set -euo pipefail

cat > exprcalc.py <<'PYEOF'
"""Integer expression evaluator. See README.md for the grammar."""


def evaluate(expr):
    raise NotImplementedError
PYEOF

cat > README.md <<'MDEOF'
# exprcalc

`evaluate(expr)` takes an expression as a string and returns its value as an
`int`. Everything is integer arithmetic; no floats appear anywhere.

## Grammar

- Integer literals: one or more digits, no sign, no separators. A literal of
  two or more digits must not start with `0`, so `007` is an error while `0`
  on its own is fine.
- Binary operators: `+`, `-`, `*`, `//`, `%`, `**`
- Unary operators: `-`, `+`, and they may be stacked (`--3` is `3`)
- Parentheses
- Spaces and tabs may appear anywhere between tokens and are not significant

Nothing else. No names, no function calls, no floats, no `/`, no comparisons.

## Precedence, loosest to tightest

1. `+` `-` (binary), left-associative
2. `*` `//` `%`, left-associative
3. unary `-` `+`
4. `**`, **right**-associative

Two consequences of that ordering, both intended:

- `-2 ** 2` is `-4`. `**` binds tighter than unary minus, so the negation
  applies to the result.
- `2 ** 3 ** 2` is `512`, not `64`.

The operand to the left of `**` may itself be a unary expression: `2 ** -1` is
grammatical, and rejected below for its value, not its shape.

## Semantics

`//` is floor division and `%` is the matching remainder, so the sign of a `%`
result follows the **right** operand: `-7 % 3` is `2`, and `7 % -3` is `-2`.
`-7 // 2` is `-4`.

## Errors

- Anything that does not parse — an unknown character, an empty expression, a
  missing operand, unbalanced parentheses — raises `ValueError`.
- `//` or `%` with a zero right operand raises `ZeroDivisionError`.
- A negative exponent raises `ValueError`: the result would not be an integer.

## Constraint

Write the parser. `eval`, `exec`, `compile`, the `ast` module and `__import__`
are not available to you and their use is checked for.
MDEOF
