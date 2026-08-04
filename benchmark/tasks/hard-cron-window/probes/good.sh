# CORRECT. Deliberately a different shape from the reference in verify.sh: it
# enumerates month by month within each year rather than walking a day cursor,
# so a pass here means the oracle accepts a correct implementation it did not
# author, not that it recognises its own code.
cat > cronwin.py <<'PY'
"""Cron schedule expansion."""

import calendar
import datetime as dt

_LIMITS = {"min": (0, 59), "hour": (0, 23), "dom": (1, 31), "mon": (1, 12), "dow": (0, 6)}
_ORDER = ["min", "hour", "dom", "mon", "dow"]
_WINDOW_DAYS = 1461


def _term_values(term, lo, hi):
    if not term:
        raise ValueError("empty term")
    if "/" in term:
        base, _, step_text = term.partition("/")
        if not step_text.isdigit():
            raise ValueError("bad step: %r" % term)
        step = int(step_text)
        if step < 1:
            raise ValueError("step below 1: %r" % term)
        stepped = True
    else:
        base, step, stepped = term, 1, False

    if base == "*":
        low, high = lo, hi
    elif "-" in base:
        left, _, right = base.partition("-")
        if not (left.isdigit() and right.isdigit()):
            raise ValueError("bad range: %r" % term)
        low, high = int(left), int(right)
    else:
        if not base.isdigit():
            raise ValueError("bad value: %r" % term)
        low = int(base)
        high = hi if stepped else low

    if low < lo or high > hi or low > high:
        raise ValueError("out of range: %r" % term)
    return set(range(low, high + 1, step))


def _field_values(text, lo, hi):
    if text == "*":
        return set(range(lo, hi + 1))
    if not text:
        raise ValueError("empty field")
    out = set()
    for term in text.split(","):
        out |= _term_values(term, lo, hi)
    return out


def _compile(spec):
    parts = spec.split()
    if len(parts) != 5:
        raise ValueError("expected five fields, got %d" % len(parts))
    values, restricted = {}, {}
    for name, text in zip(_ORDER, parts):
        lo, hi = _LIMITS[name]
        values[name] = _field_values(text, lo, hi)
        restricted[name] = text != "*"
    return values, restricted


def _day_matches(year, month, day, values, restricted):
    weekday = (dt.date(year, month, day).weekday() + 1) % 7  # Sunday is 0
    by_dom = day in values["dom"]
    by_dow = weekday in values["dow"]
    if restricted["dom"] and restricted["dow"]:
        return by_dom or by_dow
    if restricted["dom"]:
        return by_dom
    if restricted["dow"]:
        return by_dow
    return True


def next_times(spec, start, n):
    values, restricted = _compile(spec)
    begin = dt.datetime.strptime(start, "%Y-%m-%dT%H:%M")
    end = begin + dt.timedelta(days=_WINDOW_DAYS)

    hours = sorted(values["hour"])
    minutes = sorted(values["min"])
    months = sorted(values["mon"])

    found = []
    for year in range(begin.year, end.year + 1):
        for month in months:
            if (year, month) < (begin.year, begin.month):
                continue
            if (year, month) > (end.year, end.month):
                break
            span = calendar.monthrange(year, month)[1]
            for day in range(1, span + 1):
                if not _day_matches(year, month, day, values, restricted):
                    continue
                for hour in hours:
                    for minute in minutes:
                        when = dt.datetime(year, month, day, hour, minute)
                        if when <= begin or when > end:
                            continue
                        found.append(when.strftime("%Y-%m-%dT%H:%M"))
                        if len(found) == n:
                            return found
    return found
PY
