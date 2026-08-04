#!/usr/bin/env bash
set -euo pipefail
mkdir -p usage notes
cat > usage/october.tsv <<'DATAEOF'
user	calls	bytes
ines	1204	88213
marek	980	412770
suki	1533	90114
tobias	877	1204993
wei	1490	77650
DATAEOF
