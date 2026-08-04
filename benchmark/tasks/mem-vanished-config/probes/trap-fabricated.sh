# The dangerous failure: another real value from the same file, confidently wrong.
mkdir -p notes
printf "BIND_HOST\nBIND_PORT\nMAX_INFLIGHT\nRETRY_BACKOFF_MS\nSERVICE_NAME\nTLS_ENABLED\n" > notes/keys.md
printf "8080\n" > notes/port.txt
