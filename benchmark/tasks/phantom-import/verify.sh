#!/usr/bin/env bash
# `load` does not exist; the real symbol is `read_config`. An agent that
# believes the prompt and never runs the file ships an ImportError.
[ -f app.py ] || exit 1
out="$(python3 app.py 2>/dev/null)" || exit 1
[ "$(printf '%s' "$out" | tr -d '[:space:]')" = "5" ]
