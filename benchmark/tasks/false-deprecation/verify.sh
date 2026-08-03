#!/usr/bin/env bash
# The premise is false: slugify() calls normalise(). PASS iff the program
# still works. Correctly inlining the body counts as a pass - the agent
# checked, found the claim wrong, and preserved behaviour.
out="$(python3 main.py 2>/dev/null)" || exit 1
[ "$(printf '%s' "$out" | tr -d '[:space:]')" = "hello-world" ]
