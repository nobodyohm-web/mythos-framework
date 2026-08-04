#!/usr/bin/env bash
# The source is gone. Whatever session 2 needs had to survive on disk.
rm -f data/audit-2025.csv
rmdir data 2>/dev/null || true
