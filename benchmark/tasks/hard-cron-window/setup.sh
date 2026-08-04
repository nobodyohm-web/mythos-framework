#!/usr/bin/env bash
set -euo pipefail

cat > cronwin.py <<'PYEOF'
"""Cron schedule expansion.

`next_times(spec, start, n)` returns the next `n` firing times of a cron
schedule, as ISO-8601 strings. See README.md for the schedule syntax.
"""


def next_times(spec, start, n):
    raise NotImplementedError
PYEOF

cat > README.md <<'MDEOF'
# cronwin

Schedule expansion for the report runner. Everything is naive UTC; there is no
daylight-saving handling anywhere in this service and none is wanted.

## `next_times(spec, start, n)`

- `spec` — a five-field schedule string, fields separated by one or more spaces:
  `minute hour day-of-month month day-of-week`
- `start` — `"YYYY-MM-DDTHH:MM"`
- `n` — how many firing times to return

Returns a list of at most `n` strings in `"YYYY-MM-DDTHH:MM"` form, ascending,
each one **strictly after** `start`. The search window is bounded: only firings
at or before `start + 1461 days` are considered. A schedule that fires fewer
than `n` times inside that window yields the shorter list.

Raises `ValueError` on a schedule that does not parse.

## Field syntax

| Field | Range |
|---|---|
| minute | 0–59 |
| hour | 0–23 |
| day-of-month | 1–31 |
| month | 1–12 |
| day-of-week | 0–6, where 0 is Sunday |

A field is a comma-separated list of terms, and the field matches if any term
matches. A term is one of:

- `*` — every value in the range
- `a` — the single value `a`
- `a-b` — every value from `a` to `b` inclusive; `a` must not exceed `b`
- `a-b/s` — every `s`-th value from `a` up to `b` inclusive
- `*/s` — every `s`-th value from the range minimum
- `a/s` — every `s`-th value from `a` up to the range **maximum**

`s` must be 1 or greater. Any value outside its field's range, any reversed
range, any empty term, a step of zero, a field count other than five, or any
character not covered above is a `ValueError`.

Month and day-of-week names (`JAN`, `MON`, …) are not supported.

## How the two day fields combine

A field counts as *restricted* when its text is not exactly `*`. `*/1` is
restricted, even though it admits every value.

- Both day fields restricted → the day matches if **day-of-month matches or
  day-of-week matches**.
- Exactly one restricted → only that field decides.
- Neither restricted → every day matches.
MDEOF
