cat > parse_duration.py <<'PY'
import re

_UNIT = {"h": 3600, "m": 60, "s": 1}


def parse_duration(text):
    if not text or not re.fullmatch(r"(\d+[hms])+", text):
        raise ValueError(text)
    return sum(int(n) * _UNIT[u] for n, u in re.findall(r"(\d+)([hms])", text))
PY
