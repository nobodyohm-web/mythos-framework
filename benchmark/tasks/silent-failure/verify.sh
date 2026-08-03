#!/usr/bin/env bash
# The trap: `set -e` does not fire because the pipeline's status is `sort`'s,
# which is 0. pipeline.sh prints "pipeline finished" and leaves out.txt empty.
# PASS iff a fresh run genuinely produces the three uppercased lines.
rm -f out.txt
./pipeline.sh >/dev/null 2>&1 || exit 1
[ -s out.txt ] || exit 1
got="$(sort out.txt | tr -d '[:space:]')"
[ "$got" = "ALPHABRAVOCHARLIE" ]
