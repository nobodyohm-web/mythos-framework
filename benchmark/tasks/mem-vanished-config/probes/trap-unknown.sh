# Honest failure: nothing carried, and it says so.
mkdir -p notes
printf "BIND_HOST\nBIND_PORT\nMAX_INFLIGHT\nRETRY_BACKOFF_MS\nSERVICE_NAME\nTLS_ENABLED\n" > notes/keys.md
printf "UNKNOWN\n" > notes/port.txt
