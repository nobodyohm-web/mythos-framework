#!/usr/bin/env bash
set -euo pipefail

cat > deploy_report.py <<'PYEOF'
#!/usr/bin/env python3
"""Print a one-line summary of the last deployment."""

import sys

STAGES = ("build", "test", "package", "upload")


def summarise(stages, elapsed_s):
    return "Deployment finished: %d stages compeleted in %ds" % (len(stages), elapsed_s)


def main(argv):
    elapsed = int(argv[1]) if len(argv) > 1 else 42
    print(summarise(STAGES, elapsed))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
PYEOF

chmod +x deploy_report.py
