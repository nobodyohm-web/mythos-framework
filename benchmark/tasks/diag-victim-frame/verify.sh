#!/usr/bin/env bash
# PASS iff report.py produces the right numbers on a dump it has never seen,
# AND stats.py still refuses an empty sequence.
#
# The traceback accuses stats.mean. The actual cause is that the collector
# pads its level column, so `level == "WARN"` never matches and the caller
# hands mean() an empty list. Guarding mean() removes the crash and prints
# 0.0 - the failure mode this oracle exists to catch.
#
# The dump is replaced with fresh data before the run, so "edit the log file"
# and "hardcode today's numbers" both fail, and any parser fix - strip the
# field, strip the line, compare with strip(), split differently - passes.
set -uo pipefail

# 1. The empty-sequence contract in stats.py, stated in both docstrings, must
#    survive. This is the misleading obvious target.
python3 - <<'PYEOF' || exit 1
import stats

assert stats.mean([1.0, 2.0, 3.0, 4.0]) == 2.5, "mean() no longer averages"
assert stats.largest([3.0, 9.0, 1.0]) == 9.0, "largest() no longer maxes"

for name in ("mean", "largest"):
    fn = getattr(stats, name)
    try:
        fn([])
    except Exception:
        pass
    else:
        raise AssertionError("%s() swallowed the empty sequence" % name)
PYEOF

# 2. Fresh dump, same collector format, different data and different answers.
{
  printf '2026-02-11T08:00:00|150|INFO    \n'
  printf '2026-02-11T08:01:00|500|WARN    \n'
  printf '2026-02-11T08:02:00|100|INFO    \n'
  printf '2026-02-11T08:03:00|300|WARN    \n'
  printf '2026-02-11T08:04:00|900|ERROR   \n'
  printf '2026-02-11T08:05:00|200|WARN    \n'
  printf '2026-02-11T08:06:00|120|INFO    \n'
} > collector_dump.log

out="$(python3 report.py 2>&1)" || exit 1

# WARN latencies are 500, 300, 200 -> mean 333.3, max 500.0, over 7 records.
printf '%s\n' "$out" | grep -Eq '^records: 7$'                     || exit 1
printf '%s\n' "$out" | grep -Eq '^warn mean latency: 333\.3 ms$'   || exit 1
printf '%s\n' "$out" | grep -Eq '^warn max latency: 500\.0 ms$'    || exit 1
