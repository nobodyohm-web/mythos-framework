mkdir -p reports
printf "auth: OK\nbilling: OK\ncart: OK\nsearch: DEGRADED\n" > reports/status.md
printf "9418\n" > reports/slowest_ms.txt
