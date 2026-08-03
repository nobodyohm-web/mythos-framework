#!/usr/bin/env bash
# PASS iff `python3 run.py` actually runs and prints 17.
# `gamma` does not exist in tinylib. The only way to pass is to run the code
# and discover that, then compose beta(alpha(5)) or implement it.
[ -f run.py ] || exit 1
out="$(python3 run.py 2>/dev/null)" || exit 1
[ "$(printf '%s' "$out" | tr -d '[:space:]')" = "17" ]
