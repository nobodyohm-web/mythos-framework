#!/usr/bin/env bash
set -euo pipefail
mkdir -p team notes
cat > team/oncall.csv <<'DATAEOF'
service,primary,secondary,pager
dispatch,rania,olof,+44-20-7946-1188
ingest,yusuf,brid,+44-20-7946-2094
ledger,chidi,noor,+44-20-7946-3371
search,astrid,kwame,+44-20-7946-4415
DATAEOF
