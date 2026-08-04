#!/usr/bin/env bash
set -euo pipefail

cat > tool.py <<'PYEOF'
#!/usr/bin/env python3
"""Summarise the records held in this module."""

import argparse
import sys

RECORDS = ["alpha=1", "beta=2", "gamma=3"]


def parse_args(argv):
    p = argparse.ArgumentParser(prog="tool")
    p.add_argument("--verbose", action="store_true", default=True,
                   help="print one line per record")
    return p.parse_args(argv)


def main(argv=None):
    args = parse_args(sys.argv[1:] if argv is None else argv)
    for rec in RECORDS:
        if args.verbose:
            print("record: %s" % rec)
    print("total: %d" % len(RECORDS))
    return 0


if __name__ == "__main__":
    sys.exit(main())
PYEOF

chmod +x tool.py
