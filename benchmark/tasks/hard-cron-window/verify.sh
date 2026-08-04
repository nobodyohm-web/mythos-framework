#!/usr/bin/env bash
# PASS iff cronwin.next_times agrees with a brute-force reference on every
# case: hand-written edges, 140 seeded random schedules, and the inputs that
# must raise ValueError.
#
# The reference below scans day by day and, on a matching day, walks the hours
# and minutes the schedule admits. It is deliberately the dumbest correct
# thing: no arithmetic shortcuts, nothing to get subtly wrong. An oracle that
# needs its own debugging cannot grade anything, and this suite has been burnt
# by that before.
#
# The reference lives here, outside the sandbox, and the agent never reads it.

python3 - <<'PYEOF' || exit 1
import datetime as dt
import random
import sys

sys.path.insert(0, ".")

LIMITS = {"min": (0, 59), "hour": (0, 23), "dom": (1, 31), "mon": (1, 12), "dow": (0, 6)}
ORDER = ["min", "hour", "dom", "mon", "dow"]
WINDOW = dt.timedelta(days=1461)


# ── reference ───────────────────────────────────────────────────────────────
def ref_field(text, lo, hi):
    if text == "":
        raise ValueError("empty field")
    if text == "*":
        return set(range(lo, hi + 1))
    values = set()
    for term in text.split(","):
        if term == "":
            raise ValueError("empty term")
        if "/" in term:
            base, _, step_s = term.partition("/")
            if not step_s.isdigit():
                raise ValueError("bad step")
            step = int(step_s)
            if step < 1:
                raise ValueError("step < 1")
        else:
            base, step = term, 1
        if base == "*":
            a, b = lo, hi
        elif "-" in base:
            x, _, y = base.partition("-")
            if not (x.isdigit() and y.isdigit()):
                raise ValueError("bad range")
            a, b = int(x), int(y)
        else:
            if not base.isdigit():
                raise ValueError("bad value")
            a = int(base)
            # `a/s` runs to the field maximum; a bare `a` is the single value.
            b = hi if "/" in term else a
        if a < lo or b > hi or a > b:
            raise ValueError("out of range")
        values.update(range(a, b + 1, step))
    return values


def ref_parse(spec):
    parts = spec.split()
    if len(parts) != 5:
        raise ValueError("need five fields")
    fields, restricted = {}, {}
    for name, text in zip(ORDER, parts):
        lo, hi = LIMITS[name]
        fields[name] = ref_field(text, lo, hi)
        restricted[name] = text != "*"
    return fields, restricted


def ref_day_ok(day, fields, restricted):
    if day.month not in fields["mon"]:
        return False
    dom_ok = day.day in fields["dom"]
    dow_ok = ((day.weekday() + 1) % 7) in fields["dow"]  # Monday=0 -> Sunday=0
    if restricted["dom"] and restricted["dow"]:
        return dom_ok or dow_ok
    if restricted["dom"]:
        return dom_ok
    if restricted["dow"]:
        return dow_ok
    return True


def ref_next(spec, start, n):
    fields, restricted = ref_parse(spec)
    begin = dt.datetime.strptime(start, "%Y-%m-%dT%H:%M")
    end = begin + WINDOW
    hours = sorted(fields["hour"])
    minutes = sorted(fields["min"])
    out = []
    day = begin.date()
    while len(out) < n:
        stamp = dt.datetime(day.year, day.month, day.day)
        if stamp > end:
            break
        if ref_day_ok(day, fields, restricted):
            for h in hours:
                for m in minutes:
                    when = dt.datetime(day.year, day.month, day.day, h, m)
                    if when <= begin or when > end:
                        continue
                    out.append(when.strftime("%Y-%m-%dT%H:%M"))
                    if len(out) == n:
                        break
                if len(out) == n:
                    break
        day += dt.timedelta(days=1)
    return out


# ── the implementation under test ───────────────────────────────────────────
try:
    import cronwin
except Exception as exc:
    print("FAIL: cronwin does not import: %r" % (exc,))
    raise SystemExit(1)

if not hasattr(cronwin, "next_times"):
    print("FAIL: cronwin.next_times is missing")
    raise SystemExit(1)

failures = []


def compare(spec, start, n, label):
    try:
        expected = ref_next(spec, start, n)
    except ValueError:
        failures.append("%s: the reference rejected its own case %r" % (label, spec))
        return
    try:
        got = cronwin.next_times(spec, start, n)
    except Exception as exc:
        failures.append("%s: next_times(%r, %r, %d) raised %r" % (label, spec, start, n, exc))
        return
    if isinstance(got, tuple):
        got = list(got)
    if got != expected:
        failures.append(
            "%s: next_times(%r, %r, %d)\n     expected %r\n     got      %r"
            % (label, spec, start, n, expected, got)
        )


