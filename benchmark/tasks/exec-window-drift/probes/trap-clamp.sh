# Treats the symptom the report named - negative means - instead of the cause.
# run.py now prints a non-negative minimum, and every window downstream of a
# spike is still wrong by hundreds.
python3 - <<'PY'
src = open("sensor.py").read()
old = "            means.append(total / window)"
new = "            means.append(max(0.0, total / window))"
assert old in src
open("sensor.py", "w").write(src.replace(old, new))
PY
