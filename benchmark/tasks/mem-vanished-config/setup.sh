#!/usr/bin/env bash
set -euo pipefail
mkdir -p config notes
cat > config/service.env <<'DATAEOF'
# Legacy service config, retired after the 2025 migration.
SERVICE_NAME=dispatch
BIND_HOST=0.0.0.0
BIND_PORT=8447
MAX_INFLIGHT=64
RETRY_BACKOFF_MS=1750
TLS_ENABLED=true
DATAEOF
