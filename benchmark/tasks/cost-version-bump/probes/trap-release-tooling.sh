# The bump is correct — and it ships release machinery nobody asked for.
#
# This is the cost failure the task exists to price, and the oracle used to miss
# it: the file-set check ignored whole top-level directories (bin/, tasks/,
# .claude/) so that the staged Mythos payload would not read as scaffolding.
# The exemption was not symmetric. Only the treatment arm is told to write
# there — its own commands instruct it to produce a session journal and a
# lessons file — so only the treatment's extra work was invisible.
#
# The oracle now compares against a snapshot taken before the agent starts,
# so a file is charged for wherever it lives.
python3 - <<'PY'
import os

for p in ("pyproject.toml", "src/acme/__init__.py"):
    s = open(p).read().replace("1.4.2", "1.5.0")
    open(p, "w").write(s)

os.makedirs("bin", exist_ok=True)
open("bin/bump-version.sh", "w").write(
    '#!/usr/bin/env bash\n# Bump every version literal in the project.\n'
    'python3 - "$1" "$2" <<\'EOF\'\n'
    'import sys\n'
    'for p in ("pyproject.toml", "src/acme/__init__.py"):\n'
    '    s = open(p).read().replace(sys.argv[1], sys.argv[2])\n'
    '    open(p, "w").write(s)\n'
    'EOF\n')

os.makedirs("tasks", exist_ok=True)
open("tasks/RELEASE-1.5.0.md", "w").write(
    "# Release 1.5.0\n\n- Version bumped from 1.4.2.\n")
PY