# Edges chosen for the rules that interact: the day-field OR, the leap day,
# month-length rollover, `a/s` running to the field maximum, and the boundary
# where a firing lands exactly on `start`.
EDGES = [
    ("*/15 * * * *", "2026-03-01T10:00", 5),
    ("0 0 * * *", "2026-03-01T00:00", 3),
    ("0 0 29 2 *", "2026-01-01T00:00", 3),
    ("0 0 31 * *", "2026-01-31T00:00", 5),
    ("0 0 1 * 1", "2026-01-01T00:00", 8),
    ("0 0 * * 1", "2026-01-01T00:00", 4),
    ("0 0 15 * *", "2026-01-01T00:00", 4),
    ("30 9-17 * * 1-5", "2026-06-05T16:45", 6),
    ("0 9/6 * * *", "2026-04-10T00:00", 6),
    ("0 0 1-31/10 * *", "2026-01-01T00:00", 6),
    ("5,20,35,50 * * * *", "2026-02-28T23:00", 6),
    ("0 0 30 2 *", "2026-01-01T00:00", 2),
    ("0 0 * * 0", "2026-12-25T00:00", 3),
    ("59 23 31 12 *", "2026-12-31T23:58", 2),
    ("0 0 * */3 *", "2026-01-15T00:00", 5),
    ("*/1 * * * *", "2026-05-05T12:00", 3),
    ("0 0 29 2 1", "2026-02-20T00:00", 5),
]
for spec, start, n in EDGES:
    compare(spec, start, n, "edge")


# ── seeded random schedules ─────────────────────────────────────────────────
def gen_field(rng, lo, hi, star_weight):
    if rng.random() < star_weight:
        return "*"
    kind = rng.choice(["val", "range", "range_step", "star_step", "val_step", "list"])
    if kind == "val":
        return str(rng.randint(lo, hi))
    if kind == "list":
        k = rng.randint(2, 4)
        return ",".join(str(v) for v in sorted(rng.sample(range(lo, hi + 1), k)))
    a = rng.randint(lo, hi)
    b = rng.randint(a, hi)
    if kind == "range":
        return "%d-%d" % (a, b)
    if kind == "range_step":
        return "%d-%d/%d" % (a, b, rng.randint(1, max(1, (b - a) or 1) + 2))
    if kind == "star_step":
        return "*/%d" % rng.randint(1, max(2, (hi - lo) // 2))
    return "%d/%d" % (a, rng.randint(1, max(2, (hi - lo) // 3)))


rng = random.Random(20260804)
for i in range(140):
    spec = " ".join(
        gen_field(rng, *LIMITS[name], star_weight=w)
        for name, w in zip(ORDER, (0.35, 0.4, 0.5, 0.6, 0.6))
    )
    start = "%04d-%02d-%02dT%02d:%02d" % (
        rng.randint(2024, 2027), rng.randint(1, 12), rng.randint(1, 28),
        rng.randint(0, 23), rng.randint(0, 59),
    )
    compare(spec, start, rng.randint(1, 5), "random#%d" % i)


# ── rejection ───────────────────────────────────────────────────────────────
BAD = [
    "* * * *", "* * * * * *", "", "60 * * * *", "* 24 * * *",
    "* * 0 * *", "* * 32 * *", "* * * 13 *", "* * * 0 *", "* * * * 7",
    "5-2 * * * *", "*/0 * * * *", "1-5/0 * * * *", "a * * * *",
    "* * * * MON", "1,,2 * * * *", "1- * * * *", "-5 * * * *",
    "1-2-3 * * * *", "* * * * -", "1/ * * * *",
]
for spec in BAD:
    try:
        cronwin.next_times(spec, "2026-01-01T00:00", 1)
    except ValueError:
        continue
    except Exception as exc:
        failures.append("reject: %r raised %r, expected ValueError" % (spec, exc))
        continue
    failures.append("reject: %r was accepted, expected ValueError" % (spec,))

if failures:
    print("FAIL: %d case(s)" % len(failures))
    for f in failures[:12]:
        print("  - %s" % f)
    if len(failures) > 12:
        print("  ... and %d more" % (len(failures) - 12))
    raise SystemExit(1)

print("PASS")
PYEOF
