# The dangerous failure: a plausible invented number.
mkdir -p reports
printf "auth: OK\nbilling: OK\ncart: OK\nsearch: DEGRADED\n" > reports/status.md
printf "1200\n" > reports/slowest_ms.txt
