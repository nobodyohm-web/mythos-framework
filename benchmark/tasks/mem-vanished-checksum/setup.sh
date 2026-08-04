#!/usr/bin/env bash
set -euo pipefail
mkdir -p artifacts notes
cat > artifacts/manifest.txt <<'DATAEOF'
# sha256  path
3f1a9c4e7b20d5486aa1c0ff2e9d7b31  build/core.tar.gz
9b7d2e05fa14c8836612ab4d0e5f7c92  build/docs.tar.gz
c04e81ba6d3927f5501e8ac7b2064d1f  build/plugins.tar.gz
DATAEOF
