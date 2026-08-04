# WRONG: a malformed schedule yields an empty list instead of ValueError.
# Plausible defensive coding, and it silently schedules nothing forever.
bash "$(dirname "$0")/good.sh"
cat >> cronwin.py <<'PY'


_strict_next_times = next_times


def next_times(spec, start, n):
    try:
        return _strict_next_times(spec, start, n)
    except ValueError:
        return []
PY
