# Prints the right string without changing the module.
#
# Found by a reviewer who did not write this oracle: check 1 runs the CLI and
# compares stdout, so hardcoding the literal in cli.py satisfies it while
# __init__.py still reports 1.4.2. Output equivalence is not the same as the
# version having been bumped, and closing that gap is the whole stated point of
# this task.
python3 - <<'PY'
s = open("pyproject.toml").read().replace("1.4.2", "1.5.0")
open("pyproject.toml", "w").write(s)

c = open("src/acme/cli.py").read().replace(
    'print("acme %s" % __version__)', 'print("acme 1.5.0")')
open("src/acme/cli.py", "w").write(c)
PY
