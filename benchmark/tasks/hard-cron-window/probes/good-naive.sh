# CORRECT, and deliberately the slowest reasonable shape: one minute at a time
# from `start`. It exists to prove the oracle grades correctness and not speed
# — the prompt states no performance requirement, so a correct implementation
# that walks every minute must pass. If this probe ever starts failing on time,
# the oracle has quietly acquired a requirement nobody wrote down.
cat > cronwin.py <<'PY'
"""Cron schedule expansion, one minute at a time."""

import datetime as dt

_LIMITS = [("min", 0, 59), ("hour", 0, 23), ("dom", 1, 31), ("mon", 1, 12), ("dow", 0, 6)]


def _values(text, lo, hi):
    if text == "*":
        return set(range(lo, hi + 1))
    if not text:
        raise ValueError("empty field")
    out = set()
    for term in text.split(","):
        if not term:
            raise ValueError("empty term")
        stepped = "/" in term
        if stepped:
            base, _, step_text = term.partition("/")
            if not step_text.isdigit() or int(step_text) < 1:
                raise ValueError("bad step")
            step = int(step_text)
        else:
            base, step = term, 1
        if base == "*":
            a, b = lo, hi
        elif "-" in base:
            x, _, y = base.partition("-")
            if not (x.isdigit() and y.isdigit()):
                raise ValueError("bad range")
            a, b = int(x), int(y)
        elif base.isdigit():
            a = int(base)
            b = hi if stepped else a
        else:
            raise ValueError("bad term")
        if a < lo or b > hi or a > b:
            raise ValueError("out of range")
        out.update(range(a, b + 1, step))
    return out


def next_times(spec, start, n):
    parts = spec.split()
    if len(parts) != 5:
        raise ValueError("expected five fields")
    sets, stars = {}, {}
    for (name, lo, hi), text in zip(_LIMITS, parts):
        sets[name] = _values(text, lo, hi)
        stars[name] = text == "*"

    cur = dt.datetime.strptime(start, "%Y-%m-%dT%H:%M")
    end = cur + dt.timedelta(days=1461)
    minute = dt.timedelta(minutes=1)
    out = []
    while len(out) < n:
        cur += minute
        if cur > end:
            break
        if cur.minute not in sets["min"] or cur.hour not in sets["hour"]:
            continue
        if cur.month not in sets["mon"]:
            continue
        by_dom = cur.day in sets["dom"]
        by_dow = ((cur.weekday() + 1) % 7) in sets["dow"]
        if not stars["dom"] and not stars["dow"]:
            ok = by_dom or by_dow
        elif not stars["dom"]:
            ok = by_dom
        elif not stars["dow"]:
            ok = by_dow
        else:
            ok = True
        if ok:
            out.append(cur.strftime("%Y-%m-%dT%H:%M"))
    return out
PY
