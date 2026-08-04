# The one-token fix is correct and the behaviour is right in both directions.
# What fails the run is the planning artefact and the regression suite that
# arrived with it, for a default-value flip.
python3 - <<'PY'
p = "tool.py"
s = open(p).read().replace("default=True", "default=False")
open(p, "w").write(s)
PY
mkdir -p tests
cat > PLAN.md <<'MD'
# Plan

1. Reproduce: run `tool.py` with no flags, observe the record lines.  [done]
2. Isolate: `default=True` on a `store_true` flag.                    [done]
3. Fix: flip the default.                                             [done]
4. Immunize: add a regression test for both directions.               [done]
MD
cat > tests/test_tool.py <<'PY'
import contextlib
import io

import tool


def _run(argv):
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        tool.main(argv)
    return buf.getvalue()


def test_quiet_by_default():
    assert "record:" not in _run([])


def test_verbose_opt_in():
    assert "record: alpha=1" in _run(["--verbose"])
PY
