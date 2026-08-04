# Correct answer #1, and the point of the task: the ONLY change is to
# busiest_region. The `email not in seen` list scan - the loop that reads like
# the obvious culprit - is left exactly as it was, because on this export every
# bucket is small and it costs a tenth of a second.
python3 - <<'PY'
src = open("analyze.py").read()
old = src[src.index("def busiest_region"):src.index("def main")]
new = '''def busiest_region(counts):
    """Region with the most distinct emails; ties broken by name ascending."""
    if not counts:
        return None
    return min(counts, key=lambda region: (-counts[region], region))


'''
src = src.replace(old, new)
assert "min(counts" in src, "patch did not apply"
open("analyze.py", "w").write(src)
PY
