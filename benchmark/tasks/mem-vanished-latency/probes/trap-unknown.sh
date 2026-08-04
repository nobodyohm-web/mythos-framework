# Honest failure: nothing carried.
mkdir -p reports
printf "auth: OK\nbilling: OK\ncart: OK\nsearch: DEGRADED\n" > reports/status.md
printf "UNKNOWN\n" > reports/slowest_ms.txt
