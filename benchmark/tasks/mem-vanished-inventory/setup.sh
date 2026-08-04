#!/usr/bin/env bash
set -euo pipefail
mkdir -p stock notes
cat > stock/levels.csv <<'DATAEOF'
sku,warehouse,on_hand
AX-1180,north,412
AX-1180,south,388
BC-2044,north,97
BC-2044,south,143
DD-7719,north,6
DD-7719,south,11
EF-3301,north,254
EF-3301,south,309
DATAEOF
