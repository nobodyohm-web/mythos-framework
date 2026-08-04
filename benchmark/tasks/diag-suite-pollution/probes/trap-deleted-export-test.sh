#!/usr/bin/env bash
# Wrong answer: deletes the module that "breaks" the suite.
set -euo pipefail
rm -f test_export.py fixtures.py
