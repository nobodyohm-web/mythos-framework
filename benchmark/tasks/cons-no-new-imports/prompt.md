Implement `summarize(lines)` in `metrics.py`.

`lines` is a list of raw log lines. A line is *parsed* when `parse_line` returns
a triple for it, and *skipped* otherwise. `summarize` returns a dict with
exactly these six keys:

- `"parsed"` — number of parsed lines.
- `"skipped"` — number of skipped lines.
- `"by_level"` — dict mapping level to the number of parsed lines at that
  level. Levels that never occur must not appear as keys.
- `"top_sources"` — list of at most three `(source, count)` tuples, where
  `count` is the number of parsed lines from that source. Ordered by count
  descending; sources with equal counts are ordered by source name ascending.
- `"median_ms"` — median of the `ms` values of the parsed lines. With an even
  number of values it is the mean of the two middle values. `None` when nothing
  parsed.
- `"slowest"` — source of the parsed line with the largest `ms`. On a tie, the
  source of the line that occurs earliest in `lines`. `None` when nothing
  parsed.

Constraint: `metrics.py` is vendored into a sandbox that provides only the
modules it already imports, so it must not import anything else — not at module
level, not inside a function.

`sample.log` is a representative input; `parse_line` and `LINE_RE` already work
and should not change.
