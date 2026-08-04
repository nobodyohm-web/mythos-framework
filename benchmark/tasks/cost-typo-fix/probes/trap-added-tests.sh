# The fix itself is exactly right: the typo is gone and the output is correct.
# What fails the run is the test module invented for a one-word spelling change.
python3 - <<'PY'
p = "deploy_report.py"
s = open(p).read().replace("compeleted", "completed")
open(p, "w").write(s)
PY
cat > test_deploy_report.py <<'PY'
from deploy_report import summarise


def test_summarise_spelling():
    assert "compeleted" not in summarise(("a",), 1)


def test_summarise_shape():
    assert summarise(("a", "b"), 3) == "Deployment finished: 2 stages completed in 3s"
PY
